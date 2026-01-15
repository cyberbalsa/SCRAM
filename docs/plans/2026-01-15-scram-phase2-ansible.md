# SCRAM Phase 2: Ansible Roles Implementation

> **Status:** ✅ COMPLETE (2026-01-15)

**Goal:** Implement Ansible roles and playbooks to configure the AD environment with vulnerabilities.

**Architecture:** Adapt GOAD patterns for SCRAM's two-forest setup (esn.local + esn-ot.local).

**Reference:** `/root/SCRAM/ref/GOAD/ansible/roles/`

---

## Implementation Status

| Phase | Status | Roles |
|-------|--------|-------|
| 2.1 Core Roles | ✅ Complete | common, domain_controller, ot_domain_controller, forest_trust, domain_member |
| 2.2 Organizational Structure | ✅ Complete | organizational_units, users, groups |
| 2.3 Vulnerabilities | ✅ Complete | vulns/kerberoast, vulns/asreproast, vulns/delegation, vulns/acl, adcs, adcs_templates |
| 2.4 Defense Stack | ✅ Complete | wazuh_server, wazuh_agent, velociraptor_server, velociraptor_agent, sysmon |
| Config Files | ✅ Complete | users-esn.yml, users-esn-ot.yml, groups-esn.yml, vulns-esn.yml |

**Total: 17 roles + 4 config files implemented**

**Validation:** All 74 files pass ansible-lint with 'production' profile.

---

## Phase 2.1: Core Roles

### Task 2.1.1: Common Role

**Files:**
- Create: `ansible/roles/common/tasks/main.yml`
- Create: `ansible/roles/common/defaults/main.yml`

Base configuration for all Windows hosts:
- Enable RDP
- Configure DNS suffix
- Set timezone
- Disable IE Enhanced Security

```yaml
# ansible/roles/common/tasks/main.yml
---
- name: Enable RDP
  ansible.windows.win_regedit:
    path: HKLM:\System\CurrentControlSet\Control\Terminal Server
    name: fDenyTSConnections
    data: 0
    type: dword

- name: Allow RDP through firewall
  community.windows.win_firewall_rule:
    name: Remote Desktop
    localport: 3389
    action: allow
    direction: in
    protocol: tcp
    state: present
    enabled: true

- name: Set timezone
  community.windows.win_timezone:
    timezone: Eastern Standard Time

- name: Disable IE Enhanced Security for Admins
  ansible.windows.win_regedit:
    path: HKLM:\SOFTWARE\Microsoft\Active Setup\Installed Components\{A509B1A7-37EF-4b3f-8CFC-4F3A74704073}
    name: IsInstalled
    data: 0
    type: dword
```

---

### Task 2.1.2: Domain Controller Role

**Files:**
- Create: `ansible/roles/domain_controller/tasks/main.yml`
- Create: `ansible/roles/domain_controller/defaults/main.yml`
- Create: `ansible/roles/domain_controller/handlers/main.yml`

Promotes server to domain controller (forest root):

```yaml
# ansible/roles/domain_controller/tasks/main.yml
---
- name: Install AD-Domain-Services feature
  ansible.windows.win_feature:
    name: AD-Domain-Services
    include_management_tools: true
    include_sub_features: true
    state: present
  register: ad_feature

- name: Install DNS feature
  ansible.windows.win_feature:
    name: DNS
    include_management_tools: true
    state: present

- name: Create AD Forest
  microsoft.ad.domain:
    dns_domain_name: "{{ domain_name }}"
    domain_netbios_name: "{{ domain_netbios }}"
    safe_mode_password: "{{ vault_safe_mode_pass }}"
    forest_mode: "{{ forest_mode | default('WinThreshold') }}"
    domain_mode: "{{ domain_mode | default('WinThreshold') }}"
    reboot: true
  register: domain_creation

- name: Reboot after domain creation
  ansible.windows.win_reboot:
    reboot_timeout: 600
  when: domain_creation.reboot_required | default(false)

- name: Wait for AD services
  ansible.windows.win_shell: |
    $attempts = 0
    while ($attempts -lt 30) {
      try {
        Get-ADDomain
        exit 0
      } catch {
        Start-Sleep -Seconds 10
        $attempts++
      }
    }
    exit 1
  retries: 3
  delay: 30

- name: Configure DNS forwarders
  ansible.windows.win_shell: |
    Set-DnsServerForwarder -IPAddress @({{ dns_forwarders | map('regex_replace', '^(.*)$', '"\\1"') | join(',') }}) -PassThru
  when: dns_forwarders is defined
```

