# SCRAM Design Document

**Project:** SCRAM - Security Cyber Range for Active-directory Mastery
**Date:** 2026-01-14
**Status:** Approved

---

## 1. Overview & Architecture

### Project Identity

- **Name:** SCRAM - Security Cyber Range for Active-directory Mastery
- **Theme:** Empire State Nuclear (ESN) - fictional nuclear utility in upstate New York
- **Purpose:** Purple team training for IR response, detection, and offensive security at RIT's Cyber Range

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                        RIT OpenStack (MAIN-NAT)                      │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌──────────────────┐    Two-Way    ┌──────────────────────────┐   │
│  │   esn.local      │◄────Trust────►│     esn-ot.local         │   │
│  │   (Corporate)    │               │   (Operations/OT)        │   │
│  │                  │               │                          │   │
│  │  - Albany HQ     │               │  - Seneca Falls Station  │   │
│  │  - IR Students   │               │  - Mohawk Ridge Facility │   │
│  └──────────────────┘               └──────────────────────────┘   │
│                                                                      │
│  ┌──────────────────┐               ┌──────────────────────────┐   │
│  │  Red Team Net    │               │   Defense Stack          │   │
│  │  (Kali boxes)    │               │   (Wazuh, Velociraptor)  │   │
│  └──────────────────┘               └──────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### Design Principles

1. **GOAD-inspired** - Leverage proven Ansible roles and vulnerability patterns
2. **OpenStack-native** - OpenTofu provisioning adapted from cdt-automation
3. **Scalable** - Configurable student VM counts (IR workstations, Kali boxes)
4. **Modular logging** - Swappable detection stack (Wazuh/Velociraptor/Splunk)
5. **OT-ready** - Structure supports future ICS simulator integration

---

## 2. Forest & Domain Structure

### Forest: `esn.local` (Corporate IT)

| Attribute | Value |
|-----------|-------|
| Forest Root | `esn.local` |
| Site | Albany HQ |
| Function | Corporate IT, administrative functions, student IR ops |

**Organizational Units (esn.local):**

```
esn.local
├── OU=Corporate
│   ├── OU=IT
│   ├── OU=HR
│   ├── OU=Finance
│   ├── OU=Executive
│   ├── OU=Legal
│   ├── OU=Engineering
│   ├── OU=Regulatory
│   ├── OU=SecurityOps
│   ├── OU=Facilities
│   ├── OU=Communications
│   └── OU=VendorMgmt
├── OU=Servers
├── OU=Workstations
├── OU=IRTeam          ← Student IR workstations here
└── OU=ServiceAccounts
```

### Forest: `esn-ot.local` (Operations/OT)

| Attribute | Value |
|-----------|-------|
| Forest Root | `esn-ot.local` |
| Sites | Seneca Falls, Mohawk Ridge |
| Function | Plant operations, control systems, OT networks |

**Organizational Units (esn-ot.local):**

```
esn-ot.local
├── OU=SenecaFalls
│   ├── OU=ControlRoom
│   ├── OU=PlantEngineering
│   ├── OU=Maintenance
│   ├── OU=HealthPhysics
│   ├── OU=Security
│   ├── OU=Chemistry
│   ├── OU=Training
│   ├── OU=EmergencyResponse
│   ├── OU=OutageMgmt
│   ├── OU=FuelHandling
│   └── OU=Licensing
├── OU=MohawkRidge
│   └── (same structure)
├── OU=Servers
├── OU=OTSystems
└── OU=ServiceAccounts
```

### Trust Configuration

- Two-way forest trust between `esn.local` ↔ `esn-ot.local`
- SID filtering disabled (vulnerable by design)
- Enables cross-forest Kerberoasting, delegation attacks, and credential reuse scenarios

---

## 3. VM Distribution & Naming

**Naming Convention:** `ESN-<SITE>-<ROLE><##>`

- Sites: HQ (Albany), SF (Seneca Falls), MR (Mohawk Ridge), RT (Red Team)

### Corporate HQ - Albany (`esn.local`)

| VM Name | Role | Image | Notes |
|---------|------|-------|-------|
| ESN-HQ-DC01 | Primary DC | WindowsServer2022 | FSMO roles, ADCS |
| ESN-HQ-DC02 | Secondary DC | WindowsServer2022 | Replication, backup |
| ESN-HQ-FS01 | File Server | WindowsServer2019 | SMB shares, DFS |
| ESN-HQ-EX01 | Mail Server | WindowsServer2019 | Exchange or hMailServer |
| ESN-HQ-WS01 | IT Admin Workstation | WindowsServer2022 | Admin tools, RDP jump |
| ESN-HQ-JMP01 | Bastion/Jump Box | WindowsServer2025 | External access point |
| ESN-HQ-IR01..N | IR Workstations | WindowsServer2022 | Student blue team (variable) |

