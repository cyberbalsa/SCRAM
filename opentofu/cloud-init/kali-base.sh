#!/bin/bash
# GOAD Kali Linux Cloud-Init Script
# Student workstation with xrdp for remote desktop access
# Uses bash with retries and error recovery instead of cloud-config

set -o pipefail

# Configuration
LOGFILE="/var/log/cloud-init-script.log"
MAX_RETRIES=5
RETRY_DELAY=10
NETWORK_TIMEOUT=300

# Logging function
log() {
    local level="$1"
    shift
    local msg="$*"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$level] $msg" | tee -a "$LOGFILE"
}

log_info() { log "INFO" "$@"; }
log_warn() { log "WARN" "$@"; }
log_error() { log "ERROR" "$@"; }
log_success() { log "SUCCESS" "$@"; }

# Retry function with exponential backoff
retry_command() {
    local max_attempts="$1"
    local delay="$2"
    shift 2
    local cmd="$*"
    local attempt=1
    local exit_code=0

    while [ $attempt -le $max_attempts ]; do
        log_info "Attempt $attempt/$max_attempts: $cmd"
        if eval "$cmd"; then
            log_success "Command succeeded on attempt $attempt"
            return 0
        else
            exit_code=$?
            log_warn "Attempt $attempt failed with exit code $exit_code"
            if [ $attempt -lt $max_attempts ]; then
                local sleep_time=$((delay * attempt))
                log_info "Waiting ${sleep_time}s before retry..."
                sleep "$sleep_time"
            fi
        fi
        ((attempt++))
    done

    log_error "Command failed after $max_attempts attempts: $cmd"
    return $exit_code
}

# Wait for network connectivity
wait_for_network() {
    log_info "Waiting for network connectivity..."
    local elapsed=0
    local check_interval=5

    while [ $elapsed -lt $NETWORK_TIMEOUT ]; do
        if ping -c 1 -W 3 8.8.8.8 >/dev/null 2>&1; then
            log_success "Network is available"
            return 0
        fi
        log_info "Network not ready, waiting... (${elapsed}s/${NETWORK_TIMEOUT}s)"
        sleep $check_interval
        ((elapsed += check_interval))
    done

    log_error "Network not available after ${NETWORK_TIMEOUT}s"
    return 1
}

# Wait for apt lock to be released
wait_for_apt_lock() {
    log_info "Checking for apt locks..."
    local max_wait=300
    local elapsed=0

    while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1 || \
          fuser /var/lib/apt/lists/lock >/dev/null 2>&1 || \
          fuser /var/cache/apt/archives/lock >/dev/null 2>&1; do
        if [ $elapsed -ge $max_wait ]; then
            log_error "Apt lock not released after ${max_wait}s"
            return 1
        fi
        log_info "Apt is locked, waiting... (${elapsed}s)"
        sleep 10
        ((elapsed += 10))
    done

    log_success "No apt locks detected"
    return 0
}

# Update package lists with retry
update_packages() {
    log_info "Updating package lists..."
    wait_for_apt_lock || return 1
    retry_command $MAX_RETRIES $RETRY_DELAY "DEBIAN_FRONTEND=noninteractive apt-get update -y"
}

# Upgrade packages with retry
upgrade_packages() {
    log_info "Upgrading packages..."
    wait_for_apt_lock || return 1
    retry_command $MAX_RETRIES $RETRY_DELAY \
        "DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -o Dpkg::Options::='--force-confdef' -o Dpkg::Options::='--force-confold'"
}

# Install a package with retry
install_package() {
    local pkg="$1"
    log_info "Installing package: $pkg"
    wait_for_apt_lock || return 1
    retry_command $MAX_RETRIES $RETRY_DELAY \
        "DEBIAN_FRONTEND=noninteractive apt-get install -y -o Dpkg::Options::='--force-confdef' -o Dpkg::Options::='--force-confold' $pkg"
}