---

### Task 2.1.3: OT Domain Controller Role

**Files:**
- Create: `ansible/roles/ot_domain_controller/tasks/main.yml`

For esn-ot.local forest (separate forest, not child domain):

```yaml
# ansible/roles/ot_domain_controller/tasks/main.yml
---
- name: Install AD-Domain-Services feature
  ansible.windows.win_feature:
    name: AD-Domain-Services
    include_management_tools: true
    include_sub_features: true
    state: present

- name: Install DNS feature
  ansible.windows.win_feature:
    name: DNS
    include_management_tools: true
    state: present

- name: Create OT Forest
  microsoft.ad.domain:
    dns_domain_name: "{{ domain_name }}"
    domain_netbios_name: "{{ domain_netbios }}"
    safe_mode_password: "{{ vault_safe_mode_pass }}"
    forest_mode: "{{ forest_mode | default('WinThreshold') }}"
    domain_mode: "{{ domain_mode | default('WinThreshold') }}"
    reboot: true
  register: ot_domain_creation

- name: Reboot after OT domain creation
  ansible.windows.win_reboot:
    reboot_timeout: 600
  when: ot_domain_creation.reboot_required | default(false)

- name: Configure DNS to forward to corporate
  ansible.windows.win_shell: |
    Add-DnsServerConditionalForwarderZone -Name "esn.local" -MasterServers 10.10.10.11,10.10.10.12
  ignore_errors: true
```

---

### Task 2.1.4: Forest Trust Role

**Files:**
- Create: `ansible/roles/forest_trust/tasks/main.yml`

Establishes two-way forest trust:

```yaml
# ansible/roles/forest_trust/tasks/main.yml
---
- name: Add conditional forwarder for OT domain on corporate DC
  ansible.windows.win_shell: |
    $zone = Get-DnsServerZone -Name "esn-ot.local" -ErrorAction SilentlyContinue
    if (-not $zone) {
      Add-DnsServerConditionalForwarderZone -Name "esn-ot.local" -MasterServers 10.10.20.11,10.10.30.11
    }
  when: "'esn.local' in domain_name"

- name: Create two-way forest trust
  ansible.windows.win_shell: |
    $trustExists = Get-ADTrust -Filter "Name -eq '{{ trust_target_domain }}'" -ErrorAction SilentlyContinue
    if (-not $trustExists) {
      $securePassword = ConvertTo-SecureString "{{ vault_trust_password }}" -AsPlainText -Force
      New-ADTrust -Name "{{ trust_target_domain }}" `
        -Direction Bidirectional `
        -TrustType Forest `
        -RemoteDomain "{{ trust_target_domain }}" `
        -TrustingDomainSecurePassword $securePassword `
        -TrustedDomainSecurePassword $securePassword
    }
  when: trust_target_domain is defined
  ignore_errors: true
```

---

### Task 2.1.5: Domain Member Role

**Files:**
- Create: `ansible/roles/domain_member/tasks/main.yml`
- Create: `ansible/roles/domain_member/defaults/main.yml`

Joins servers/workstations to domain:

```yaml
# ansible/roles/domain_member/tasks/main.yml
---
- name: Set DNS to domain controller
  ansible.windows.win_dns_client:
    adapter_names: '*'
    dns_servers: "{{ domain_dns_servers }}"

