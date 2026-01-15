# SCRAM Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a complete OpenStack-based Active Directory cyber range for purple team training at RIT.

**Architecture:** OpenTofu provisions VMs on RIT's OpenStack, Ansible configures AD forests/domains/vulnerabilities, CLI orchestrates the workflow. Based heavily on GOAD patterns.

**Tech Stack:** OpenTofu 1.6+, Ansible 2.15+, Python 3.10+, Rocky Linux, Windows Server 2016-2025

**Design Document:** `docs/plans/2026-01-14-scram-design.md`

**Reference Implementation:** `ref/GOAD/` (use for Ansible role patterns)

---

## Implementation Status

| Phase | Description | Status |
|-------|-------------|--------|
| Phase 1 | Project Scaffolding | ✅ Complete |
| Phase 2 | OpenTofu Networks | ✅ Complete |
| Phase 3 | Cloud-Init Scripts | ✅ Complete |
| Phase 4 | OpenTofu Instances | ✅ Complete |
| Phase 5 | Ansible Base Configuration | ✅ Complete |
| Phase 6 | Inventory Generator Script | ✅ Complete |
| Phase 7 | Deployment Scripts | ✅ Complete |
| Phase 8 | Initial Ansible Playbooks (Stubs) | ✅ Complete |
| **Phase 2 Ansible** | **Ansible Roles Implementation** | **✅ Complete** |

**Next Phase:** Deploy and test infrastructure, refine playbook implementations.

**Related Plan:** `docs/plans/2026-01-15-scram-phase2-ansible.md` (17 roles + 4 config files)

---

## Phase 1: Project Scaffolding

### Task 1.1: Create Directory Structure

**Files:**
- Create: `opentofu/` directory tree
- Create: `ansible/` directory tree
- Create: `scripts/` directory
- Create: `config/` directory

**Step 1: Create all directories**

```bash
mkdir -p opentofu/instances opentofu/cloud-init
mkdir -p ansible/inventory/group_vars ansible/playbooks ansible/roles
mkdir -p scripts config
```

**Step 2: Create placeholder files**

```bash
touch opentofu/main.tf opentofu/variables.tf opentofu/outputs.tf opentofu/networks.tf
touch opentofu/instances/{hq,seneca-falls,mohawk-ridge,redteam,defense}.tf
touch ansible/ansible.cfg ansible/site.yml
touch config/scram.yml
```

**Step 3: Commit**

```bash
git add -A
git commit -m "scaffold: create project directory structure"
```

---

### Task 1.2: Create OpenTofu Provider Configuration

**Files:**
- Modify: `opentofu/main.tf`

**Step 1: Write provider configuration**

```hcl
# opentofu/main.tf
terraform {
  required_version = ">= 1.6.0"
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 1.52"
    }
  }
}

provider "openstack" {
  # Authentication via environment variables:
  # OS_AUTH_URL, OS_APPLICATION_CREDENTIAL_ID, OS_APPLICATION_CREDENTIAL_SECRET
  # Source these from: source /root/app-cred-openrc.sh
}

# Validate credentials are loaded
data "external" "check_openstack_creds" {
  program = ["bash", "-c", <<-EOF
    if [ -z "$OS_APPLICATION_CREDENTIAL_ID" ]; then
      echo '{"error": "OpenStack credentials not loaded. Run: source /root/app-cred-openrc.sh"}'
      exit 1
    fi
    echo '{"status": "ok", "auth_url": "'$OS_AUTH_URL'"}'
  EOF
  ]
}

# External network data source
data "openstack_networking_network_v2" "external" {
  name = var.external_network
}

# Image data sources
data "openstack_images_image_v2" "windows_2016" {
  name        = var.windows_2016_image
  most_recent = true
}

data "openstack_images_image_v2" "windows_2019" {
  name        = var.windows_2019_image
  most_recent = true
}

data "openstack_images_image_v2" "windows_2022" {
  name        = var.windows_2022_image
  most_recent = true
}

data "openstack_images_image_v2" "windows_2025" {
  name        = var.windows_2025_image
  most_recent = true
}

data "openstack_images_image_v2" "kali" {
  name        = var.kali_image
  most_recent = true
}

data "openstack_images_image_v2" "rocky9" {
  name        = var.rocky9_image
  most_recent = true
}

data "openstack_images_image_v2" "rocky10" {
  name        = var.rocky10_image
  most_recent = true
}

locals {
  # Common tags for all resources
  common_tags = {
    project     = "scram"
    environment = var.environment
    managed_by  = "opentofu"
  }
}
```

**Step 2: Commit**

```bash
git add opentofu/main.tf
git commit -m "feat(opentofu): add provider configuration and image data sources"
```

---

### Task 1.3: Create OpenTofu Variables

**Files:**
- Modify: `opentofu/variables.tf`

**Step 1: Write variables file**

```hcl
# opentofu/variables.tf

# Environment
variable "environment" {
  description = "Environment name (dev, prod)"
  type        = string
  default     = "dev"
}

# Network
variable "external_network" {
  description = "External network name for floating IPs"
  type        = string
  default     = "MAIN-NAT"
}

# Images
variable "windows_2016_image" {
  description = "Windows Server 2016 image name"
  type        = string
  default     = "WindowsServer2016"
}

variable "windows_2019_image" {
  description = "Windows Server 2019 image name"
  type        = string
  default     = "WindowsServer2019"
}

variable "windows_2022_image" {
  description = "Windows Server 2022 image name"
  type        = string
  default     = "WindowsServer2022"
}

variable "windows_2025_image" {
  description = "Windows Server 2025 image name"
  type        = string
  default     = "WindowsServer2025"
}

variable "kali_image" {
  description = "Kali Linux image name"
  type        = string
  default     = "Kali2025"
}

variable "rocky9_image" {
  description = "Rocky Linux 9 image name"
  type        = string
  default     = "rockylinux-9-server"
}

variable "rocky10_image" {
  description = "Rocky Linux 10 image name"
  type        = string
  default     = "rockylinux-10-server"
}

# Flavors
variable "dc_flavor" {
  description = "Flavor for domain controllers"
  type        = string
  default     = "large"
}

variable "server_flavor" {
  description = "Flavor for member servers"
  type        = string
  default     = "medium"
}

variable "workstation_flavor" {
  description = "Flavor for workstations"
  type        = string
  default     = "medium"
}

variable "linux_flavor" {
  description = "Flavor for Linux VMs"
  type        = string
  default     = "medium"
}

# SSH Key
variable "keypair" {
  description = "SSH keypair name for Linux VMs"
  type        = string
  default     = "homefedora"
}

# Windows credentials
variable "windows_admin_user" {
  description = "Windows local admin username"
  type        = string
  default     = "Administrator"
}

variable "windows_admin_pass" {
  description = "Windows local admin password"
  type        = string
  sensitive   = true
  default     = "ESNuclear2025!"
}

# Dynamic counts
variable "ir_workstation_count" {
  description = "Number of IR workstations to create"
  type        = number
  default     = 5
}

variable "redteam_count" {
  description = "Number of red team Kali boxes"
  type        = number
  default     = 3
}

# Volume sizes
variable "windows_volume_size" {
  description = "Volume size for Windows VMs in GB"
  type        = number
  default     = 100
}

variable "linux_volume_size" {
  description = "Volume size for Linux VMs in GB"
  type        = number
  default     = 50
}
```

**Step 2: Commit**

```bash
git add opentofu/variables.tf
git commit -m "feat(opentofu): add input variables"
```

---

## Phase 2: OpenTofu Networks

### Task 2.1: Create OVN Networks

**Files:**
- Modify: `opentofu/networks.tf`

**Step 1: Write networks configuration**

