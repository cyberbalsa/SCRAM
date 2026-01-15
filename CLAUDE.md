# SCRAM - Security Cyber Range for Active-directory Mastery

A purple team training environment for IR response, logging, and offensive security at RIT's Cyber Range.

## Project Overview

SCRAM emulates **Empire State Nuclear (ESN)**, a fictional nuclear power company in upstate New York with:
- **Corporate HQ** in Albany (esn.local)
- **Seneca Falls Generating Station** (esn-ot.local)
- **Mohawk Ridge Nuclear Facility** (esn-ot.local)

Two Active Directory forests with bidirectional trust, intentional vulnerabilities, and a defense stack for training.

## Directory Structure

```
opentofu/           # Infrastructure as Code
├── main.tf         # Provider config, image data sources
├── variables.tf    # All input variables
├── networks.tf     # OVN networks and router
├── outputs.tf      # Outputs for Ansible inventory
├── instances/      # VM definitions by site
│   ├── hq.tf
│   ├── seneca-falls.tf
│   ├── mohawk-ridge.tf
│   ├── defense.tf
│   └── redteam.tf
└── cloud-init/     # Minimal init scripts

ansible/            # Configuration Management
├── ansible.cfg
├── site.yml
├── inventory/
│   └── group_vars/
├── playbooks/      # Numbered execution order
├── roles/          # 18 roles implemented
│   ├── common/
│   ├── domain_controller/
│   ├── ot_domain_controller/
│   ├── forest_trust/
│   ├── domain_member/
│   ├── organizational_units/
│   ├── users/
│   ├── groups/
│   ├── vulns/      # kerberoast, asreproast, delegation, acl
│   ├── adcs/
│   ├── adcs_templates/
│   ├── sysmon/
│   ├── wazuh_server/
│   ├── wazuh_agent/
│   ├── velociraptor_server/
│   ├── velociraptor_agent/
│   └── attack_simulation/
└── config/         # Domain user/group/vuln configs

scripts/            # Deployment automation
├── deploy.sh
├── destroy.sh
└── import-tofu-to-ansible.py

fileshare_generator/    # Document generation pipeline
├── GENERATE.md         # Claude Code generation instructions
├── loot_map.yml        # Secret placement configuration
├── personas.yml        # Employee personas
├── folder_structure.yml # Directory hierarchy
├── templates/          # Document templates
├── reference/          # Research materials
└── output/             # Generated documents (deploy from here)

attack-sim/             # Attack simulation framework
├── menu.py             # Textual TUI menu
├── lib/                # Core modules (config, difficulty, executor, logging)
├── atomic-attacks/     # Single-technique attack scripts
└── killchains/         # Full scenario scripts

docs/plans/         # Implementation plans
```

## Credentials

**Default VM Access:**
- Username: `cyberrange`
- Password: `Cyberrange123!`
- SSH enabled on Linux, WinRM enabled on Windows (pre-configured in images)

**OpenStack Authentication:**
```bash
source /root/app-cred-openrc.sh
```

## Networks

| Network | CIDR | Purpose |
|---------|------|---------|
| scram-hq-net | 10.10.10.0/24 | Corporate HQ (Albany) |
| scram-sf-net | 10.10.20.0/24 | Seneca Falls Plant |
| scram-mr-net | 10.10.30.0/24 | Mohawk Ridge Facility |
| scram-def-net | 10.10.50.0/24 | Defense Stack |
| scram-rt-net | 10.10.99.0/24 | Red Team |

**External Network:** MAIN-NAT

## Common Tasks

### Deploy Infrastructure
```bash
cd /root/SCRAM/.worktrees/scram-impl
source /root/app-cred-openrc.sh
./scripts/deploy.sh
```

### Destroy Infrastructure
```bash
./scripts/destroy.sh
```

### Generate Ansible Inventory
```bash
python3 scripts/import-tofu-to-ansible.py
```

### Run Ansible Playbooks
```bash
cd ansible
ansible-playbook playbooks/01-windows-base.yml
```

### Validate Code
```bash
# Ansible
ansible-lint ansible/

# OpenTofu
tflint opentofu/
tofu -chdir=opentofu validate
```