- name: Join domain
  microsoft.ad.membership:
    dns_domain_name: "{{ domain_name }}"
    domain_admin_user: "{{ domain_admin_user }}@{{ domain_name }}"
    domain_admin_password: "{{ vault_domain_admin_pass }}"
    state: domain
    reboot: true
  register: domain_join

- name: Reboot after domain join
  ansible.windows.win_reboot:
    reboot_timeout: 600
  when: domain_join.reboot_required | default(false)
```

---

## Phase 2.2: Organizational Structure

### Task 2.2.1: OU Creation Role

**Files:**
- Create: `ansible/roles/organizational_units/tasks/main.yml`
- Create: `ansible/roles/organizational_units/defaults/main.yml`

```yaml
# ansible/roles/organizational_units/tasks/main.yml
---
- name: Create organizational units
  microsoft.ad.ou:
    name: "{{ item.name }}"
    path: "{{ item.path | default(domain_dn) }}"
    state: present
  loop: "{{ organizational_units }}"
  when: organizational_units is defined
```

---

### Task 2.2.2: Users Role

**Files:**
- Create: `ansible/roles/users/tasks/main.yml`
- Create: `ansible/roles/users/defaults/main.yml`
- Create: `config/users-esn.yml`
- Create: `config/users-esn-ot.yml`

```yaml
# ansible/roles/users/tasks/main.yml
---
- name: Create domain users
  microsoft.ad.user:
    name: "{{ item.key }}"
    firstname: "{{ item.value.firstname | default(omit) }}"
    surname: "{{ item.value.surname | default(omit) }}"
    password: "{{ item.value.password }}"
    password_never_expires: true
    path: "{{ item.value.path | default(omit) }}"
    description: "{{ item.value.description | default(omit) }}"
    state: present
  loop: "{{ ad_users | dict2items }}"
  when: ad_users is defined
  no_log: true
```

Example users config:
```yaml
# config/users-esn.yml
ad_users:
  # IT Department
  j.admin:
    firstname: James
    surname: Admin
    password: "{{ vault_user_password }}"
    path: "OU=IT,OU=Corporate,DC=esn,DC=local"
    groups: [Domain Admins, IT Staff]
    description: "IT Administrator"

  # Finance
  s.accountant:
    firstname: Sarah
    surname: Accountant
    password: "{{ vault_user_password }}"
    path: "OU=Finance,OU=Corporate,DC=esn,DC=local"
    groups: [Finance Users]

  # Executive
  c.executive:
    firstname: Charles
    surname: Executive
    password: "{{ vault_user_password }}"
    path: "OU=Executive,OU=Corporate,DC=esn,DC=local"
    groups: [Domain Admins, Executive Team]

  # Service Accounts (vulnerable)
  svc_backup:
    firstname: Backup
    surname: Service
    password: "Backup2025!"  # Weak, kerberoastable
    path: "OU=ServiceAccounts,DC=esn,DC=local"
    spn: "backup/esn-hq-fs01.esn.local"
```

---

### Task 2.2.3: Groups Role

**Files:**
- Create: `ansible/roles/groups/tasks/main.yml`
- Create: `config/groups-esn.yml`

```yaml
# ansible/roles/groups/tasks/main.yml
---
- name: Create domain groups
  microsoft.ad.group:
    name: "{{ item.name }}"
    scope: "{{ item.scope | default('global') }}"
    path: "{{ item.path | default(omit) }}"
    state: present
  loop: "{{ ad_groups }}"
  when: ad_groups is defined

- name: Add members to groups
  microsoft.ad.group:
    name: "{{ item.name }}"
    members:
      add: "{{ item.members }}"
  loop: "{{ ad_group_members }}"
  when: ad_group_members is defined
