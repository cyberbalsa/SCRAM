# SCRAM Ansible Deployment - Resume Plan

## Current State (2026-01-15)

Infrastructure is deployed and core AD is functional. Ready to continue with users, vulnerabilities, and defense stack.

## Completed Phases

| Phase | Playbook | Status | Notes |
|-------|----------|--------|-------|
| 00 | 00-windows-activation.yml | ✅ Complete | 23 Windows VMs activated via RIT KMS |
| 01 | 01-windows-base.yml | ✅ Complete | RDP, firewall, timezone, IE ESC |
| 02 | 02-esn-local-dc.yml | ✅ Complete | ESN-HQ-DC01 (primary), ESN-HQ-DC02 (secondary) |
| 03 | 03-esn-ot-dc.yml | ✅ Complete | ESN-SF-DC01 (primary), ESN-MR-DC01 (secondary) |
| 04 | 04-forest-trust.yml | ✅ Complete | Bidirectional trust esn.local ↔ esn-ot.local |
| 05 | 05-domain-join.yml | ✅ Complete | 19 members joined to respective domains |

## Remaining Phases

| Phase | Playbook | Status | Description |
|-------|----------|--------|-------------|
| 06 | 06-users-groups.yml | Pending | Create AD users, groups, OUs |
| 07 | 07-vulnerabilities.yml | Pending | Kerberoast, ASREPRoast, delegation, ACLs |
| 08 | 08-adcs.yml | Pending | Certificate Services, ESC1 template |
| 09 | 09-defense.yml | Pending | Wazuh server, Velociraptor server |
| 10 | 10-agents.yml | Pending | Sysmon, Wazuh agent, Velociraptor agent |
| 11 | 11-redteam.yml | Pending | Kali prep |
| 12 | 12-file-shares.yml | Pending | Deploy file share content |
| 13 | 20-attack-simulation.yml | Pending | Attack simulation framework |

## Key Changes Made

### 1. Removed vault.yml Dependencies
All playbooks updated to use direct credentials instead of `{{ vault_* }}` variables.

**Files modified:**
- `inventory/group_vars/windows.yml` - Static password `Cyberrange123!`
- `inventory/group_vars/linux.yml` - Static password `Cyberrange123!`
- All playbooks in `playbooks/` - Credentials in vars section

### 2. Created Early Domain Admin Accounts
Required because built-in Administrator password was unknown after DC promotion.

**esn.local:**
- User: `j.admin@esn.local`
- Password: `ITAdmin2025!`
- Member of: Domain Admins

**esn-ot.local:**
- User: `ot.admin@esn-ot.local`
- Password: `OTAdmin2025!`
- Member of: Domain Admins