## VM Naming Convention

`ESN-{SITE}-{ROLE}{NUM}`

- **Sites:** HQ, SF (Seneca Falls), MR (Mohawk Ridge)
- **Roles:** DC (Domain Controller), FS (File Server), WS (Workstation), etc.

Examples: `ESN-HQ-DC01`, `ESN-SF-HIST01`, `ESN-MR-HMI01`

## Vulnerabilities Implemented

| Category | Vulnerabilities |
|----------|----------------|
| Kerberos | Kerberoasting, AS-REP Roasting |
| Delegation | Unconstrained, Constrained, RBCD |
| ACLs | GenericAll, WriteDacl, ForceChangePassword |
| ADCS | ESC1 (enrollee supplies subject) |

## Defense Stack

- **Wazuh** - SIEM and log aggregation (ESN-DEF-SIEM01)
- **Velociraptor** - Endpoint detection and response (ESN-DEF-DFIR01)
- **Sysmon** - Windows event logging (all Windows hosts)

## Attack Simulation Framework

The `attack-sim/` directory contains an interactive attack simulation framework deployed to the Kali VM for generating realistic attack logs.

### Deploy Framework

```bash
ansible-playbook playbooks/20-attack-simulation.yml
```

### Run Attacks

```bash
ssh cyberrange@<kali-ip>
sudo attack-sim
```

### Available Attacks

**Atomic Attacks (single techniques):**

| Attack | Technique ID | Tool |
|--------|--------------|------|
| AS-REP Roasting | T1558.004 | GetNPUsers.py |
| Kerberoasting | T1558.003 | GetUserSPNs.py |
| DCSync | T1003.006 | secretsdump.py |
| BloodHound Collection | T1087.002 | bloodhound-python |
| ADCS Enumeration | T1649 | certipy |
| ADCS ESC1 Exploit | T1649 | certipy |

**Kill-Chain Scenarios:**

| Scenario | Description | Duration |
|----------|-------------|----------|
| Corporate Compromise | AS-REP → Kerberoast → ACL abuse → DCSync | 15-45 min |
| Certificate Heist | ADCS enumeration → ESC1 → DA via cert | 10-30 min |
| IT-to-OT Pivot | Trust abuse → Cross-forest → OT compromise | 20-60 min |

### Difficulty Levels

| Level | Timing | Behavior |
|-------|--------|----------|
| Easy | 1-5s delays | Verbose output, no cleanup |
| Medium | 5-30s delays | Default tool settings |
| Hard | 30-120s delays | Quiet flags, aggressive cleanup |

### Logs and Answer Keys

- **Operator logs:** `/opt/attack-sim/logs/`
- **Answer keys:** Generated alongside logs with expected IOCs, log sources, and sample queries

### Key Files

- `attack-sim/menu.py` - Textual TUI menu
- `attack-sim/lib/` - Core framework modules
- `attack-sim/atomic-attacks/` - Individual attack scripts
- `attack-sim/killchains/` - Full scenario scripts
- `docs/plans/2026-01-15-attack-simulation-design.md` - Design document

## File Share Generation

The `fileshare_generator/` directory contains configuration and output for generating realistic corporate file share content.

### Generate Documents

```bash
cd /root/SCRAM/.worktrees/scram-impl
# Open Claude Code and run:
# "Generate file share documents following fileshare_generator/GENERATE.md"
```

### Deploy to Servers

```bash
ansible-playbook playbooks/12-file-shares.yml
```

### Key Files

- `fileshare_generator/GENERATE.md` - Generation instructions for Claude Code
- `fileshare_generator/loot_map.yml` - Where secrets are hidden
- `fileshare_generator/personas.yml` - Employee names and backstories

## Deployment Notes

### Playbook Execution Order