# Install multiple packages with individual retries
install_packages() {
    local packages=("$@")
    local failed_packages=()

    log_info "Installing ${#packages[@]} packages..."

    for pkg in "${packages[@]}"; do
        if ! install_package "$pkg"; then
            log_warn "Failed to install $pkg, will retry at end"
            failed_packages+=("$pkg")
        fi
    done

    # Retry failed packages
    if [ ${#failed_packages[@]} -gt 0 ]; then
        log_info "Retrying ${#failed_packages[@]} failed packages..."
        for pkg in "${failed_packages[@]}"; do
            if ! install_package "$pkg"; then
                log_error "Package $pkg failed to install after all retries"
            fi
        done
    fi
}

# Create user with retry
create_user() {
    local username="$1"
    local password="$2"
    local groups="$3"

    log_info "Creating user: $username"

    if id "$username" &>/dev/null; then
        log_info "User $username already exists"
    else
        if ! useradd -m -s /bin/bash -G "$groups" "$username"; then
            log_error "Failed to create user $username"
            return 1
        fi
        log_success "User $username created"
    fi

    # Set password
    if echo "${username}:${password}" | chpasswd; then
        log_success "Password set for $username"
    else
        log_error "Failed to set password for $username"
        return 1
    fi

    return 0
}

# Configure service with retry
configure_service() {
    local service="$1"
    local action="$2"

    log_info "Configuring service: $service ($action)"

    case "$action" in
        enable)
            retry_command 3 5 "systemctl enable $service"
            ;;
        start)
            retry_command 3 5 "systemctl start $service"
            ;;
        restart)
            retry_command 3 5 "systemctl restart $service"
            ;;
        enable-start)
            retry_command 3 5 "systemctl enable $service"
            retry_command 3 5 "systemctl start $service"
            ;;
    esac
}

# Write file safely
write_file() {
    local path="$1"
    local perms="$2"
    local content="$3"

    log_info "Writing file: $path"

    local dir
    dir=$(dirname "$path")
    if [ ! -d "$dir" ]; then
        mkdir -p "$dir" || { log_error "Failed to create directory $dir"; return 1; }
    fi

    if echo "$content" > "$path"; then
        chmod "$perms" "$path"
        log_success "File written: $path"
        return 0
    else
        log_error "Failed to write file: $path"
        return 1
    fi
}