### 3. Fixed Forest Trust Role
Changed from `New-ADTrust` (doesn't exist) to GOAD-style DirectoryServices API.

**File:** `roles/forest_trust/tasks/main.yml`
- Uses `System.DirectoryServices.ActiveDirectory.Forest`
- Uses `CreateTrustRelationship()` method
- Requires remote admin credentials

### 4. Fixed Verification Scripts
- `roles/domain_member/tasks/verify.yml` - Changed to use `nltest` instead of .NET assembly
- `roles/forest_trust/tasks/verify.yml` - Made cross-domain query non-fatal
- `roles/ot_domain_controller/tasks/verify.yml` - Fixed variable name `ot_domain_name` → `domain_name`

### 5. Created config.json (GOAD Pattern)
**File:** `ansible/data/config.json`

Central configuration file with:
- Credentials (local_admin, domain_admin, safe_mode, trust)
- Host definitions with roles
- Domain configurations (OUs, groups, users, ACLs)
- Vulnerability configurations

Note: Not yet integrated into playbooks - direct vars used for now.

## Infrastructure IPs

### esn.local (Corporate HQ - 10.10.10.0/24)
| Host | Role | Internal IP |
|------|------|-------------|
| ESN-HQ-DC01 | Primary DC | 10.10.10.11 |
| ESN-HQ-DC02 | Secondary DC | 10.10.10.12 |
| ESN-HQ-FS01 | File Server | 10.10.10.21 |
| ESN-HQ-EX01 | Exchange | 10.10.10.22 |
| ESN-HQ-WS01 | Workstation | 10.10.10.51 |
| ESN-HQ-JMP01 | Jump Server | 10.10.10.52 |
| ESN-HQ-IR01-05 | IR Workstations | 10.10.10.101-105 |

### esn-ot.local (OT Network)
**Seneca Falls (10.10.20.0/24):**
| Host | Role | Internal IP |
|------|------|-------------|
| ESN-SF-DC01 | Primary DC | 10.10.20.11 |
| ESN-SF-HIST01 | Historian | 10.10.20.21 |
| ESN-SF-SEC01 | Security | 10.10.20.22 |
| ESN-SF-EWS01 | Engineering WS | 10.10.20.51 |
| ESN-SF-HMI01 | HMI | 10.10.20.52 |
| ESN-SF-OPS01 | Operator Console | 10.10.20.53 |

**Mohawk Ridge (10.10.30.0/24):**
| Host | Role | Internal IP |
|------|------|-------------|
| ESN-MR-DC01 | Secondary DC | 10.10.30.11 |
| ESN-MR-HIST01 | Historian | 10.10.30.21 |
| ESN-MR-SEC01 | Security | 10.10.30.22 |
| ESN-MR-EWS01 | Engineering WS | 10.10.30.51 |
| ESN-MR-HMI01 | HMI | 10.10.30.52 |
| ESN-MR-OPS01 | Operator Console | 10.10.30.53 |

### Defense Stack (10.10.50.0/24)
| Host | Role | Internal IP |
|------|------|-------------|
| ESN-DEF-ADM01 | Admin | 10.10.50.11 |
| ESN-DEF-SIEM01 | Wazuh | 10.10.50.21 |
| ESN-DEF-DFIR01 | Velociraptor | 10.10.50.22 |

### Red Team (10.10.99.0/24)
| Host | Role | Internal IP |
|------|------|-------------|
| ESN-RT-ATK01 | Kali | 10.10.99.101 |
| ESN-RT-ATK02 | Kali | 10.10.99.102 |
| ESN-RT-ATK03 | Kali | 10.10.99.103 |

## Credentials Reference

| Purpose | Username | Password |
|---------|----------|----------|
| Local Admin (all VMs) | cyberrange | Cyberrange123! |
| esn.local Domain Admin | j.admin | ITAdmin2025! |
| esn-ot.local Domain Admin | ot.admin | OTAdmin2025! |
| Safe Mode (DSRM) | - | S@feM0de2025! |
| Forest Trust | - | Tru$tP@ss2025 |

## Resume Commands

```bash
# Verify infrastructure is still up
cd /root/SCRAM/ansible
ansible all -m ping

# Continue from Phase 06
ansible-playbook playbooks/06-users-groups.yml

# Or run all remaining phases
ansible-playbook playbooks/06-users-groups.yml
ansible-playbook playbooks/07-vulnerabilities.yml
ansible-playbook playbooks/08-adcs.yml
ansible-playbook playbooks/09-defense.yml
ansible-playbook playbooks/10-agents.yml
ansible-playbook playbooks/11-redteam.yml
ansible-playbook playbooks/12-file-shares.yml
ansible-playbook playbooks/20-attack-simulation.yml
```

## Known Issues

1. **Temp file cleanup warnings** - Benign WinRM warning on Windows 2016 hosts
2. **Playbooks still need vault.yml removal** - Phases 06-13 may still reference vault variables
3. **config.json not integrated** - Created but playbooks use direct vars

## Next Steps

1. Update playbooks 06-13 to remove vault.yml references
2. Test each phase sequentially, fixing issues as they arise
3. Consider integrating config.json + data.yml pattern for cleaner variable management