### Seneca Falls Station (`esn-ot.local`)

| VM Name | Role | Image | Notes |
|---------|------|-------|-------|
| ESN-SF-DC01 | Plant DC | WindowsServer2022 | Site domain controller |
| ESN-SF-HIST01 | Historian | WindowsServer2016 | Legacy OT historian |
| ESN-SF-EWS01 | Engineering WS | WindowsServer2019 | Engineering tools |
| ESN-SF-HMI01 | HMI Workstation | WindowsServer2016 | Legacy SCADA HMI |
| ESN-SF-OPS01 | Operator Console | WindowsServer2019 | Control room ops |
| ESN-SF-SEC01 | Security System | WindowsServer2019 | Badge/access control |

### Mohawk Ridge Facility (`esn-ot.local`)

| VM Name | Role | Image | Notes |
|---------|------|-------|-------|
| ESN-MR-DC01 | Plant DC | WindowsServer2022 | Site domain controller |
| ESN-MR-HIST01 | Historian | WindowsServer2016 | Legacy OT historian |
| ESN-MR-EWS01 | Engineering WS | WindowsServer2019 | Engineering tools |
| ESN-MR-HMI01 | HMI Workstation | WindowsServer2016 | Legacy SCADA HMI |
| ESN-MR-OPS01 | Operator Console | WindowsServer2019 | Control room ops |
| ESN-MR-SEC01 | Security System | WindowsServer2019 | Badge/access control |

### Red Team Network

| VM Name | Role | Image | Notes |
|---------|------|-------|-------|
| ESN-RT-ATK01..N | Attack boxes | Kali2025 | Variable count |

### Defense Stack

| VM Name | Role | Image | Notes |
|---------|------|-------|-------|
| ESN-DEF-SIEM01 | Wazuh Server | rockylinux-10-server | SIEM/EDR |
| ESN-DEF-DFIR01 | Velociraptor | rockylinux-10-server | Forensics |
| ESN-DEF-ADM01 | Admin Jump | rockylinux-9-server | Linux admin access |

### Configurable Variables

```hcl
ir_workstation_count = 5    # ESN-HQ-IR01 through IR05
redteam_count = 3           # ESN-RT-ATK01 through ATK03
```

### Version Rationale

- **Server 2016** on OT historians/HMIs - realistic legacy systems in industrial environments
- **Server 2019** on mid-tier systems - common production version
- **Server 2022** on DCs and modern infrastructure - current standard
- **Server 2025** on bastion - bleeding edge, tests newest attack surface

---

## 4. Network Architecture

### OpenStack OVN Networks

| Network Name | CIDR | Purpose |
|--------------|------|---------|
| scram-hq-net | 10.10.10.0/24 | Corporate HQ (Albany) |
| scram-sf-net | 10.10.20.0/24 | Seneca Falls Plant |
| scram-mr-net | 10.10.30.0/24 | Mohawk Ridge Plant |
| scram-rt-net | 10.10.99.0/24 | Red Team |
| scram-def-net | 10.10.50.0/24 | Defense Stack |

### IP Allocation Scheme

```
10.10.X.1       = Gateway (OVN router interface)
10.10.X.11-20   = Domain Controllers
10.10.X.21-50   = Servers (file, mail, historian, etc.)
10.10.X.51-100  = Workstations (fixed)
10.10.X.101-200 = Dynamic pool (IR workstations, student VMs)
```

### OVN Router Topology

```
                    ┌─────────────┐
                    │  MAIN-NAT   │ (External - Floating IPs)
                    └──────┬──────┘
                           │
                    ┌──────┴──────┐
                    │ scram-router│ (OVN logical router)
                    └──────┬──────┘
                           │
        ┌──────────┬───────┼───────┬──────────┐
        │          │       │       │          │
   ┌────┴────┐ ┌───┴───┐ ┌─┴─┐ ┌───┴───┐ ┌────┴────┐
   │ hq-net  │ │sf-net │ │...│ │mr-net │ │ rt-net  │
   │10.10.10 │ │10.10.20│ │   │ │10.10.30│ │10.10.99 │
   └─────────┘ └───────┘ └───┘ └───────┘ └─────────┘
                           │
                      ┌────┴────┐
                      │ def-net │ (monitors all)
                      │10.10.50 │
                      └─────────┘
```