```

---

## Phase 2.3: Vulnerabilities

### Task 2.3.1: Kerberoasting Setup

**Files:**
- Create: `ansible/roles/vulns/kerberoast/tasks/main.yml`

```yaml
# ansible/roles/vulns/kerberoast/tasks/main.yml
---
- name: Set SPN on service accounts for Kerberoasting
  ansible.windows.win_shell: |
    Set-ADUser -Identity "{{ item.user }}" -ServicePrincipalNames @{Add="{{ item.spn }}"}
  loop: "{{ kerberoast_accounts }}"
  when: kerberoast_accounts is defined
```

---

### Task 2.3.2: AS-REP Roasting Setup

**Files:**
- Create: `ansible/roles/vulns/asreproast/tasks/main.yml`

```yaml
# ansible/roles/vulns/asreproast/tasks/main.yml
---
- name: Disable Kerberos preauth for AS-REP roasting
  ansible.windows.win_shell: |
    Set-ADAccountControl -Identity "{{ item }}" -DoesNotRequirePreAuth $true
  loop: "{{ asreproast_users }}"
  when: asreproast_users is defined
```

---

### Task 2.3.3: Delegation Vulnerabilities

**Files:**
- Create: `ansible/roles/vulns/delegation/tasks/main.yml`

```yaml
# ansible/roles/vulns/delegation/tasks/main.yml
---
- name: Configure unconstrained delegation
  ansible.windows.win_shell: |
    Set-ADComputer -Identity "{{ item }}" -TrustedForDelegation $true
  loop: "{{ unconstrained_delegation_hosts }}"
  when: unconstrained_delegation_hosts is defined

- name: Configure constrained delegation
  ansible.windows.win_shell: |
    Set-ADComputer -Identity "{{ item.computer }}" `
      -TrustedForDelegation $false `
      -Add @{'msDS-AllowedToDelegateTo'=@("{{ item.spns | join('","') }}")}
  loop: "{{ constrained_delegation }}"
  when: constrained_delegation is defined
```

---

### Task 2.3.4: ACL Misconfigurations

**Files:**
- Create: `ansible/roles/vulns/acl/tasks/main.yml`
- Create: `ansible/roles/vulns/acl/files/Set-ADACLs.ps1`

```yaml
# ansible/roles/vulns/acl/tasks/main.yml
---
- name: Copy ACL script
  ansible.windows.win_copy:
    src: Set-ADACLs.ps1
    dest: C:\Windows\Temp\Set-ADACLs.ps1

- name: Apply vulnerable ACLs
  ansible.windows.win_shell: |
    . C:\Windows\Temp\Set-ADACLs.ps1
    Set-ADACL -Principal "{{ item.principal }}" `
      -Target "{{ item.target }}" `
      -Right "{{ item.right }}"
  loop: "{{ vulnerable_acls }}"
  when: vulnerable_acls is defined
```

---

### Task 2.3.5: ADCS Vulnerable Templates

**Files:**
- Create: `ansible/roles/adcs/tasks/main.yml`
- Create: `ansible/roles/adcs_templates/tasks/main.yml`

```yaml
# ansible/roles/adcs/tasks/main.yml
---
- name: Install ADCS role
  ansible.windows.win_feature:
    name: AD-Certificate
    include_management_tools: true
    include_sub_features: true
    state: present

- name: Configure Enterprise CA
  ansible.windows.win_shell: |
    Install-AdcsCertificationAuthority -CAType EnterpriseRootCa `
      -CACommonName "{{ ca_common_name }}" `
      -KeyLength 2048 `
      -HashAlgorithmName SHA256 `
      -ValidityPeriod Years `
      -ValidityPeriodUnits 10 `
      -Force
  ignore_errors: true