```hcl
# opentofu/networks.tf

# =============================================================================
# Router - connects all networks to external
# =============================================================================
resource "openstack_networking_router_v2" "scram" {
  name                = "scram-router"
  admin_state_up      = true
  external_network_id = data.openstack_networking_network_v2.external.id
}

# =============================================================================
# HQ Network (Corporate - esn.local)
# =============================================================================
resource "openstack_networking_network_v2" "hq" {
  name           = "scram-hq-net"
  admin_state_up = true
}

resource "openstack_networking_subnet_v2" "hq" {
  name            = "scram-hq-subnet"
  network_id      = openstack_networking_network_v2.hq.id
  cidr            = "10.10.10.0/24"
  ip_version      = 4
  gateway_ip      = "10.10.10.1"
  dns_nameservers = ["10.10.10.11", "10.10.10.12", "8.8.8.8"]
  allocation_pool {
    start = "10.10.10.200"
    end   = "10.10.10.254"
  }
}

resource "openstack_networking_router_interface_v2" "hq" {
  router_id = openstack_networking_router_v2.scram.id
  subnet_id = openstack_networking_subnet_v2.hq.id
}

# =============================================================================
# Seneca Falls Network (Plant OT - esn-ot.local)
# =============================================================================
resource "openstack_networking_network_v2" "sf" {
  name           = "scram-sf-net"
  admin_state_up = true
}

resource "openstack_networking_subnet_v2" "sf" {
  name            = "scram-sf-subnet"
  network_id      = openstack_networking_network_v2.sf.id
  cidr            = "10.10.20.0/24"
  ip_version      = 4
  gateway_ip      = "10.10.20.1"
  dns_nameservers = ["10.10.20.11", "10.10.10.11", "8.8.8.8"]
  allocation_pool {
    start = "10.10.20.200"
    end   = "10.10.20.254"
  }
}

resource "openstack_networking_router_interface_v2" "sf" {
  router_id = openstack_networking_router_v2.scram.id
  subnet_id = openstack_networking_subnet_v2.sf.id
}

# =============================================================================
# Mohawk Ridge Network (Plant OT - esn-ot.local)
# =============================================================================
resource "openstack_networking_network_v2" "mr" {
  name           = "scram-mr-net"
  admin_state_up = true
}

resource "openstack_networking_subnet_v2" "mr" {
  name            = "scram-mr-subnet"
  network_id      = openstack_networking_network_v2.mr.id
  cidr            = "10.10.30.0/24"
  ip_version      = 4
  gateway_ip      = "10.10.30.1"
  dns_nameservers = ["10.10.30.11", "10.10.10.11", "8.8.8.8"]
  allocation_pool {
    start = "10.10.30.200"
    end   = "10.10.30.254"
  }
}

resource "openstack_networking_router_interface_v2" "mr" {
  router_id = openstack_networking_router_v2.scram.id
  subnet_id = openstack_networking_subnet_v2.mr.id
}

# =============================================================================
# Defense Network (Wazuh, Velociraptor)
# =============================================================================
resource "openstack_networking_network_v2" "def" {
  name           = "scram-def-net"
  admin_state_up = true
}

resource "openstack_networking_subnet_v2" "def" {
  name            = "scram-def-subnet"
  network_id      = openstack_networking_network_v2.def.id
  cidr            = "10.10.50.0/24"
  ip_version      = 4
  gateway_ip      = "10.10.50.1"
  dns_nameservers = ["8.8.8.8", "8.8.4.4"]
  allocation_pool {
    start = "10.10.50.200"
    end   = "10.10.50.254"
  }
}

resource "openstack_networking_router_interface_v2" "def" {
  router_id = openstack_networking_router_v2.scram.id
  subnet_id = openstack_networking_subnet_v2.def.id
}

# =============================================================================
# Red Team Network
# =============================================================================
resource "openstack_networking_network_v2" "rt" {
  name           = "scram-rt-net"
  admin_state_up = true
}

resource "openstack_networking_subnet_v2" "rt" {
  name            = "scram-rt-subnet"
  network_id      = openstack_networking_network_v2.rt.id
  cidr            = "10.10.99.0/24"
  ip_version      = 4
  gateway_ip      = "10.10.99.1"
  dns_nameservers = ["8.8.8.8", "8.8.4.4"]
  allocation_pool {
    start = "10.10.99.200"
    end   = "10.10.99.254"
  }
}

resource "openstack_networking_router_interface_v2" "rt" {
  router_id = openstack_networking_router_v2.scram.id
  subnet_id = openstack_networking_subnet_v2.rt.id
}
```

**Step 2: Commit**

```bash
git add opentofu/networks.tf
git commit -m "feat(opentofu): add OVN network configuration for all sites"
```

---

## Phase 3: Cloud-Init Scripts

### Task 3.1: Windows Base Cloud-Init

**Files:**
- Create: `opentofu/cloud-init/windows-base.ps1`

**Step 1: Write Windows base cloud-init script**

```powershell
# opentofu/cloud-init/windows-base.ps1
#ps1_sysnative

# Enable WinRM for Ansible
Write-Host "Configuring WinRM..."

# Set network to private
$networkProfile = Get-NetConnectionProfile
Set-NetConnectionProfile -Name $networkProfile.Name -NetworkCategory Private

# Enable WinRM
Enable-PSRemoting -Force -SkipNetworkProfileCheck

# Configure WinRM listener
winrm quickconfig -q
winrm set winrm/config/service '@{AllowUnencrypted="true"}'
winrm set winrm/config/service/auth '@{Basic="true"}'
winrm set winrm/config/winrs '@{MaxMemoryPerShellMB="1024"}'

# Create HTTPS listener with self-signed cert
$hostname = hostname
$cert = New-SelfSignedCertificate -DnsName $hostname -CertStoreLocation Cert:\LocalMachine\My
winrm create winrm/config/Listener?Address=*+Transport=HTTPS "@{Hostname=`"$hostname`";CertificateThumbprint=`"$($cert.Thumbprint)`"}"

# Configure firewall
netsh advfirewall firewall add rule name="WinRM HTTP" dir=in action=allow protocol=TCP localport=5985
netsh advfirewall firewall add rule name="WinRM HTTPS" dir=in action=allow protocol=TCP localport=5986

# Enable CredSSP
Enable-WSManCredSSP -Role Server -Force

# Set LocalAccountTokenFilterPolicy for Ansible
Set-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name 'LocalAccountTokenFilterPolicy' -Value 1 -Type DWord

# Set admin password
$adminPassword = ConvertTo-SecureString "${admin_password}" -AsPlainText -Force
Get-LocalUser -Name "Administrator" | Set-LocalUser -Password $adminPassword
Get-LocalUser -Name "Administrator" | Enable-LocalUser

# Restart WinRM service
Restart-Service WinRM

Write-Host "WinRM configuration complete."
```

**Step 2: Commit**

```bash
git add opentofu/cloud-init/windows-base.ps1
git commit -m "feat(opentofu): add Windows base cloud-init for WinRM"
```

---

### Task 3.2: Rocky Linux Wazuh Cloud-Init

**Files:**
- Create: `opentofu/cloud-init/rocky-wazuh.yaml`

**Step 1: Write Wazuh server cloud-init**

```yaml
#cloud-config
# opentofu/cloud-init/rocky-wazuh.yaml

hostname: ESN-DEF-SIEM01

package_update: true
package_upgrade: true

packages:
  - curl
  - wget
  - vim
  - net-tools
  - htop
  - python3
  - python3-pip

write_files:
  - path: /root/install-wazuh.sh
    permissions: '0755'
    content: |
      #!/bin/bash
      # Wazuh installation script
      # Run manually after VM is ready

      echo "Installing Wazuh Manager..."
      curl -sO https://packages.wazuh.com/4.7/wazuh-install.sh
      curl -sO https://packages.wazuh.com/4.7/config.yml

      # Modify config.yml for single-node
      cat > config.yml << 'EOF'
      nodes:
        indexer:
          - name: wazuh-indexer
            ip: 127.0.0.1
        server:
          - name: wazuh-server
            ip: 127.0.0.1
        dashboard:
          - name: wazuh-dashboard
            ip: 127.0.0.1
      EOF

      bash wazuh-install.sh -a

      echo "Wazuh installation complete."
      echo "Dashboard: https://$(hostname -I | awk '{print $1}')"
      echo "Default credentials in /root/wazuh-install-files/"