### Security

- Wide open - no security groups applied
- All ports open between all networks
- Full routing between all subnets
- External access via floating IPs on MAIN-NAT
- Realistic "flat" internal network for training

---

## 5. Vulnerabilities & Attack Paths

### Classic AD Attacks (from GOAD)

| Vulnerability | Location | Description |
|---------------|----------|-------------|
| Kerberoasting | Both forests | Service accounts with SPNs and weak passwords |
| AS-REP Roasting | esn.local | Users with "Do not require Kerberos preauthentication" |
| DCSync | esn.local | Overprivileged service account with replication rights |
| Unconstrained Delegation | ESN-HQ-FS01 | File server trusted for delegation |
| Constrained Delegation | ESN-SF-HIST01 | Historian can delegate to DC |
| Resource-Based Constrained Delegation | ESN-MR-EWS01 | Misconfigured msDS-AllowedToActOnBehalfOfOtherIdentity |
| Password in Description | Various | Legacy accounts with passwords in AD description field |
| GPP Passwords | SYSVOL | Leftover Group Policy Preferences with cpassword |

### Cross-Forest Attacks

| Vulnerability | Description |
|---------------|-------------|
| SID History Injection | Trust without SID filtering - escalate across forests |
| Cross-forest Kerberoasting | Service accounts accessible from trusted forest |
| Shared credentials | Same local admin password on systems in both forests |
| Trust account abuse | Weak trust account password |

### Critical Infrastructure Specific

| Vulnerability | Location | Realistic Scenario |
|---------------|----------|-------------------|
| OT/IT shared credentials | Plant sites | "Convenience" accounts that work in both forests |
| Overprivileged vendor account | esn-ot.local | Third-party support with Domain Admin |
| Historian SQL access | ESN-SF-HIST01, ESN-MR-HIST01 | SA account with weak password |
| Shared service account | Plant HMIs | Same svc_scada account across all OT systems |
| Legacy admin | ESN-*-HIST01 | Local admin "administrator/Nuclear123!" |
| Emergency bypass account | Plant DCs | "oem_support" backdoor account |

### ADCS Attacks (ESC1-ESC8)

| Template | Vulnerability | Location |
|----------|---------------|----------|
| ESNWebServer | ESC1 - Client auth + enrollee supplies subject | ESN-HQ-DC01 |
| ESNWorkstation | ESC2 - Any purpose EKU | ESN-HQ-DC01 |
| ESNUser | ESC3 - Certificate agent | ESN-HQ-DC01 |
| Misconfigured ACL | ESC4 - Template ACL allows modification | ESN-HQ-DC01 |
| Misconfigured CA | ESC7 - CA allows officer approval bypass | ESN-HQ-DC01 |

### Attack Path Examples

```
Path 1: External → Domain Admin (esn.local)
  Phish IR user → ESN-HQ-IR01 → Kerberoast svc_backup →
  DCSync ESN-HQ-DC01 → Domain Admin

Path 2: IT → OT Pivot
  DA on esn.local → Shared vendor creds → ESN-SF-DC01 →
  Lateral to ESN-SF-HMI01 → "Plant access"

Path 3: ADCS Escalation
  Low-priv user → ESC1 on ESNWebServer template →
  Request cert as DA → Full forest compromise
```

---

## 6. Detection & Logging Stack

### Core Components

| System | Host | Purpose |
|--------|------|---------|
| Wazuh | ESN-DEF-SIEM01 | SIEM, log aggregation, EDR agents, alerting |
| Velociraptor | ESN-DEF-DFIR01 | Forensic collection, artifact hunting, live response |

### Wazuh Architecture

```
┌─────────────────────────────────────────────────────┐
│                  ESN-DEF-SIEM01                     │
│  ┌─────────────┬──────────────┬─────────────────┐  │
│  │ Wazuh Mgr   │ Wazuh Index  │ Wazuh Dashboard │  │
│  │ (1514/1515) │ (OpenSearch) │ (443)           │  │
│  └─────────────┴──────────────┴─────────────────┘  │
└─────────────────────────────────────────────────────┘
         ▲              ▲              ▲
         │              │              │
    ┌────┴────┐    ┌────┴────┐    ┌────┴────┐
    │ HQ VMs  │    │ SF VMs  │    │ MR VMs  │
    │ (agents)│    │ (agents)│    │ (agents)│
    └─────────┘    └─────────┘    └─────────┘
```

