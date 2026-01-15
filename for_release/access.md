# SCRAM Environment Access Guide

## Default Credentials

| Account Type | Username | Password |
|--------------|----------|----------|
| Local Admin (Windows) | cyberrange | Cyberrange123! |
| Local User (Linux) | cyberrange | Cyberrange123! |
| Domain Admin (esn.local) | ESN\j.admin | ITAdmin2025! |
| Domain Admin (esn-ot.local) | ESNOT\ot.admin | OTAdmin2025! |
| Domain Users | Various | User2025! |

## Student IR Workstations (esn.local)

These are your primary workstations for incident response exercises.

| Hostname | External IP | Internal IP | RDP Access |
|----------|-------------|-------------|------------|
| ESN-HQ-IR01 | 100.65.4.226 | 10.10.10.101 | `mstsc /v:100.65.4.226` |
| ESN-HQ-IR02 | 100.65.2.119 | 10.10.10.102 | `mstsc /v:100.65.2.119` |
| ESN-HQ-IR03 | 100.65.5.150 | 10.10.10.103 | `mstsc /v:100.65.5.150` |
| ESN-HQ-IR04 | 100.65.6.94 | 10.10.10.104 | `mstsc /v:100.65.6.94` |
| ESN-HQ-IR05 | 100.65.2.6 | 10.10.10.105 | `mstsc /v:100.65.2.6` |

## Defense Tools

### Wazuh SIEM

| Component | URL/Access |
|-----------|------------|
| Dashboard | https://100.65.2.100 |
| Internal IP | 10.10.50.21 |
| SSH Access | `ssh cyberrange@100.65.2.100` |
| Credentials | Check `/root/wazuh-install-files.tar` on server |

### Velociraptor EDR

| Component | URL/Access |
|-----------|------------|
| GUI | https://100.65.2.233:8889 |
| Internal IP | 10.10.50.22 |
| SSH Access | `ssh cyberrange@100.65.2.233` |
| Admin User | Create with: `velociraptor user add admin --role administrator` |

## Attack Boxes (Red Team)

| Hostname | External IP | SSH Access |
|----------|-------------|------------|
| ESN-RT-ATK01 | 100.65.3.86 | `ssh cyberrange@100.65.3.86` |
| ESN-RT-ATK02 | 100.65.3.30 | `ssh cyberrange@100.65.3.30` |
| ESN-RT-ATK03 | 100.65.5.130 | `ssh cyberrange@100.65.5.130` |

### Attack Framework

```bash
# SSH to any attack box
ssh cyberrange@100.65.3.86

# Launch attack framework
sudo attack-sim
```

## File Shares (Insecure - Training Target)

| Server | Share | UNC Path |
|--------|-------|----------|
| ESN-HQ-FS01 | Corporate | \\\\10.10.10.21\\Corporate |
| ESN-HQ-FS01 | IT | \\\\10.10.10.21\\IT |
| ESN-HQ-FS01 | Public | \\\\10.10.10.21\\Public |
| ESN-SF-HIST01 | PlantDocs | \\\\10.10.20.21\\PlantDocs |
| ESN-SF-HIST01 | Engineering | \\\\10.10.20.21\\Engineering |
| ESN-MR-HIST01 | PlantDocs | \\\\10.10.30.21\\PlantDocs |

**Note:** All shares have "Everyone Full Control" for training purposes.

## Domain Infrastructure

### Corporate Domain (esn.local)

| Role | Hostname | External IP | Internal IP |
|------|----------|-------------|-------------|
| Primary DC | ESN-HQ-DC01 | 100.65.5.63 | 10.10.10.11 |
| Secondary DC | ESN-HQ-DC02 | 100.65.5.40 | 10.10.10.12 |
| File Server | ESN-HQ-FS01 | 100.65.6.194 | 10.10.10.21 |
| Exchange | ESN-HQ-EX01 | 100.65.2.184 | 10.10.10.22 |
| Jump Server | ESN-HQ-JMP01 | 100.65.6.16 | 10.10.10.52 |
| Workstation | ESN-HQ-WS01 | 100.65.2.114 | 10.10.10.51 |

### OT Domain (esn-ot.local)

#### Seneca Falls Generating Station

| Role | Hostname | External IP | Internal IP |
|------|----------|-------------|-------------|
| DC | ESN-SF-DC01 | 100.65.6.143 | 10.10.20.11 |
| Historian | ESN-SF-HIST01 | 100.65.2.113 | 10.10.20.21 |
| Security | ESN-SF-SEC01 | 100.65.3.208 | 10.10.20.22 |
| EWS | ESN-SF-EWS01 | 100.65.4.191 | 10.10.20.51 |
| HMI | ESN-SF-HMI01 | 100.65.2.36 | 10.10.20.52 |
| Ops Console | ESN-SF-OPS01 | 100.65.5.94 | 10.10.20.53 |

#### Mohawk Ridge Nuclear Facility

| Role | Hostname | External IP | Internal IP |
|------|----------|-------------|-------------|
| DC | ESN-MR-DC01 | 100.65.6.44 | 10.10.30.11 |
| Historian | ESN-MR-HIST01 | 100.65.2.179 | 10.10.30.21 |
| Security | ESN-MR-SEC01 | 100.65.3.226 | 10.10.30.22 |
| EWS | ESN-MR-EWS01 | 100.65.3.90 | 10.10.30.51 |
| HMI | ESN-MR-HMI01 | 100.65.3.185 | 10.10.30.52 |
| Ops Console | ESN-MR-OPS01 | 100.65.5.170 | 10.10.30.53 |

## Network Topology

| Network | CIDR | Purpose |
|---------|------|---------|
| scram-hq-net | 10.10.10.0/24 | Corporate HQ (Albany) |
| scram-sf-net | 10.10.20.0/24 | Seneca Falls Plant |
| scram-mr-net | 10.10.30.0/24 | Mohawk Ridge Facility |
| scram-def-net | 10.10.50.0/24 | Defense Stack |
| scram-rt-net | 10.10.99.0/24 | Red Team |

## Known Vulnerabilities (For Testing)

| Vulnerability | Target | Notes |
|---------------|--------|-------|
| Kerberoasting | svc_backup, svc_sql | SPNs set on service accounts |
| AS-REP Roasting | d.contractor | Preauth disabled |
| Unconstrained Delegation | ESN-HQ-FS01 | Can impersonate any user |
| Constrained Delegation | ESN-HQ-WS01 | Delegated to DC01 CIFS |
| ACL: GenericAll | t.helpdesk → Domain Admins | Can add self to DA |
| ACL: ForceChangePassword | s.accountant → c.executive | Can reset CEO password |
| ADCS ESC1 | ESN-CA | Enrollee supplies subject |

## Quick Start Commands

```bash
# RDP to IR workstation
mstsc /v:100.65.4.226

# SSH to attack box
ssh cyberrange@100.65.3.86

# Launch attack framework
sudo attack-sim

# Access Wazuh dashboard
firefox https://100.65.2.100

# Access Velociraptor
firefox https://100.65.2.233:8889

# Map file share from Windows
net use Z: \\10.10.10.21\Corporate /user:ESN\j.admin ITAdmin2025!
```