runcmd:
  - systemctl enable firewalld
  - systemctl start firewalld
  - firewall-cmd --permanent --add-port=1514/tcp
  - firewall-cmd --permanent --add-port=1515/tcp
  - firewall-cmd --permanent --add-port=443/tcp
  - firewall-cmd --permanent --add-port=55000/tcp
  - firewall-cmd --reload
  - echo "Run /root/install-wazuh.sh to complete Wazuh setup"

final_message: "ESN-DEF-SIEM01 ready. Run /root/install-wazuh.sh to install Wazuh."
```

**Step 2: Commit**

```bash
git add opentofu/cloud-init/rocky-wazuh.yaml
git commit -m "feat(opentofu): add Rocky Linux Wazuh cloud-init"
```

---

### Task 3.3: Rocky Linux Velociraptor Cloud-Init

**Files:**
- Create: `opentofu/cloud-init/rocky-velociraptor.yaml`

**Step 1: Write Velociraptor server cloud-init**

```yaml
#cloud-config
# opentofu/cloud-init/rocky-velociraptor.yaml

hostname: ESN-DEF-DFIR01

package_update: true
package_upgrade: true

packages:
  - curl
  - wget
  - vim
  - net-tools
  - htop

write_files:
  - path: /root/install-velociraptor.sh
    permissions: '0755'
    content: |
      #!/bin/bash
      # Velociraptor installation script

      VR_VERSION="0.7.1"

      echo "Installing Velociraptor ${VR_VERSION}..."

      cd /opt
      wget -q "https://github.com/Velocidex/velociraptor/releases/download/v${VR_VERSION}/velociraptor-v${VR_VERSION}-linux-amd64"
      chmod +x velociraptor-v${VR_VERSION}-linux-amd64
      ln -sf velociraptor-v${VR_VERSION}-linux-amd64 velociraptor

      # Generate config
      ./velociraptor config generate -i

      # Create systemd service
      cat > /etc/systemd/system/velociraptor.service << 'EOF'
      [Unit]
      Description=Velociraptor Server
      After=network.target

      [Service]
      Type=simple
      ExecStart=/opt/velociraptor --config /opt/server.config.yaml frontend -v
      Restart=on-failure
      RestartSec=10

      [Install]
      WantedBy=multi-user.target
      EOF

      systemctl daemon-reload
      systemctl enable velociraptor

      echo "Velociraptor installed. Configure with: /opt/velociraptor config generate -i"

runcmd:
  - systemctl enable firewalld
  - systemctl start firewalld
  - firewall-cmd --permanent --add-port=8000/tcp
  - firewall-cmd --permanent --add-port=8001/tcp
  - firewall-cmd --permanent --add-port=8889/tcp
  - firewall-cmd --reload
  - echo "Run /root/install-velociraptor.sh to complete setup"

final_message: "ESN-DEF-DFIR01 ready. Run /root/install-velociraptor.sh to install Velociraptor."
```

**Step 2: Commit**

```bash
git add opentofu/cloud-init/rocky-velociraptor.yaml
git commit -m "feat(opentofu): add Rocky Linux Velociraptor cloud-init"
```

---

### Task 3.4: Kali Linux Cloud-Init

**Files:**
- Create: `opentofu/cloud-init/kali-base.yaml`

**Step 1: Write Kali cloud-init**

```yaml
#cloud-config
# opentofu/cloud-init/kali-base.yaml

package_update: true
package_upgrade: false

packages:
  - vim
  - tmux
  - net-tools

write_files:
  - path: /etc/motd
    content: |
      ╔═══════════════════════════════════════════════════════════════╗
      ║  SCRAM Red Team Attack Box                                    ║
      ║  Empire State Nuclear - Authorized Testing Only               ║
      ╚═══════════════════════════════════════════════════════════════╝

runcmd:
  - echo "Red team box ready"

final_message: "Red team attack box ready."
```

**Step 2: Commit**

```bash
git add opentofu/cloud-init/kali-base.yaml
git commit -m "feat(opentofu): add Kali Linux cloud-init"
```

---

### Task 3.5: Rocky Admin Jump Box Cloud-Init

**Files:**
- Create: `opentofu/cloud-init/rocky-admin.yaml`

**Step 1: Write admin jump box cloud-init**

```yaml
#cloud-config
# opentofu/cloud-init/rocky-admin.yaml

hostname: ESN-DEF-ADM01

package_update: true
package_upgrade: true

packages:
  - curl
  - wget
  - vim
  - git
  - net-tools
  - htop
  - python3
  - python3-pip
  - ansible-core
  - tmux

write_files:
  - path: /etc/motd
    content: |
      ╔═══════════════════════════════════════════════════════════════╗
      ║  SCRAM Admin Jump Box                                         ║
      ║  Empire State Nuclear - Infrastructure Management             ║
      ╚═══════════════════════════════════════════════════════════════╝

runcmd:
  - pip3 install pywinrm jmespath
  - ansible-galaxy collection install ansible.windows community.windows

final_message: "Admin jump box ready."
```

**Step 2: Commit**

```bash
git add opentofu/cloud-init/rocky-admin.yaml
git commit -m "feat(opentofu): add Rocky Linux admin jump box cloud-init"
```

---

## Phase 4: OpenTofu Instances

### Task 4.1: Corporate HQ Instances

**Files:**
- Modify: `opentofu/instances/hq.tf`

**Step 1: Write HQ instances configuration**

```hcl
# opentofu/instances/hq.tf
# Corporate HQ - Albany (esn.local)