**Wazuh Detection Coverage:**

- Windows Event Logs (Security, System, PowerShell, Sysmon)
- Active Directory events (logons, group changes, replication)
- File integrity monitoring on critical paths
- MITRE ATT&CK rule mapping
- Custom rules for nuclear/ICS-themed alerts

### Velociraptor Architecture

```
┌─────────────────────────────────────────┐
│           ESN-DEF-DFIR01                │
│  ┌─────────────────────────────────┐   │
│  │ Velociraptor Server             │   │
│  │ - GUI (8889)                    │   │
│  │ - Frontend (8000)               │   │
│  └─────────────────────────────────┘   │
└─────────────────────────────────────────┘
         ▲
         │ (gRPC)
    ┌────┴─────────────────────┐
    │  All Windows VMs         │
    │  (Velociraptor clients)  │
    └──────────────────────────┘
```

**Velociraptor Use Cases:**

- Live forensic artifact collection
- Memory acquisition
- Timeline building
- Hunt across all endpoints
- IR playbook execution

### Log Sources (per Windows VM)

| Source | Method | Key Events |
|--------|--------|------------|
| Security.evtx | Wazuh agent | 4624, 4625, 4672, 4768, 4769 |
| PowerShell | Wazuh agent | Script block, module logging |
| Sysmon | Wazuh agent | Process, network, file events |
| AD DS | DC forwarding | Replication, object changes |

### Modular Extensions (Future)

| Extension | Purpose | Status |
|-----------|---------|--------|
| Splunk | Enterprise SIEM alternative | Planned |
| Elastic/ELK | Log analysis, visualization | Available in GOAD |
| TheHive/Cortex | Case management, IR workflow | Optional |
| MISP | Threat intel sharing | Optional |

### Ansible Deployment

- Wazuh agent role for all Windows VMs
- Velociraptor client role for all Windows VMs
- Server roles for ESN-DEF-* hosts
- Sysmon deployment with SwiftOnSecurity config

---

## 7. OpenTofu Implementation

### Provider Configuration

```hcl
terraform {
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 1.52"
    }
  }
}

provider "openstack" {
  # Auth via environment variables (app-cred-openrc.sh)
}
```

### Variable Structure

```hcl
# scram.tfvars
# Counts
ir_workstation_count = 5
redteam_count        = 3

# Images (from OpenStack)
windows_2016_image = "WindowsServer2016"
windows_2019_image = "WindowsServer2019"
windows_2022_image = "WindowsServer2022"
windows_2025_image = "WindowsServer2025"
kali_image         = "Kali2025"
rocky9_image       = "rockylinux-9-server"
rocky10_image      = "rockylinux-10-server"

# Sizing
default_flavor     = "medium"
dc_flavor          = "large"

# Network
external_network   = "MAIN-NAT"

# Auth
keypair            = "homefedora"
windows_admin_pass = "ESNuclear2025!"
```

### Module Structure

```
scram/
├── opentofu/
│   ├── main.tf              # Provider, locals
│   ├── variables.tf         # Input variables
│   ├── outputs.tf           # Ansible inventory data
│   │
│   ├── networks.tf          # All 5 OVN networks + router
│   │
│   ├── instances/
│   │   ├── hq.tf            # Corporate HQ VMs
│   │   ├── seneca-falls.tf  # SF plant VMs
│   │   ├── mohawk-ridge.tf  # MR plant VMs
│   │   ├── redteam.tf       # Kali boxes (count-based)
│   │   └── defense.tf       # Wazuh, Velociraptor, admin
│   │
│   ├── cloud-init/
│   │   ├── windows-base.ps1      # WinRM, admin setup
│   │   ├── windows-dc.ps1        # DC promotion prep
│   │   ├── rocky-wazuh.yaml      # Wazuh server setup
│   │   ├── rocky-velociraptor.yaml
│   │   └── kali-base.yaml        # Attack box prep
│   │
│   └── scram.tfvars         # Default values
```

### Example Instance Resource

```hcl
resource "openstack_compute_instance_v2" "hq_dc01" {
  name            = "ESN-HQ-DC01"
  image_name      = var.windows_2022_image
  flavor_name     = var.dc_flavor
  key_pair        = var.keypair
  user_data       = file("${path.module}/cloud-init/windows-dc.ps1")

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.11"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.win2022.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = 100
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
```