```bash
cd ansible
ansible-playbook playbooks/00-windows-activation.yml
ansible-playbook playbooks/01-windows-base.yml
ansible-playbook playbooks/02-esn-dc.yml
ansible-playbook playbooks/03-esn-ot-dc.yml
ansible-playbook playbooks/04-forest-trust.yml
ansible-playbook playbooks/05-domain-join.yml
ansible-playbook playbooks/06-users-groups.yml
ansible-playbook playbooks/07-vulnerabilities.yml
ansible-playbook playbooks/08-adcs.yml
ansible-playbook playbooks/09-defense.yml
ansible-playbook playbooks/10-agents.yml
ansible-playbook playbooks/11-redteam.yml
# ansible-playbook playbooks/12-file-shares.yml  # Requires fileshare content
```

### Known Issues and Fixes

| Issue | Solution |
|-------|----------|
| `microsoft.ad.user` fails on existing users | Use `identity` instead of `name` parameter |
| `microsoft.ad.group` fails on existing groups | Use `identity` instead of `name` parameter |
| `microsoft.ad.ou` invalid parameter `protected` | Use `protect_from_deletion` instead |
| Sysmon install reports failure but succeeds | Use `win_shell` with `exit 0` to handle stderr |
| Velociraptor path errors on Windows | Quote paths in `win_shell` with `& "path"` syntax |
| Wazuh agent download 403 error | Use local file copy instead of remote URL |
| ADCS CertSvc won't start after install | Reboot the DC; service is set to auto-start |
| Velociraptor admin user creation fails | Create manually: `velociraptor user add admin --role administrator` |
| Wazuh API returns 401 in verify | Expected without auth; accept 401 as valid response |

### Binary Files

Large binaries are excluded from git. Download before deployment:

```bash
# Wazuh agent (copy to roles/wazuh_agent/files/)
curl -L -o ansible/roles/wazuh_agent/files/wazuh-agent-4.7.5-1.msi \
  "https://packages.wazuh.com/4.x/windows/wazuh-agent-4.7.5-1.msi"

# Velociraptor Windows client (copy to roles/velociraptor_agent/files/)
curl -L -o ansible/roles/velociraptor_agent/files/velociraptor-windows-amd64.exe \
  "https://github.com/Velocidex/velociraptor/releases/download/v0.7.1/velociraptor-v0.7.1-windows-amd64.exe"

# Velociraptor client config (fetch from server after Phase 09)
ansible ESN-DEF-DFIR01 -m fetch -a "src=/etc/velociraptor/client.config.yaml dest=ansible/roles/velociraptor_agent/files/ flat=yes"
```

### Post-Deployment Verification

```bash
# Check Sysmon on Windows hosts
ansible windows -m win_shell -a "Get-Service Sysmon64 | Select Status"

# Check Wazuh agents
ansible windows -m win_shell -a "Get-Service WazuhSvc | Select Status"

# Check Velociraptor agents
ansible windows -m win_shell -a "Get-Service Velociraptor | Select Status"

# Verify AD users created
ansible ESN-HQ-DC01 -m win_shell -a "Get-ADUser -Filter * | Select SamAccountName"

# Verify SPNs for Kerberoasting
ansible ESN-HQ-DC01 -m win_shell -a "Get-ADUser -Filter {ServicePrincipalName -like '*'} -Properties ServicePrincipalName | Select SamAccountName,ServicePrincipalName"
```

## Development Notes

- Use GOAD (`/root/SCRAM/ref/GOAD/`) as reference for Ansible patterns
- All Ansible roles pass `ansible-lint` production profile
- Cloud-init is minimal - Ansible handles all configuration
- No security groups/firewalls - wide open network for training
- Windows images have WinRM pre-configured
- When updating existing AD objects, use `identity` parameter instead of `name`
- Verification tasks in roles can cause false failures; disable if blocking deployment

## Git Worktree

This is a git worktree at `/root/SCRAM/.worktrees/scram-impl`
Main repo: `/root/SCRAM`

## Key Files

- `docs/plans/2026-01-14-scram-design.md` - Full design document
- `docs/plans/2026-01-14-scram-implementation.md` - Infrastructure implementation plan
- `docs/plans/2026-01-15-scram-phase2-ansible.md` - Ansible roles implementation plan
- `docs/plans/2026-01-15-attack-simulation-design.md` - Attack simulation design
- `ansible/config/users-esn.yml` - Corporate domain users
- `ansible/config/vulns-esn.yml` - Vulnerability configurations