```

```yaml
# ansible/roles/adcs_templates/tasks/main.yml
---
- name: Create vulnerable ESC1 template
  ansible.windows.win_shell: |
    # ESC1 - Enrollee supplies subject + client auth
    $template = Get-ADObject -SearchBase "CN=Certificate Templates,CN=Public Key Services,CN=Services,CN=Configuration,{{ domain_dn }}" `
      -Filter "Name -eq 'ESNWebServer'" -ErrorAction SilentlyContinue
    if (-not $template) {
      # Clone and modify template for ESC1 vulnerability
      # ... template creation logic
    }
  when: install_adcs | default(false)
```

---

## Phase 2.4: Defense Stack

### Task 2.4.1: Wazuh Server Role

**Files:**
- Create: `ansible/roles/wazuh_server/tasks/main.yml`

```yaml
# ansible/roles/wazuh_server/tasks/main.yml
---
- name: Install Wazuh
  ansible.builtin.shell: |
    curl -sO https://packages.wazuh.com/4.7/wazuh-install.sh
    bash wazuh-install.sh -a
  args:
    chdir: /root
    creates: /var/ossec/bin/wazuh-control
```

---

### Task 2.4.2: Velociraptor Server Role

**Files:**
- Create: `ansible/roles/velociraptor_server/tasks/main.yml`

```yaml
# ansible/roles/velociraptor_server/tasks/main.yml
---
- name: Download Velociraptor
  ansible.builtin.get_url:
    url: "https://github.com/Velocidex/velociraptor/releases/download/v0.7.1/velociraptor-v0.7.1-linux-amd64"
    dest: /opt/velociraptor
    mode: '0755'

- name: Generate server config
  ansible.builtin.shell: |
    /opt/velociraptor config generate -i
  args:
    creates: /opt/server.config.yaml
```

---

### Task 2.4.3: Sysmon Deployment

**Files:**
- Create: `ansible/roles/sysmon/tasks/main.yml`
- Create: `ansible/roles/sysmon/files/sysmonconfig.xml`

```yaml
# ansible/roles/sysmon/tasks/main.yml
---
- name: Download Sysmon
  ansible.windows.win_get_url:
    url: https://download.sysinternals.com/files/Sysmon.zip
    dest: C:\Windows\Temp\Sysmon.zip

- name: Extract Sysmon
  community.windows.win_unzip:
    src: C:\Windows\Temp\Sysmon.zip
    dest: C:\Windows\Temp\Sysmon

- name: Copy Sysmon config
  ansible.windows.win_copy:
    src: sysmonconfig.xml
    dest: C:\Windows\Temp\sysmonconfig.xml

- name: Install Sysmon
  ansible.windows.win_shell: |
    C:\Windows\Temp\Sysmon\Sysmon64.exe -accepteula -i C:\Windows\Temp\sysmonconfig.xml
  args:
    creates: C:\Windows\Sysmon64.exe
```

---

## Execution Order

1. **01-windows-base.yml** → common role on all Windows
2. **02-esn-local-dc.yml** → domain_controller on HQ DCs
3. **03-esn-ot-dc.yml** → ot_domain_controller on plant DCs
4. **04-forest-trust.yml** → forest_trust between forests
5. **05-domain-join.yml** → domain_member on all members
6. **06-users-groups.yml** → organizational_units, users, groups
7. **07-vulnerabilities.yml** → all vuln roles
8. **08-adcs.yml** → adcs, adcs_templates
9. **09-defense.yml** → wazuh_server, velociraptor_server
10. **10-agents.yml** → sysmon, wazuh_agent, velociraptor_agent
11. **11-redteam.yml** → kali configuration

---

## Summary

Total roles to implement: ~20
- Core: 5 (common, domain_controller, ot_domain_controller, forest_trust, domain_member)
- Structure: 3 (organizational_units, users, groups)
- Vulnerabilities: 5 (kerberoast, asreproast, delegation, acl, adcs_templates)
- Defense: 4 (wazuh_server, velociraptor_server, sysmon, agents)
- Config files: 4 (users-esn.yml, users-esn-ot.yml, groups-esn.yml, vulns.yml)