### Dynamic IR/Red Team VMs

```hcl
resource "openstack_compute_instance_v2" "ir_workstations" {
  count       = var.ir_workstation_count
  name        = format("ESN-HQ-IR%02d", count.index + 1)
  image_name  = var.windows_2022_image
  flavor_name = var.default_flavor
  # ...

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = format("10.10.10.%d", 101 + count.index)
  }
}

resource "openstack_compute_instance_v2" "redteam" {
  count       = var.redteam_count
  name        = format("ESN-RT-ATK%02d", count.index + 1)
  image_name  = var.kali_image
  flavor_name = var.default_flavor
  # ...
}
```

---

## 8. Ansible Provisioning

### Inventory Generation

```
opentofu output → Python script → inventory/hosts.yml
```

### Inventory Structure

```yaml
# inventory/hosts.yml
all:
  children:
    esn_local:
      children:
        hq_domain_controllers:
          hosts:
            ESN-HQ-DC01:
              ansible_host: <floating_ip>
              internal_ip: 10.10.10.11
              dc_role: primary
            ESN-HQ-DC02:
              ansible_host: <floating_ip>
              internal_ip: 10.10.10.12
              dc_role: secondary
        hq_servers:
          hosts:
            ESN-HQ-FS01: { ... }
            ESN-HQ-EX01: { ... }
        hq_workstations:
          hosts:
            ESN-HQ-WS01: { ... }
            ESN-HQ-JMP01: { ... }
        ir_workstations:
          hosts:
            ESN-HQ-IR01: { ... }
            # dynamic based on count

    esn_ot_local:
      children:
        sf_hosts:
          hosts:
            ESN-SF-DC01: { ... }
            ESN-SF-HIST01: { ... }
            # ...
        mr_hosts:
          hosts:
            ESN-MR-DC01: { ... }
            # ...

    redteam:
      hosts:
        ESN-RT-ATK01: { ... }

    defense:
      hosts:
        ESN-DEF-SIEM01: { ... }
        ESN-DEF-DFIR01: { ... }
        ESN-DEF-ADM01: { ... }
```

### Playbook Execution Order

```yaml
# site.yml - Master playbook
---
- name: Phase 1 - Base Windows Configuration
  import_playbook: playbooks/01-windows-base.yml

- name: Phase 2 - Domain Controllers (esn.local)
  import_playbook: playbooks/02-esn-local-dc.yml

- name: Phase 3 - Domain Controllers (esn-ot.local)
  import_playbook: playbooks/03-esn-ot-dc.yml

- name: Phase 4 - Forest Trust
  import_playbook: playbooks/04-forest-trust.yml

- name: Phase 5 - Domain Join Members
  import_playbook: playbooks/05-domain-join.yml

- name: Phase 6 - Users and Groups
  import_playbook: playbooks/06-users-groups.yml

- name: Phase 7 - Vulnerabilities
  import_playbook: playbooks/07-vulnerabilities.yml

- name: Phase 8 - ADCS
  import_playbook: playbooks/08-adcs.yml

- name: Phase 9 - Defense Stack
  import_playbook: playbooks/09-defense.yml

- name: Phase 10 - Agents Deployment
  import_playbook: playbooks/10-agents.yml

- name: Phase 11 - Red Team Prep
  import_playbook: playbooks/11-redteam.yml
```

### Role Structure (Adapted from GOAD)

```
ansible/
├── roles/
│   ├── windows_base/          # WinRM, base config
│   ├── domain_controller/     # DC promotion, DNS
│   ├── child_domain/          # (if needed later)
│   ├── forest_trust/          # Two-way trust setup
│   ├── domain_member/         # Join machines to domain
│   ├── users/                 # Create AD users
│   ├── groups/                # Create groups, nesting
│   ├── ous/                   # OU structure
│   ├── gpos/                  # Group policies
│   ├── acl/                   # Vulnerable ACLs
│   ├── adcs/                  # Certificate Services
│   ├── adcs_templates/        # Vulnerable templates
│   ├── kerberos_delegation/   # Delegation misconfigs
│   ├── spn/                   # Service principal names
│   ├── file_server/           # SMB shares
│   ├── historian/             # Simulated OT historian
│   ├── hmi/                   # Simulated HMI workstation
│   ├── wazuh_agent/           # Deploy Wazuh agent
│   ├── velociraptor_agent/    # Deploy VR client
│   ├── sysmon/                # Sysmon deployment
│   ├── wazuh_server/          # Wazuh manager setup
│   ├── velociraptor_server/   # VR server setup
│   └── kali_base/             # Attack box prep
```

