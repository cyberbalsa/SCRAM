#ps1_sysnative
<#
  GOAD Windows Cloud-Init Script

  This script runs on first boot to configure:
  1. Network adapter name (must be "Ethernet" for GOAD)
  2. Ansible user for GOAD provisioning
  3. WinRM for remote management
  4. Default cyberrange user

  Instance: ${instance_num}
  Hostname: ${hostname}
#>

# Set execution policy
Set-ExecutionPolicy Bypass -Scope Process -Force

# Create log file for troubleshooting
$logFile = "C:\Windows\Temp\cloud-init.log"
function Write-Log {
    param([string]$message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$timestamp - $message" | Out-File -Append -FilePath $logFile
    Write-Host $message
}

Write-Log "Starting GOAD cloud-init configuration"
Write-Log "Instance: ${instance_num}, Hostname: ${hostname}"

# =============================================================================
# 1. DISABLE PASSWORD COMPLEXITY (must be done FIRST)
# =============================================================================
# Required for simple passwords like "ansible"

Write-Log "Disabling password complexity requirements..."
try {
    secedit /export /cfg C:\Windows\Temp\secpol.cfg
    (Get-Content C:\Windows\Temp\secpol.cfg).Replace("PasswordComplexity = 1", "PasswordComplexity = 0") | Set-Content C:\Windows\Temp\secpol.cfg
    secedit /configure /db C:\Windows\security\local.sdb /cfg C:\Windows\Temp\secpol.cfg /areas SECURITYPOLICY
    Remove-Item C:\Windows\Temp\secpol.cfg -Force
    Write-Log "Password complexity disabled"
} catch {
    Write-Log "ERROR disabling password complexity: $_"
}

# =============================================================================
# 2. RENAME NETWORK ADAPTER TO "Ethernet"
# =============================================================================
# GOAD expects the network adapter to be named "Ethernet"

Write-Log "Renaming network adapter to Ethernet..."
try {
    $adapter = Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | Select-Object -First 1
    if ($adapter -and $adapter.Name -ne "Ethernet") {
        Rename-NetAdapter -Name $adapter.Name -NewName "Ethernet" -ErrorAction Stop
        Write-Log "Network adapter renamed from '$($adapter.Name)' to 'Ethernet'"
    } elseif ($adapter.Name -eq "Ethernet") {
        Write-Log "Network adapter already named 'Ethernet'"
    } else {
        Write-Log "WARNING: No active network adapter found"
    }
} catch {
    Write-Log "ERROR renaming network adapter: $_"
}

# =============================================================================
# 3. CREATE VAGRANT USER
# =============================================================================
# GOAD uses vagrant/vagrant for provisioning (default proxmox inventory credentials)

Write-Log "Creating vagrant user..."
try {
    $vagrantUser = "vagrant"
    $vagrantPass = ConvertTo-SecureString "vagrant" -AsPlainText -Force

    # Check if user exists
    $existingUser = Get-LocalUser -Name $vagrantUser -ErrorAction SilentlyContinue
    if (-not $existingUser) {
        New-LocalUser -Name $vagrantUser -Password $vagrantPass -FullName "Vagrant User" -Description "GOAD provisioning account" -PasswordNeverExpires
        Add-LocalGroupMember -Group "Administrators" -Member $vagrantUser
        Write-Log "Vagrant user created and added to Administrators"
    } else {
        Write-Log "Vagrant user already exists"
    }
} catch {
    Write-Log "ERROR creating vagrant user: $_"
}

# =============================================================================
# 4. CREATE CYBERRANGE USER
# =============================================================================
# Default user for all VMs

Write-Log "Creating cyberrange user..."
try {
    $crUser = "cyberrange"
    $crPass = ConvertTo-SecureString "Cyberrange123!" -AsPlainText -Force

    $existingUser = Get-LocalUser -Name $crUser -ErrorAction SilentlyContinue
    if (-not $existingUser) {
        New-LocalUser -Name $crUser -Password $crPass -FullName "Cyber Range User" -Description "Default lab user" -PasswordNeverExpires
        Add-LocalGroupMember -Group "Administrators" -Member $crUser
        Add-LocalGroupMember -Group "Remote Desktop Users" -Member $crUser
        Write-Log "Cyberrange user created"
    } else {
        Write-Log "Cyberrange user already exists"
    }
} catch {
    Write-Log "ERROR creating cyberrange user: $_"
}

# =============================================================================
# 5. CONFIGURE WINRM
# =============================================================================
# Enable WinRM for Ansible management

Write-Log "Configuring WinRM..."
try {
    # Enable WinRM service
    Set-Service -Name WinRM -StartupType Automatic
    Start-Service WinRM

    # Configure WinRM
    winrm quickconfig -quiet

    # Set WinRM service configuration
    winrm set winrm/config/service '@{AllowUnencrypted="true"}'
    winrm set winrm/config/service/auth '@{Basic="true"}'
    winrm set winrm/config/service/auth '@{CredSSP="true"}'
    winrm set winrm/config/client/auth '@{Basic="true"}'
    winrm set winrm/config/client '@{AllowUnencrypted="true"}'
    winrm set winrm/config/client '@{TrustedHosts="*"}'

    # Configure WinRM listener timeouts
    winrm set winrm/config '@{MaxTimeoutms="1800000"}'
    winrm set winrm/config/service '@{MaxConcurrentOperationsPerUser="12000"}'

    Write-Log "WinRM basic configuration complete"
} catch {
    Write-Log "ERROR configuring WinRM basic: $_"
}

# Create self-signed certificate for HTTPS
Write-Log "Creating WinRM HTTPS listener..."
try {
    $hostname = $env:COMPUTERNAME
    $cert = New-SelfSignedCertificate -DnsName $hostname -CertStoreLocation Cert:\LocalMachine\My -KeySpec KeyExchange

    # Remove existing HTTPS listener if present
    $existingListener = Get-ChildItem WSMan:\localhost\Listener | Where-Object { $_.Keys -contains "Transport=HTTPS" }
    if ($existingListener) {
        Remove-Item -Path "WSMan:\localhost\Listener\$($existingListener.Name)" -Recurse -Force
    }

    # Create new HTTPS listener
    New-Item -Path WSMan:\localhost\Listener -Transport HTTPS -Address * -CertificateThumbPrint $cert.Thumbprint -Force

    Write-Log "WinRM HTTPS listener created with certificate: $($cert.Thumbprint)"
} catch {
    Write-Log "ERROR creating HTTPS listener: $_"
}

# =============================================================================
# 6. CONFIGURE FIREWALL
# =============================================================================
# Allow WinRM and RDP through firewall

Write-Log "Configuring firewall rules..."
try {
    # Enable WinRM HTTP (5985)
    netsh advfirewall firewall add rule name="WinRM HTTP" protocol=TCP dir=in localport=5985 action=allow

    # Enable WinRM HTTPS (5986)
    netsh advfirewall firewall add rule name="WinRM HTTPS" protocol=TCP dir=in localport=5986 action=allow

    # Enable RDP
    Enable-NetFirewallRule -DisplayGroup "Remote Desktop"

    # Enable ICMPv4 (ping)
    netsh advfirewall firewall add rule name="ICMPv4" protocol=icmpv4:8,any dir=in action=allow

    Write-Log "Firewall rules configured"
} catch {
    Write-Log "ERROR configuring firewall: $_"
}




# =============================================================================
# 7. ENABLE LOCAL ACCOUNT TOKEN FILTER POLICY
# =============================================================================
# Required for WinRM to work with local admin accounts

Write-Log "Setting LocalAccountTokenFilterPolicy..."
try {
    New-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "LocalAccountTokenFilterPolicy" -Value 1 -PropertyType DWORD -Force
    Write-Log "LocalAccountTokenFilterPolicy set to 1"
} catch {
    Write-Log "ERROR setting LocalAccountTokenFilterPolicy: $_"
}

# =============================================================================
# 8. ENABLE RDP
# =============================================================================

Write-Log "Enabling Remote Desktop..."
try {
    Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name "fDenyTSConnections" -Value 0
    Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' -Name "UserAuthentication" -Value 0
    Write-Log "Remote Desktop enabled"
} catch {
    Write-Log "ERROR enabling RDP: $_"
}

# =============================================================================
# 9. SET HOSTNAME (optional - comment out if image already sets hostname)
# =============================================================================
# Uncomment if you need to set hostname from cloud-init
# Write-Log "Setting hostname to ${hostname}..."
# try {
#     Rename-Computer -NewName "${hostname}" -Force
#     Write-Log "Hostname set to ${hostname}"
# } catch {
#     Write-Log "ERROR setting hostname: $_"
# }

# =============================================================================
# 10. INSTALL NUGET AND POWERSHELLGET
# =============================================================================
# Required for PowerShell module management

Write-Log "Installing NuGet provider and PowerShellGet..."

# Enable TLS 1.2 for secure downloads
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Install NuGet provider
$nugetInstalled = Get-PackageProvider -Name NuGet -ErrorAction SilentlyContinue
if ($nugetInstalled) {
    Write-Log "NuGet provider already installed (Version: $($nugetInstalled.Version))"
} else {
    try {
        Write-Log "Installing NuGet provider..."
        Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -ForceBootstrap -Scope AllUsers -ErrorAction Stop
        Write-Log "NuGet provider installed successfully"
    }
    catch {
        Write-Log "WARNING: Failed to install NuGet provider: $($_.Exception.Message)"
    }
}

# Install PowerShellGet
$psGetInstalled = Get-Module -Name PowerShellGet -ListAvailable |
                  Where-Object { $_.Version -ge [Version]"2.0.0" } |
                  Select-Object -First 1

if ($psGetInstalled) {
    Write-Log "PowerShellGet already installed (Version: $($psGetInstalled.Version))"
} else {
    try {
        Write-Log "Installing PowerShellGet module..."
        # Set PSGallery as trusted to avoid prompts
        Set-PSRepository -Name PSGallery -InstallationPolicy Trusted -ErrorAction SilentlyContinue
        Install-Module -Name PowerShellGet -Force -AllowClobber -SkipPublisherCheck -Scope AllUsers -ErrorAction Stop
        Write-Log "PowerShellGet module installed successfully"
    }
    catch {
        Write-Log "WARNING: Failed to install PowerShellGet: $($_.Exception.Message)"
    }
}

# =============================================================================
# 11. RESTART WINRM
# =============================================================================
Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender' DisableAntiSpyware 0
Write-Log "Restarting WinRM service..."
Restart-Service WinRM

Write-Log "GOAD cloud-init configuration complete!"
Write-Log "============================================"
Write-Log "Summary:"
Write-Log "  - Network adapter: Ethernet"
Write-Log "  - Vagrant user: vagrant (GOAD provisioning)"
Write-Log "  - Cyberrange user: cyberrange"
Write-Log "  - WinRM HTTP: port 5985"
Write-Log "  - WinRM HTTPS: port 5986"
Write-Log "  - RDP: enabled"
Write-Log "============================================"