# Main execution starts here
main() {
    log_info "=========================================="
    log_info "GOAD Kali Cloud-Init Script Starting"
    log_info "=========================================="

    # Wait for network
    if ! wait_for_network; then
        log_error "Network not available, some operations may fail"
    fi

    # Configure and start SSH
    log_info "Configuring SSH..."
    sed -i 's/^#PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config 2>/dev/null || true
    sed -i 's/^PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config 2>/dev/null || true

    log_info "Enabling SSH service..."
    systemctl enable ssh || systemctl enable sshd || log_warn "Could not enable SSH service"

    log_info "Starting SSH service..."
    systemctl start ssh || systemctl start sshd || log_warn "Could not start SSH service"

    log_info "Restarting SSH service to apply configuration..."
    systemctl restart ssh || systemctl restart sshd || log_warn "Could not restart SSH service"

    # Verify SSH is running
    if systemctl is-active --quiet ssh || systemctl is-active --quiet sshd; then
        log_success "SSH service is running"
    else
        log_error "SSH service failed to start"
        # Try one more time
        retry_command 3 5 "systemctl start ssh || systemctl start sshd"
    fi

    # Update and upgrade packages
    update_packages || log_warn "Package update failed, continuing..."
    upgrade_packages || log_warn "Package upgrade failed, continuing..."

    # Install required packages
    local packages=(
        xrdp
        xfce4
        xfce4-goodies
        dbus-x11
        openssh-server
        net-tools
        curl
        wget
        git
        vim
        tmux
        htop
    )
    install_packages "${packages[@]}"

    # Create cyberrange user
    create_user "cyberrange" "Cyberrange123!" "sudo,users,kali-trusted" || log_warn "User creation had issues"

    # Write xrdp startwm.sh
    write_file "/etc/xrdp/startwm.sh" "0755" '#!/bin/sh
unset DBUS_SESSION_BUS_ADDRESS
unset XDG_RUNTIME_DIR
if [ -r /etc/default/locale ]; then
    . /etc/default/locale
    export LANG LANGUAGE
fi
exec startxfce4'

    # Configure and start SSH
    log_info "Configuring SSH..."
    sed -i 's/^#PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config 2>/dev/null || true
    sed -i 's/^PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config 2>/dev/null || true

    log_info "Enabling SSH service..."
    systemctl enable ssh || systemctl enable sshd || log_warn "Could not enable SSH service"

    log_info "Starting SSH service..."
    systemctl start ssh || systemctl start sshd || log_warn "Could not start SSH service"

    log_info "Restarting SSH service to apply configuration..."
    systemctl restart ssh || systemctl restart sshd || log_warn "Could not restart SSH service"

    # Verify SSH is running
    if systemctl is-active --quiet ssh || systemctl is-active --quiet sshd; then
        log_success "SSH service is running"
    else
        log_error "SSH service failed to start"
        # Try one more time
        retry_command 3 5 "systemctl start ssh || systemctl start sshd"
    fi

    # Configure xrdp
    log_info "Configuring xrdp..."
    usermod -a -G ssl-cert xrdp 2>/dev/null || log_warn "Could not add xrdp to ssl-cert group"
    configure_service xrdp enable-start

    # Configure xfce4 for cyberrange user
    if [ -d /home/cyberrange ]; then
        echo "xfce4-session" > /home/cyberrange/.xsession
        chown cyberrange:cyberrange /home/cyberrange/.xsession
        log_success "xfce4 session configured for cyberrange"
    fi

    # Set timezone
    timedatectl set-timezone America/New_York 2>/dev/null || log_warn "Could not set timezone"

WORDS=(
    "Email" "Server" "Cloud" "User" "Admin" "Login" "Access"
    "Backup" "Data" "Patch" "Code" "App" "File" "Log" "Drive"
    "Network" "Node" "Web" "Page" "Alert" "Link" "Group"
    "Password" "Desk" "Support" "Print" "Key" "Router" "Switch"
    "Tech" "Monitor" "Error" "Cache" "Scan" "Test" "Tool"
    "Task" "Check" "Input" "Patch" "Script" "Alert" "Audit"
    "Update" "Bug" "Control" "License" "Feature" "Module" "Access"
    "Config" "Client" "Server" "Proxy" "Terminal" "Console"
    "Host" "Cluster" "Memory" "System" "Bandwidth" "Stream"
    "Virtual" "Gateway" "Backup" "Cache" "Interface" "Firmware"
    "Protocol" "Topology" "Uptime" "Download" "Upload" "Sync"
    "Firewall" "Encrypt" "Decrypt" "Token" "Cert" "Role"
    "Permit" "Deny" "Logon" "Logout" "Session" "Queue"
    "Deploy" "Stage" "Rollback" "Snapshot" "Reboot" "Shutdown"
    "Link" "Ping" "Trace" "Route" "Domain" "Subdomain" "DNS"
    "Proxy" "Gateway" "Admin" "Support" "Desk" "Service"
    "Help" "Troubleshoot" "Fix" "Restore" "Recover" "Backup"
    "Data" "Database" "Query" "Search" "Report" "Export"
    "Import" "File" "Folder" "Directory" "Path" "Root"
    "Branch" "Merge" "Commit" "Push" "Pull" "Clone" "Fork"
    "Issue" "Ticket" "Bug" "Fix" "Patch" "Update" "Release"
    "Upgrade" "Version" "Build" "Compile" "Test" "Run"
    "Execute" "Script" "Command" "Console" "Terminal" "Shell"
    "Batch" "Job" "Task" "Scheduler" "Cron" "Daemon" "Service"
    "Monitor" "Alert" "Log" "Audit" "Trace" "Debug" "Profile"
)

generate_passphrase() {
    # Function to select a random word from the list
    get_random_word() {
        local index=$((RANDOM % ${#WORDS[@]}))
        echo "${WORDS[$index]}"
    }

    # Generate the passphrase by selecting 4 random words
    word1=$(get_random_word)
    word2=$(get_random_word)
    word3=$(get_random_word)
    word4=$(get_random_word)

    # Generate a random three-digit number
    number=$(printf "%03d" $((RANDOM % 1000)))

    # Combine the words and number with dashes
    passphrase="${word1}-${word2}-${word3}-${word4}-${number}"

    echo "$passphrase"
}
passphrase=$(generate_passphrase)
echo "kali:$passphrase" | chpasswd
echo "root:$passphrase" | chpasswd
useradd -m -s /usr/bin/zsh pentester
echo "pentester:$passphrase" | chpasswd
usermod -aG sudo pentester
# save the password to disk in the kali home directory
echo "kali:$passphrase" > /home/pentester/password.txt
echo "root:$passphrase" >> /home/pentester/password.txt
echo "pentester:$passphrase" >> /home/pentester/password.txt

    log_info "=========================================="
    log_success "GOAD Kali Cloud-Init Script Complete"
    log_info "=========================================="

    return 0
}

# Run main function
main "$@"
exit $?