# =============================================================================
# Domain Controllers
# =============================================================================
resource "openstack_compute_instance_v2" "hq_dc01" {
  name            = "ESN-HQ-DC01"
  image_id        = data.openstack_images_image_v2.windows_2022.id
  flavor_name     = var.dc_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.11"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2022.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "hq_dc01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "hq_dc01" {
  floating_ip = openstack_networking_floatingip_v2.hq_dc01.address
  port_id     = openstack_compute_instance_v2.hq_dc01.network[0].port
}

resource "openstack_compute_instance_v2" "hq_dc02" {
  name            = "ESN-HQ-DC02"
  image_id        = data.openstack_images_image_v2.windows_2022.id
  flavor_name     = var.dc_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.12"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2022.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "hq_dc02" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "hq_dc02" {
  floating_ip = openstack_networking_floatingip_v2.hq_dc02.address
  port_id     = openstack_compute_instance_v2.hq_dc02.network[0].port
}

# =============================================================================
# Member Servers
# =============================================================================
resource "openstack_compute_instance_v2" "hq_fs01" {
  name            = "ESN-HQ-FS01"
  image_id        = data.openstack_images_image_v2.windows_2019.id
  flavor_name     = var.server_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.21"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "hq_fs01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "hq_fs01" {
  floating_ip = openstack_networking_floatingip_v2.hq_fs01.address
  port_id     = openstack_compute_instance_v2.hq_fs01.network[0].port
}

resource "openstack_compute_instance_v2" "hq_ex01" {
  name            = "ESN-HQ-EX01"
  image_id        = data.openstack_images_image_v2.windows_2019.id
  flavor_name     = var.server_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.22"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "hq_ex01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "hq_ex01" {
  floating_ip = openstack_networking_floatingip_v2.hq_ex01.address
  port_id     = openstack_compute_instance_v2.hq_ex01.network[0].port
}

# =============================================================================
# Workstations
# =============================================================================
resource "openstack_compute_instance_v2" "hq_ws01" {
  name            = "ESN-HQ-WS01"
  image_id        = data.openstack_images_image_v2.windows_2022.id
  flavor_name     = var.workstation_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.51"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2022.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "hq_ws01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "hq_ws01" {
  floating_ip = openstack_networking_floatingip_v2.hq_ws01.address
  port_id     = openstack_compute_instance_v2.hq_ws01.network[0].port
}

resource "openstack_compute_instance_v2" "hq_jmp01" {
  name            = "ESN-HQ-JMP01"
  image_id        = data.openstack_images_image_v2.windows_2025.id
  flavor_name     = var.workstation_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.52"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2025.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "hq_jmp01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "hq_jmp01" {
  floating_ip = openstack_networking_floatingip_v2.hq_jmp01.address
  port_id     = openstack_compute_instance_v2.hq_jmp01.network[0].port
}

# =============================================================================
# IR Workstations (Dynamic Count)
# =============================================================================
resource "openstack_compute_instance_v2" "hq_ir" {
  count           = var.ir_workstation_count
  name            = format("ESN-HQ-IR%02d", count.index + 1)
  image_id        = data.openstack_images_image_v2.windows_2022.id
  flavor_name     = var.workstation_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = format("10.10.10.%d", 101 + count.index)
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2022.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "hq_ir" {
  count = var.ir_workstation_count
  pool  = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "hq_ir" {
  count       = var.ir_workstation_count
  floating_ip = openstack_networking_floatingip_v2.hq_ir[count.index].address
  port_id     = openstack_compute_instance_v2.hq_ir[count.index].network[0].port
}
```

**Step 2: Commit**

```bash
git add opentofu/instances/hq.tf
git commit -m "feat(opentofu): add Corporate HQ instances"
```

---

### Task 4.2: Seneca Falls Plant Instances

**Files:**
- Modify: `opentofu/instances/seneca-falls.tf`

**Step 1: Write Seneca Falls instances**

```hcl
# opentofu/instances/seneca-falls.tf
# Seneca Falls Generating Station (esn-ot.local)

# =============================================================================
# Domain Controller
# =============================================================================
resource "openstack_compute_instance_v2" "sf_dc01" {
  name            = "ESN-SF-DC01"
  image_id        = data.openstack_images_image_v2.windows_2022.id
  flavor_name     = var.dc_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.11"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2022.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "sf_dc01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "sf_dc01" {
  floating_ip = openstack_networking_floatingip_v2.sf_dc01.address
  port_id     = openstack_compute_instance_v2.sf_dc01.network[0].port
}

# =============================================================================
# OT Servers
# =============================================================================
resource "openstack_compute_instance_v2" "sf_hist01" {
  name            = "ESN-SF-HIST01"
  image_id        = data.openstack_images_image_v2.windows_2016.id
  flavor_name     = var.server_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.21"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2016.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "sf_hist01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "sf_hist01" {
  floating_ip = openstack_networking_floatingip_v2.sf_hist01.address
  port_id     = openstack_compute_instance_v2.sf_hist01.network[0].port
}

resource "openstack_compute_instance_v2" "sf_sec01" {
  name            = "ESN-SF-SEC01"
  image_id        = data.openstack_images_image_v2.windows_2019.id
  flavor_name     = var.server_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.22"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "sf_sec01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "sf_sec01" {
  floating_ip = openstack_networking_floatingip_v2.sf_sec01.address
  port_id     = openstack_compute_instance_v2.sf_sec01.network[0].port
}

# =============================================================================
# OT Workstations
# =============================================================================
resource "openstack_compute_instance_v2" "sf_ews01" {
  name            = "ESN-SF-EWS01"
  image_id        = data.openstack_images_image_v2.windows_2019.id
  flavor_name     = var.workstation_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.51"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "sf_ews01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "sf_ews01" {
  floating_ip = openstack_networking_floatingip_v2.sf_ews01.address
  port_id     = openstack_compute_instance_v2.sf_ews01.network[0].port
}

resource "openstack_compute_instance_v2" "sf_hmi01" {
  name            = "ESN-SF-HMI01"
  image_id        = data.openstack_images_image_v2.windows_2016.id
  flavor_name     = var.workstation_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.52"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2016.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "sf_hmi01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "sf_hmi01" {
  floating_ip = openstack_networking_floatingip_v2.sf_hmi01.address
  port_id     = openstack_compute_instance_v2.sf_hmi01.network[0].port
}

resource "openstack_compute_instance_v2" "sf_ops01" {
  name            = "ESN-SF-OPS01"
  image_id        = data.openstack_images_image_v2.windows_2019.id
  flavor_name     = var.workstation_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.53"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "sf_ops01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "sf_ops01" {
  floating_ip = openstack_networking_floatingip_v2.sf_ops01.address
  port_id     = openstack_compute_instance_v2.sf_ops01.network[0].port
}
```

**Step 2: Commit**

```bash
git add opentofu/instances/seneca-falls.tf
git commit -m "feat(opentofu): add Seneca Falls plant instances"
```

---

### Task 4.3: Mohawk Ridge Plant Instances

**Files:**
- Modify: `opentofu/instances/mohawk-ridge.tf`

**Step 1: Write Mohawk Ridge instances**

```hcl
# opentofu/instances/mohawk-ridge.tf
# Mohawk Ridge Nuclear Facility (esn-ot.local)

# =============================================================================
# Domain Controller
# =============================================================================
resource "openstack_compute_instance_v2" "mr_dc01" {
  name            = "ESN-MR-DC01"
  image_id        = data.openstack_images_image_v2.windows_2022.id
  flavor_name     = var.dc_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.11"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2022.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "mr_dc01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "mr_dc01" {
  floating_ip = openstack_networking_floatingip_v2.mr_dc01.address
  port_id     = openstack_compute_instance_v2.mr_dc01.network[0].port
}

# =============================================================================
# OT Servers
# =============================================================================
resource "openstack_compute_instance_v2" "mr_hist01" {
  name            = "ESN-MR-HIST01"
  image_id        = data.openstack_images_image_v2.windows_2016.id
  flavor_name     = var.server_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.21"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2016.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "mr_hist01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "mr_hist01" {
  floating_ip = openstack_networking_floatingip_v2.mr_hist01.address
  port_id     = openstack_compute_instance_v2.mr_hist01.network[0].port
}

resource "openstack_compute_instance_v2" "mr_sec01" {
  name            = "ESN-MR-SEC01"
  image_id        = data.openstack_images_image_v2.windows_2019.id
  flavor_name     = var.server_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.22"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "mr_sec01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "mr_sec01" {
  floating_ip = openstack_networking_floatingip_v2.mr_sec01.address
  port_id     = openstack_compute_instance_v2.mr_sec01.network[0].port
}

# =============================================================================
# OT Workstations
# =============================================================================
resource "openstack_compute_instance_v2" "mr_ews01" {
  name            = "ESN-MR-EWS01"
  image_id        = data.openstack_images_image_v2.windows_2019.id
  flavor_name     = var.workstation_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.51"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "mr_ews01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "mr_ews01" {
  floating_ip = openstack_networking_floatingip_v2.mr_ews01.address
  port_id     = openstack_compute_instance_v2.mr_ews01.network[0].port
}

resource "openstack_compute_instance_v2" "mr_hmi01" {
  name            = "ESN-MR-HMI01"
  image_id        = data.openstack_images_image_v2.windows_2016.id
  flavor_name     = var.workstation_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.52"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2016.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "mr_hmi01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "mr_hmi01" {
  floating_ip = openstack_networking_floatingip_v2.mr_hmi01.address
  port_id     = openstack_compute_instance_v2.mr_hmi01.network[0].port
}

resource "openstack_compute_instance_v2" "mr_ops01" {
  name            = "ESN-MR-OPS01"
  image_id        = data.openstack_images_image_v2.windows_2019.id
  flavor_name     = var.workstation_flavor
  key_pair        = var.keypair
  user_data       = templatefile("${path.module}/cloud-init/windows-base.ps1", {
    admin_password = var.windows_admin_pass
  })

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.53"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "mr_ops01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "mr_ops01" {
  floating_ip = openstack_networking_floatingip_v2.mr_ops01.address
  port_id     = openstack_compute_instance_v2.mr_ops01.network[0].port
}
```

**Step 2: Commit**

```bash
git add opentofu/instances/mohawk-ridge.tf
git commit -m "feat(opentofu): add Mohawk Ridge plant instances"
```

---

### Task 4.4: Red Team Instances

**Files:**
- Modify: `opentofu/instances/redteam.tf`

**Step 1: Write Red Team instances**

```hcl
# opentofu/instances/redteam.tf
# Red Team Attack Boxes

resource "openstack_compute_instance_v2" "rt_atk" {
  count           = var.redteam_count
  name            = format("ESN-RT-ATK%02d", count.index + 1)
  image_id        = data.openstack_images_image_v2.kali.id
  flavor_name     = var.linux_flavor
  key_pair        = var.keypair
  user_data       = file("${path.module}/cloud-init/kali-base.yaml")

  network {
    uuid        = openstack_networking_network_v2.rt.id
    fixed_ip_v4 = format("10.10.99.%d", 101 + count.index)
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.kali.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.linux_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "rt_atk" {
  count = var.redteam_count
  pool  = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "rt_atk" {
  count       = var.redteam_count
  floating_ip = openstack_networking_floatingip_v2.rt_atk[count.index].address
  port_id     = openstack_compute_instance_v2.rt_atk[count.index].network[0].port
}
```

**Step 2: Commit**

```bash
git add opentofu/instances/redteam.tf
git commit -m "feat(opentofu): add Red Team Kali instances"
```

---

### Task 4.5: Defense Stack Instances

**Files:**
- Modify: `opentofu/instances/defense.tf`

**Step 1: Write Defense instances**

```hcl
# opentofu/instances/defense.tf
# Defense Stack - Wazuh, Velociraptor, Admin

# =============================================================================
# Wazuh SIEM
# =============================================================================
resource "openstack_compute_instance_v2" "def_siem01" {
  name            = "ESN-DEF-SIEM01"
  image_id        = data.openstack_images_image_v2.rocky10.id
  flavor_name     = var.linux_flavor
  key_pair        = var.keypair
  user_data       = file("${path.module}/cloud-init/rocky-wazuh.yaml")

  network {
    uuid        = openstack_networking_network_v2.def.id
    fixed_ip_v4 = "10.10.50.21"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.rocky10.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = 100  # Wazuh needs more space
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "def_siem01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "def_siem01" {
  floating_ip = openstack_networking_floatingip_v2.def_siem01.address
  port_id     = openstack_compute_instance_v2.def_siem01.network[0].port
}

# =============================================================================
# Velociraptor DFIR
# =============================================================================
resource "openstack_compute_instance_v2" "def_dfir01" {
  name            = "ESN-DEF-DFIR01"
  image_id        = data.openstack_images_image_v2.rocky10.id
  flavor_name     = var.linux_flavor
  key_pair        = var.keypair
  user_data       = file("${path.module}/cloud-init/rocky-velociraptor.yaml")

  network {
    uuid        = openstack_networking_network_v2.def.id
    fixed_ip_v4 = "10.10.50.22"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.rocky10.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.linux_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "def_dfir01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "def_dfir01" {
  floating_ip = openstack_networking_floatingip_v2.def_dfir01.address
  port_id     = openstack_compute_instance_v2.def_dfir01.network[0].port
}

# =============================================================================
# Admin Jump Box
# =============================================================================
resource "openstack_compute_instance_v2" "def_adm01" {
  name            = "ESN-DEF-ADM01"
  image_id        = data.openstack_images_image_v2.rocky9.id
  flavor_name     = var.linux_flavor
  key_pair        = var.keypair
  user_data       = file("${path.module}/cloud-init/rocky-admin.yaml")

  network {
    uuid        = openstack_networking_network_v2.def.id
    fixed_ip_v4 = "10.10.50.11"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.rocky9.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.linux_volume_size
    boot_index            = 0
    delete_on_termination = true
  }
}

resource "openstack_networking_floatingip_v2" "def_adm01" {
  pool = var.external_network
}

resource "openstack_networking_floatingip_associate_v2" "def_adm01" {
  floating_ip = openstack_networking_floatingip_v2.def_adm01.address
  port_id     = openstack_compute_instance_v2.def_adm01.network[0].port
}
```

**Step 2: Commit**

```bash
git add opentofu/instances/defense.tf
git commit -m "feat(opentofu): add Defense stack instances"
```

---

### Task 4.6: OpenTofu Outputs

**Files:**
- Modify: `opentofu/outputs.tf`

**Step 1: Write outputs for Ansible inventory**

```hcl
# opentofu/outputs.tf
# Outputs for Ansible inventory generation

output "hq_hosts" {
  description = "Corporate HQ hosts"
  value = {
    domain_controllers = {
      "ESN-HQ-DC01" = {
        internal_ip = "10.10.10.11"
        floating_ip = openstack_networking_floatingip_v2.hq_dc01.address
        image       = var.windows_2022_image
        role        = "primary_dc"
      }
      "ESN-HQ-DC02" = {
        internal_ip = "10.10.10.12"
        floating_ip = openstack_networking_floatingip_v2.hq_dc02.address
        image       = var.windows_2022_image
        role        = "secondary_dc"
      }
    }
    servers = {
      "ESN-HQ-FS01" = {
        internal_ip = "10.10.10.21"
        floating_ip = openstack_networking_floatingip_v2.hq_fs01.address
        image       = var.windows_2019_image
        role        = "file_server"
      }
      "ESN-HQ-EX01" = {
        internal_ip = "10.10.10.22"
        floating_ip = openstack_networking_floatingip_v2.hq_ex01.address
        image       = var.windows_2019_image
        role        = "mail_server"
      }
    }
    workstations = {
      "ESN-HQ-WS01" = {
        internal_ip = "10.10.10.51"
        floating_ip = openstack_networking_floatingip_v2.hq_ws01.address
        image       = var.windows_2022_image
        role        = "admin_workstation"
      }
      "ESN-HQ-JMP01" = {
        internal_ip = "10.10.10.52"
        floating_ip = openstack_networking_floatingip_v2.hq_jmp01.address
        image       = var.windows_2025_image
        role        = "jump_box"
      }
    }
    ir_workstations = {
      for idx, instance in openstack_compute_instance_v2.hq_ir : instance.name => {
        internal_ip = format("10.10.10.%d", 101 + idx)
        floating_ip = openstack_networking_floatingip_v2.hq_ir[idx].address
        image       = var.windows_2022_image
        role        = "ir_workstation"
      }
    }
  }
}

output "sf_hosts" {
  description = "Seneca Falls plant hosts"
  value = {
    domain_controllers = {
      "ESN-SF-DC01" = {
        internal_ip = "10.10.20.11"
        floating_ip = openstack_networking_floatingip_v2.sf_dc01.address
        image       = var.windows_2022_image
        role        = "plant_dc"
      }
    }
    servers = {
      "ESN-SF-HIST01" = {
        internal_ip = "10.10.20.21"
        floating_ip = openstack_networking_floatingip_v2.sf_hist01.address
        image       = var.windows_2016_image
        role        = "historian"
      }
      "ESN-SF-SEC01" = {
        internal_ip = "10.10.20.22"
        floating_ip = openstack_networking_floatingip_v2.sf_sec01.address
        image       = var.windows_2019_image
        role        = "security_system"
      }
    }
    workstations = {
      "ESN-SF-EWS01" = {
        internal_ip = "10.10.20.51"
        floating_ip = openstack_networking_floatingip_v2.sf_ews01.address
        image       = var.windows_2019_image
        role        = "engineering_workstation"
      }
      "ESN-SF-HMI01" = {
        internal_ip = "10.10.20.52"
        floating_ip = openstack_networking_floatingip_v2.sf_hmi01.address
        image       = var.windows_2016_image
        role        = "hmi"
      }
      "ESN-SF-OPS01" = {
        internal_ip = "10.10.20.53"
        floating_ip = openstack_networking_floatingip_v2.sf_ops01.address
        image       = var.windows_2019_image
        role        = "operator_console"
      }
    }
  }
}

output "mr_hosts" {
  description = "Mohawk Ridge plant hosts"
  value = {
    domain_controllers = {
      "ESN-MR-DC01" = {
        internal_ip = "10.10.30.11"
        floating_ip = openstack_networking_floatingip_v2.mr_dc01.address
        image       = var.windows_2022_image
        role        = "plant_dc"
      }
    }
    servers = {
      "ESN-MR-HIST01" = {
        internal_ip = "10.10.30.21"
        floating_ip = openstack_networking_floatingip_v2.mr_hist01.address
        image       = var.windows_2016_image
        role        = "historian"
      }
      "ESN-MR-SEC01" = {
        internal_ip = "10.10.30.22"
        floating_ip = openstack_networking_floatingip_v2.mr_sec01.address
        image       = var.windows_2019_image
        role        = "security_system"
      }
    }
    workstations = {
      "ESN-MR-EWS01" = {
        internal_ip = "10.10.30.51"
        floating_ip = openstack_networking_floatingip_v2.mr_ews01.address
        image       = var.windows_2019_image
        role        = "engineering_workstation"
      }
      "ESN-MR-HMI01" = {
        internal_ip = "10.10.30.52"
        floating_ip = openstack_networking_floatingip_v2.mr_hmi01.address
        image       = var.windows_2016_image
        role        = "hmi"
      }
      "ESN-MR-OPS01" = {
        internal_ip = "10.10.30.53"
        floating_ip = openstack_networking_floatingip_v2.mr_ops01.address
        image       = var.windows_2019_image
        role        = "operator_console"
      }
    }
  }
}

output "defense_hosts" {
  description = "Defense stack hosts"
  value = {
    "ESN-DEF-SIEM01" = {
      internal_ip = "10.10.50.21"
      floating_ip = openstack_networking_floatingip_v2.def_siem01.address
      image       = var.rocky10_image
      role        = "wazuh"
    }
    "ESN-DEF-DFIR01" = {
      internal_ip = "10.10.50.22"
      floating_ip = openstack_networking_floatingip_v2.def_dfir01.address
      image       = var.rocky10_image
      role        = "velociraptor"
    }
    "ESN-DEF-ADM01" = {
      internal_ip = "10.10.50.11"
      floating_ip = openstack_networking_floatingip_v2.def_adm01.address
      image       = var.rocky9_image
      role        = "admin"
    }
  }
}

output "redteam_hosts" {
  description = "Red team attack boxes"
  value = {
    for idx, instance in openstack_compute_instance_v2.rt_atk : instance.name => {
      internal_ip = format("10.10.99.%d", 101 + idx)
      floating_ip = openstack_networking_floatingip_v2.rt_atk[idx].address
      image       = var.kali_image
      role        = "attack_box"
    }
  }
}

output "windows_admin_pass" {
  description = "Windows admin password (for Ansible)"
  value       = var.windows_admin_pass
  sensitive   = true
}
```

**Step 2: Commit**

```bash
git add opentofu/outputs.tf
git commit -m "feat(opentofu): add outputs for Ansible inventory generation"
```

---

### Task 4.7: Create Default tfvars

**Files:**
- Create: `opentofu/scram.tfvars`

**Step 1: Write default variable values**

```hcl
# opentofu/scram.tfvars
# Default values for SCRAM deployment

environment = "dev"

# Network
external_network = "MAIN-NAT"

# Images (RIT OpenStack)
windows_2016_image = "WindowsServer2016"
windows_2019_image = "WindowsServer2019"
windows_2022_image = "WindowsServer2022"
windows_2025_image = "WindowsServer2025"
kali_image         = "Kali2025"
rocky9_image       = "rockylinux-9-server"
rocky10_image      = "rockylinux-10-server"

# Flavors
dc_flavor          = "large"
server_flavor      = "medium"
workstation_flavor = "medium"
linux_flavor       = "medium"

# SSH key
keypair = "homefedora"

# Dynamic counts
ir_workstation_count = 5
redteam_count        = 3

# Volume sizes (GB)
windows_volume_size = 100
linux_volume_size   = 50
```

**Step 2: Commit**

```bash
git add opentofu/scram.tfvars
git commit -m "feat(opentofu): add default tfvars"
```

---

## Phase 5: Ansible Base Configuration

### Task 5.1: Ansible Configuration File

**Files:**
- Modify: `ansible/ansible.cfg`

**Step 1: Write Ansible configuration**

```ini
# ansible/ansible.cfg
[defaults]
inventory = inventory/hosts.yml
roles_path = roles
host_key_checking = False
retry_files_enabled = False
gathering = smart
fact_caching = jsonfile
fact_caching_connection = /tmp/ansible_facts
fact_caching_timeout = 3600

# Windows settings
stdout_callback = yaml
callback_whitelist = timer, profile_tasks

[privilege_escalation]
become = False

[ssh_connection]
pipelining = True
ssh_args = -o ControlMaster=auto -o ControlPersist=60s

[winrm]
transport = ntlm
server_cert_validation = ignore
```

**Step 2: Commit**

```bash
git add ansible/ansible.cfg
git commit -m "feat(ansible): add ansible.cfg"
```

---

### Task 5.2: Ansible Group Variables - All

**Files:**
- Create: `ansible/inventory/group_vars/all.yml`

**Step 1: Write global variables**

```yaml
# ansible/inventory/group_vars/all.yml
---
# Domain configuration
esn_local:
  domain: "esn.local"
  netbios: "ESN"
  dc_ip: "10.10.10.11"
  site: "Albany-HQ"

esn_ot_local:
  domain: "esn-ot.local"
  netbios: "ESNOT"
  dc_ip: "10.10.20.11"
  site: "SenecaFalls"

# Windows connection defaults
ansible_user: Administrator
ansible_password: "{{ vault_windows_admin_pass }}"
ansible_connection: winrm
ansible_winrm_transport: ntlm
ansible_winrm_server_cert_validation: ignore
ansible_port: 5985

# Linux connection defaults (override per group)
linux_ansible_user: root
linux_ansible_connection: ssh

# Common paths
scripts_path: /opt/scram/scripts
logs_path: /var/log/scram
```

**Step 2: Commit**

```bash
git add ansible/inventory/group_vars/all.yml
git commit -m "feat(ansible): add global group variables"
```

---

### Task 5.3: Ansible Group Variables - ESN Local

**Files:**
- Create: `ansible/inventory/group_vars/esn_local.yml`

**Step 1: Write esn.local variables**

```yaml
# ansible/inventory/group_vars/esn_local.yml
---
# Corporate domain settings
domain_name: "{{ esn_local.domain }}"
domain_netbios: "{{ esn_local.netbios }}"
domain_dn: "DC=esn,DC=local"

# Forest settings
forest_mode: "WinThreshold"
domain_mode: "WinThreshold"

# DNS settings
dns_forwarders:
  - "8.8.8.8"
  - "8.8.4.4"

# ADCS settings
install_adcs: true
ca_common_name: "ESN-ROOT-CA"

# Site configuration
ad_site: "{{ esn_local.site }}"
ad_subnet: "10.10.10.0/24"
```

**Step 2: Commit**

```bash
git add ansible/inventory/group_vars/esn_local.yml
git commit -m "feat(ansible): add esn.local group variables"
```

---

### Task 5.4: Ansible Group Variables - ESN OT Local

**Files:**
- Create: `ansible/inventory/group_vars/esn_ot_local.yml`

**Step 1: Write esn-ot.local variables**

```yaml
# ansible/inventory/group_vars/esn_ot_local.yml
---
# OT domain settings
domain_name: "{{ esn_ot_local.domain }}"
domain_netbios: "{{ esn_ot_local.netbios }}"
domain_dn: "DC=esn-ot,DC=local"

# Forest settings
forest_mode: "WinThreshold"
domain_mode: "WinThreshold"

# DNS settings
dns_forwarders:
  - "10.10.10.11"  # ESN-HQ-DC01
  - "8.8.8.8"

# Trust settings
trust_target_domain: "esn.local"
trust_type: "Forest"
trust_direction: "Bidirectional"

# Sites
ad_sites:
  - name: "SenecaFalls"
    subnet: "10.10.20.0/24"
  - name: "MohawkRidge"
    subnet: "10.10.30.0/24"
```

**Step 2: Commit**

```bash
git add ansible/inventory/group_vars/esn_ot_local.yml
git commit -m "feat(ansible): add esn-ot.local group variables"
```

---

### Task 5.5: Ansible Vault File (Template)

**Files:**
- Create: `ansible/inventory/group_vars/vault.yml.example`

**Step 1: Write vault template**

```yaml
# ansible/inventory/group_vars/vault.yml.example
# Copy to vault.yml and encrypt with: ansible-vault encrypt vault.yml
---
vault_windows_admin_pass: "ESNuclear2025!"
vault_domain_admin_pass: "D0m@inAdm!n2025"
vault_safe_mode_pass: "S@feM0de2025!"
vault_trust_password: "Tru$tP@ss2025"
```

**Step 2: Commit**

```bash
git add ansible/inventory/group_vars/vault.yml.example
git commit -m "feat(ansible): add vault template"
```

---

### Task 5.6: Master Playbook

**Files:**
- Modify: `ansible/site.yml`

**Step 1: Write master playbook**

```yaml
# ansible/site.yml
# SCRAM Master Playbook
---
- name: "Phase 1: Base Windows Configuration"
  import_playbook: playbooks/01-windows-base.yml
  tags: [phase1, windows-base]

- name: "Phase 2: Domain Controllers (esn.local)"
  import_playbook: playbooks/02-esn-local-dc.yml
  tags: [phase2, esn-local, dc]

- name: "Phase 3: Domain Controllers (esn-ot.local)"
  import_playbook: playbooks/03-esn-ot-dc.yml
  tags: [phase3, esn-ot, dc]

- name: "Phase 4: Forest Trust"
  import_playbook: playbooks/04-forest-trust.yml
  tags: [phase4, trust]

- name: "Phase 5: Domain Join Members"
  import_playbook: playbooks/05-domain-join.yml
  tags: [phase5, domain-join]

- name: "Phase 6: Users and Groups"
  import_playbook: playbooks/06-users-groups.yml
  tags: [phase6, users, groups]

- name: "Phase 7: Vulnerabilities"
  import_playbook: playbooks/07-vulnerabilities.yml
  tags: [phase7, vulns]

- name: "Phase 8: ADCS"
  import_playbook: playbooks/08-adcs.yml
  tags: [phase8, adcs]

- name: "Phase 9: Defense Stack"
  import_playbook: playbooks/09-defense.yml
  tags: [phase9, defense]

- name: "Phase 10: Agent Deployment"
  import_playbook: playbooks/10-agents.yml
  tags: [phase10, agents]

- name: "Phase 11: Red Team Prep"
  import_playbook: playbooks/11-redteam.yml
  tags: [phase11, redteam]
```

**Step 2: Commit**

```bash
git add ansible/site.yml
git commit -m "feat(ansible): add master playbook"
```

---

## Phase 6: Inventory Generator Script

### Task 6.1: Python Inventory Generator

**Files:**
- Create: `scripts/import-tofu-to-ansible.py`

**Step 1: Write inventory generator**

```python
#!/usr/bin/env python3
"""
Generate Ansible inventory from OpenTofu state.
Usage: python3 import-tofu-to-ansible.py [--tfstate PATH] [--output PATH]
"""

import json
import argparse
import subprocess
import sys
from pathlib import Path


def get_tofu_output():
    """Get outputs from OpenTofu."""
    try:
        result = subprocess.run(
            ["tofu", "output", "-json"],
            capture_output=True,
            text=True,
            cwd=Path(__file__).parent.parent / "opentofu",
            check=True
        )
        return json.loads(result.stdout)
    except subprocess.CalledProcessError as e:
        print(f"Error running tofu output: {e.stderr}", file=sys.stderr)
        sys.exit(1)
    except json.JSONDecodeError as e:
        print(f"Error parsing tofu output: {e}", file=sys.stderr)
        sys.exit(1)


def generate_inventory(outputs):
    """Generate Ansible inventory YAML from outputs."""

    inventory = {
        "all": {
            "children": {
                "esn_local": {
                    "children": {
                        "hq_domain_controllers": {"hosts": {}},
                        "hq_servers": {"hosts": {}},
                        "hq_workstations": {"hosts": {}},
                        "ir_workstations": {"hosts": {}},
                    }
                },
                "esn_ot_local": {
                    "children": {
                        "sf_domain_controllers": {"hosts": {}},
                        "sf_servers": {"hosts": {}},
                        "sf_workstations": {"hosts": {}},
                        "mr_domain_controllers": {"hosts": {}},
                        "mr_servers": {"hosts": {}},
                        "mr_workstations": {"hosts": {}},
                    }
                },
                "defense": {"hosts": {}},
                "redteam": {"hosts": {}},
                "windows": {"children": ["esn_local", "esn_ot_local"]},
                "linux": {"children": ["defense", "redteam"]},
            }
        }
    }

    # Process HQ hosts
    hq = outputs.get("hq_hosts", {}).get("value", {})

    for name, info in hq.get("domain_controllers", {}).items():
        inventory["all"]["children"]["esn_local"]["children"]["hq_domain_controllers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "dc_role": info["role"],
        }

    for name, info in hq.get("servers", {}).items():
        inventory["all"]["children"]["esn_local"]["children"]["hq_servers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "server_role": info["role"],
        }

    for name, info in hq.get("workstations", {}).items():
        inventory["all"]["children"]["esn_local"]["children"]["hq_workstations"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }

    for name, info in hq.get("ir_workstations", {}).items():
        inventory["all"]["children"]["esn_local"]["children"]["ir_workstations"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }

    # Process SF hosts
    sf = outputs.get("sf_hosts", {}).get("value", {})

    for name, info in sf.get("domain_controllers", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["sf_domain_controllers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "dc_role": info["role"],
        }

    for name, info in sf.get("servers", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["sf_servers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "server_role": info["role"],
        }

    for name, info in sf.get("workstations", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["sf_workstations"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }

    # Process MR hosts
    mr = outputs.get("mr_hosts", {}).get("value", {})

    for name, info in mr.get("domain_controllers", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["mr_domain_controllers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "dc_role": info["role"],
        }

    for name, info in mr.get("servers", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["mr_servers"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "server_role": info["role"],
        }

    for name, info in mr.get("workstations", {}).items():
        inventory["all"]["children"]["esn_ot_local"]["children"]["mr_workstations"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
        }

    # Process defense hosts
    defense = outputs.get("defense_hosts", {}).get("value", {})
    for name, info in defense.items():
        inventory["all"]["children"]["defense"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "ansible_user": "root",
            "ansible_connection": "ssh",
        }

    # Process redteam hosts
    redteam = outputs.get("redteam_hosts", {}).get("value", {})
    for name, info in redteam.items():
        inventory["all"]["children"]["redteam"]["hosts"][name] = {
            "ansible_host": info["floating_ip"],
            "internal_ip": info["internal_ip"],
            "ansible_user": "root",
            "ansible_connection": "ssh",
        }

    return inventory


def write_yaml(inventory, output_path):
    """Write inventory as YAML."""
    import yaml

    with open(output_path, 'w') as f:
        f.write("# Auto-generated by import-tofu-to-ansible.py\n")
        f.write("# Do not edit manually - regenerate with: python3 scripts/import-tofu-to-ansible.py\n")
        f.write("---\n")
        yaml.dump(inventory, f, default_flow_style=False, sort_keys=False)

    print(f"Inventory written to {output_path}")


def main():
    parser = argparse.ArgumentParser(description="Generate Ansible inventory from OpenTofu")
    parser.add_argument("--output", "-o", default="ansible/inventory/hosts.yml",
                        help="Output path for inventory file")
    args = parser.parse_args()

    outputs = get_tofu_output()
    inventory = generate_inventory(outputs)

    output_path = Path(__file__).parent.parent / args.output
    output_path.parent.mkdir(parents=True, exist_ok=True)

    write_yaml(inventory, output_path)


if __name__ == "__main__":
    main()
```

**Step 2: Make executable and commit**

```bash
chmod +x scripts/import-tofu-to-ansible.py
git add scripts/import-tofu-to-ansible.py
git commit -m "feat(scripts): add OpenTofu to Ansible inventory generator"
```

---

## Phase 7: Deployment Scripts

### Task 7.1: Deploy Script

**Files:**
- Create: `scripts/deploy.sh`

**Step 1: Write deploy script**

```bash
#!/bin/bash
# scripts/deploy.sh
# Full SCRAM deployment

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║  SCRAM - Security Cyber Range for Active-directory Mastery   ║"
echo "║  Full Deployment                                              ║"
echo "╚═══════════════════════════════════════════════════════════════╝"

# Check for OpenStack credentials
if [ -z "$OS_APPLICATION_CREDENTIAL_ID" ]; then
    echo "ERROR: OpenStack credentials not loaded"
    echo "Run: source /root/app-cred-openrc.sh"
    exit 1
fi

# Phase 1: OpenTofu
echo ""
echo "=== Phase 1: Provisioning Infrastructure ==="
cd "$PROJECT_DIR/opentofu"

if [ ! -d ".terraform" ]; then
    echo "Initializing OpenTofu..."
    tofu init
fi

echo "Planning deployment..."
tofu plan -var-file=scram.tfvars -out=tfplan

echo "Applying deployment..."
tofu apply tfplan

# Phase 2: Generate Inventory
echo ""
echo "=== Phase 2: Generating Ansible Inventory ==="
cd "$PROJECT_DIR"
python3 scripts/import-tofu-to-ansible.py

# Phase 3: Wait for VMs
echo ""
echo "=== Phase 3: Waiting for VMs to be ready ==="
echo "Waiting 120 seconds for Windows VMs to initialize..."
sleep 120

# Phase 4: Ansible
echo ""
echo "=== Phase 4: Configuring with Ansible ==="
cd "$PROJECT_DIR/ansible"

echo "Running Ansible playbook..."
ansible-playbook site.yml

echo ""
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║  Deployment Complete!                                         ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
```

**Step 2: Make executable and commit**

```bash
chmod +x scripts/deploy.sh
git add scripts/deploy.sh
git commit -m "feat(scripts): add deployment script"
```

---

### Task 7.2: Destroy Script

**Files:**
- Create: `scripts/destroy.sh`

**Step 1: Write destroy script**

```bash
#!/bin/bash
# scripts/destroy.sh
# Destroy all SCRAM resources

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║  SCRAM - Destroy All Resources                                ║"
echo "╚═══════════════════════════════════════════════════════════════╝"

# Check for OpenStack credentials
if [ -z "$OS_APPLICATION_CREDENTIAL_ID" ]; then
    echo "ERROR: OpenStack credentials not loaded"
    echo "Run: source /root/app-cred-openrc.sh"
    exit 1
fi

# Confirm destruction
echo ""
echo "WARNING: This will destroy all SCRAM resources!"
read -p "Type 'destroy' to confirm: " confirm

if [ "$confirm" != "destroy" ]; then
    echo "Aborted."
    exit 1
fi

cd "$PROJECT_DIR/opentofu"

echo ""
echo "Destroying infrastructure..."
tofu destroy -var-file=scram.tfvars -auto-approve

echo ""
echo "Cleanup complete."
```

**Step 2: Make executable and commit**

```bash
chmod +x scripts/destroy.sh
git add scripts/destroy.sh
git commit -m "feat(scripts): add destroy script"
```

---

## Phase 8: Initial Ansible Playbooks (Stubs)

### Task 8.1: Create Playbook Stubs

**Files:**
- Create: All playbook files in `ansible/playbooks/`

**Step 1: Create playbook stubs**

Create each playbook with a basic structure. These will be filled in during later implementation phases.

```yaml
# ansible/playbooks/01-windows-base.yml
---
- name: Windows Base Configuration
  hosts: windows
  gather_facts: no
  tasks:
    - name: Wait for WinRM
      ansible.builtin.wait_for_connection:
        timeout: 300

    - name: Gather facts
      ansible.builtin.setup:

    - name: Ensure WinRM is configured
      ansible.windows.win_shell: |
        winrm quickconfig -q
      ignore_errors: yes
```

```yaml
# ansible/playbooks/02-esn-local-dc.yml
---
- name: Configure esn.local Domain Controllers
  hosts: hq_domain_controllers
  gather_facts: yes
  tasks:
    - name: Placeholder - DC configuration
      ansible.builtin.debug:
        msg: "TODO: Implement DC promotion for esn.local"
```

```yaml
# ansible/playbooks/03-esn-ot-dc.yml
---
- name: Configure esn-ot.local Domain Controllers
  hosts: sf_domain_controllers:mr_domain_controllers
  gather_facts: yes
  tasks:
    - name: Placeholder - OT DC configuration
      ansible.builtin.debug:
        msg: "TODO: Implement DC promotion for esn-ot.local"
```

```yaml
# ansible/playbooks/04-forest-trust.yml
---
- name: Configure Forest Trust
  hosts: hq_domain_controllers[0]
  gather_facts: yes
  tasks:
    - name: Placeholder - Forest trust
      ansible.builtin.debug:
        msg: "TODO: Implement two-way forest trust"
```

```yaml
# ansible/playbooks/05-domain-join.yml
---
- name: Join Members to Domain
  hosts: hq_servers:hq_workstations:ir_workstations:sf_servers:sf_workstations:mr_servers:mr_workstations
  gather_facts: yes
  tasks:
    - name: Placeholder - Domain join
      ansible.builtin.debug:
        msg: "TODO: Implement domain join"
```

```yaml
# ansible/playbooks/06-users-groups.yml
---
- name: Configure Users and Groups
  hosts: hq_domain_controllers[0]:sf_domain_controllers[0]
  gather_facts: yes
  tasks:
    - name: Placeholder - Users and groups
      ansible.builtin.debug:
        msg: "TODO: Implement user/group creation"
```

```yaml
# ansible/playbooks/07-vulnerabilities.yml
---
- name: Configure Vulnerabilities
  hosts: windows
  gather_facts: yes
  tasks:
    - name: Placeholder - Vulnerabilities
      ansible.builtin.debug:
        msg: "TODO: Implement vulnerable configurations"
```

```yaml
# ansible/playbooks/08-adcs.yml
---
- name: Configure ADCS
  hosts: hq_domain_controllers[0]
  gather_facts: yes
  tasks:
    - name: Placeholder - ADCS
      ansible.builtin.debug:
        msg: "TODO: Implement ADCS with vulnerable templates"
```

```yaml
# ansible/playbooks/09-defense.yml
---
- name: Configure Defense Stack
  hosts: defense
  gather_facts: yes
  tasks:
    - name: Placeholder - Defense stack
      ansible.builtin.debug:
        msg: "TODO: Implement Wazuh and Velociraptor servers"
```

```yaml
# ansible/playbooks/10-agents.yml
---
- name: Deploy Monitoring Agents
  hosts: windows
  gather_facts: yes
  tasks:
    - name: Placeholder - Agent deployment
      ansible.builtin.debug:
        msg: "TODO: Deploy Wazuh and Velociraptor agents"
```

```yaml
# ansible/playbooks/11-redteam.yml
---
- name: Configure Red Team Boxes
  hosts: redteam
  gather_facts: yes
  tasks:
    - name: Placeholder - Red team setup
      ansible.builtin.debug:
        msg: "TODO: Configure Kali boxes"
```

**Step 2: Create all playbook files**

```bash
for i in 01-windows-base 02-esn-local-dc 03-esn-ot-dc 04-forest-trust 05-domain-join 06-users-groups 07-vulnerabilities 08-adcs 09-defense 10-agents 11-redteam; do
  touch ansible/playbooks/${i}.yml
done
```

**Step 3: Commit**

```bash
git add ansible/playbooks/
git commit -m "feat(ansible): add playbook stubs for all phases"
```

---

## Summary: Phase 1-8 Complete

After completing these tasks, you will have:

1. **Project scaffold** with proper directory structure
2. **OpenTofu configuration** for all 20+ VMs across 5 networks
3. **Cloud-init scripts** for Windows and Linux VMs
4. **Ansible structure** with inventory, group vars, and master playbook
5. **Inventory generator** to sync OpenTofu → Ansible
6. **Deployment scripts** for provisioning and teardown

**Next phases** (future implementation plans):
- Phase 9-15: Detailed Ansible roles for DC promotion, domain join, users/groups
- Phase 16-20: Vulnerability configuration (Kerberoasting, delegation, ADCS)
- Phase 21-25: Defense stack configuration (Wazuh, Velociraptor)
- Phase 26-28: Agent deployment and testing

---

## Validation Checkpoint

After completing all tasks, verify:

```bash
# Check directory structure
tree -L 3 --dirsfirst

# Validate OpenTofu
cd opentofu && tofu validate

# Check Ansible syntax
cd ../ansible && ansible-playbook site.yml --syntax-check
```