### Key Variables (group_vars)

```yaml
# group_vars/all.yml
esn_local_domain: "esn.local"
esn_local_netbios: "ESN"
esn_ot_domain: "esn-ot.local"
esn_ot_netbios: "ESNOT"

domain_admin_user: "Administrator"
domain_admin_pass: "{{ vault_domain_admin_pass }}"

safe_mode_pass: "{{ vault_safe_mode_pass }}"
```

---

## 9. Project Directory Structure

```
/root/SCRAM/
├── README.md
├── scram.py                    # Main CLI (adapted from GOAD)
├── scram.sh                    # Launcher script
├── pyproject.toml              # Poetry project
├── requirements.txt            # Pip fallback
│
├── docs/
│   └── plans/
│       └── 2026-01-14-scram-design.md   # This design doc
│
├── config/
│   ├── scram.yml               # Main lab configuration
│   ├── users.yml               # User definitions
│   ├── groups.yml              # Group definitions
│   └── vulnerabilities.yml     # Vuln toggles
│
├── opentofu/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── networks.tf
│   ├── instances/
│   │   ├── hq.tf
│   │   ├── seneca-falls.tf
│   │   ├── mohawk-ridge.tf
│   │   ├── redteam.tf
│   │   └── defense.tf
│   ├── cloud-init/
│   │   ├── windows-base.ps1
│   │   ├── windows-dc.ps1
│   │   ├── rocky-wazuh.yaml
│   │   ├── rocky-velociraptor.yaml
│   │   └── kali-base.yaml
│   └── scram.tfvars
│
├── ansible/
│   ├── ansible.cfg
│   ├── site.yml
│   ├── inventory/
│   │   ├── hosts.yml           # Generated from opentofu
│   │   └── group_vars/
│   │       ├── all.yml
│   │       ├── esn_local.yml
│   │       ├── esn_ot_local.yml
│   │       └── vault.yml       # Encrypted secrets
│   ├── playbooks/
│   │   ├── 01-windows-base.yml
│   │   ├── 02-esn-local-dc.yml
│   │   ├── 03-esn-ot-dc.yml
│   │   ├── 04-forest-trust.yml
│   │   ├── 05-domain-join.yml
│   │   ├── 06-users-groups.yml
│   │   ├── 07-vulnerabilities.yml
│   │   ├── 08-adcs.yml
│   │   ├── 09-defense.yml
│   │   ├── 10-agents.yml
│   │   └── 11-redteam.yml
│   └── roles/
│       ├── windows_base/
│       ├── domain_controller/
│       ├── forest_trust/
│       ├── domain_member/
│       ├── users/
│       ├── groups/
│       ├── ous/
│       ├── acl/
│       ├── adcs/
│       ├── adcs_templates/
│       ├── kerberos_delegation/
│       ├── spn/
│       ├── file_server/
│       ├── historian/
│       ├── hmi/
│       ├── wazuh_agent/
│       ├── wazuh_server/
│       ├── velociraptor_agent/
│       ├── velociraptor_server/
│       ├── sysmon/
│       └── kali_base/
│
├── scripts/
│   ├── import-tofu-to-ansible.py   # Inventory generator
│   ├── deploy.sh                    # Full deployment
│   ├── destroy.sh                   # Teardown
│   └── reset-lab.sh                 # Rebuild without infra
│
└── ref/
    └── GOAD/                        # Reference implementation
```

### CLI Commands (scram.py)

```
$ ./scram.sh

SCRAM - Security Cyber Range for Active-directory Mastery

Commands:
  provision    Create OpenStack infrastructure
  configure    Run Ansible configuration
  deploy       Full deployment (provision + configure)
  destroy      Tear down all resources
  status       Show lab status
  reset        Rebuild VMs, keep network
  inventory    Regenerate Ansible inventory
```

---

## 10. Next Steps

1. **Set up git worktree** for isolated development
2. **Create implementation plan** with detailed task breakdown
3. **Scaffold project structure** - directories, base files
4. **Port GOAD Ansible roles** - adapt for SCRAM naming/structure
5. **Build OpenTofu modules** - networks, instances
6. **Test deployment** - incremental, validate each phase
7. **Document** - usage guide, attack paths, IR scenarios
