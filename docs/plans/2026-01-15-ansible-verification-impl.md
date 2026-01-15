# Ansible Role Verification Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add comprehensive health checks to all 17 Ansible roles that verify deployment success and vulnerability exploitability.

**Architecture:** Each role gets a `tasks/verify.yml` file included at the end of `main.yml`. Verification runs automatically and fails immediately on errors. Vulnerabilities are verified by attempting actual exploit techniques (requesting TGS tickets, checking delegation flags, querying ACLs).

**Tech Stack:** Ansible, PowerShell, Windows AD modules, microsoft.ad collection

---

## Task 1: Domain Controller Verification

**Files:**
- Create: `ansible/roles/domain_controller/tasks/verify.yml`
- Modify: `ansible/roles/domain_controller/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for domain_controller role

- name: Verify AD Domain Services running
  ansible.windows.win_service:
    name: NTDS
    state: started
  check_mode: true
  register: ntds_check
  failed_when: ntds_check.changed

- name: Verify DNS service running
  ansible.windows.win_service:
    name: DNS
    state: started
  check_mode: true
  register: dns_check
  failed_when: dns_check.changed

- name: Verify domain queryable
  ansible.windows.win_powershell:
    script: |
      $domain = Get-ADDomain
      if ($domain.DNSRoot -ne "{{ domain_name }}") {
        throw "Domain mismatch: expected {{ domain_name }}, got $($domain.DNSRoot)"
      }
      Write-Output "Domain verified: $($domain.DNSRoot)"
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/domain_controller/tasks/main.yml`:

```yaml
- name: Verify domain controller deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/domain_controller/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/domain_controller/tasks/
git commit -m "feat(domain_controller): add deployment verification"
```

---

## Task 2: OT Domain Controller Verification

**Files:**
- Create: `ansible/roles/ot_domain_controller/tasks/verify.yml`
- Modify: `ansible/roles/ot_domain_controller/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for ot_domain_controller role

- name: Verify AD Domain Services running
  ansible.windows.win_service:
    name: NTDS
    state: started
  check_mode: true
  register: ntds_check
  failed_when: ntds_check.changed

- name: Verify DNS service running
  ansible.windows.win_service:
    name: DNS
    state: started
  check_mode: true
  register: dns_check
  failed_when: dns_check.changed

- name: Verify OT domain queryable
  ansible.windows.win_powershell:
    script: |
      $domain = Get-ADDomain
      if ($domain.DNSRoot -ne "{{ ot_domain_name }}") {
        throw "Domain mismatch: expected {{ ot_domain_name }}, got $($domain.DNSRoot)"
      }
      Write-Output "OT Domain verified: $($domain.DNSRoot)"
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/ot_domain_controller/tasks/main.yml`:

```yaml
- name: Verify OT domain controller deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/ot_domain_controller/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/ot_domain_controller/tasks/
git commit -m "feat(ot_domain_controller): add deployment verification"
```

---

## Task 3: Forest Trust Verification

**Files:**
- Create: `ansible/roles/forest_trust/tasks/verify.yml`
- Modify: `ansible/roles/forest_trust/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for forest_trust role

- name: Verify forest trust exists
  ansible.windows.win_powershell:
    script: |
      $trust = Get-ADTrust -Filter "Target -eq '{{ trust_target_domain }}'"
      if (-not $trust) {
        throw "Trust to {{ trust_target_domain }} not found"
      }
      Write-Output "Trust found: $($trust.Name)"

- name: Verify trust is bidirectional
  ansible.windows.win_powershell:
    script: |
      $trust = Get-ADTrust -Filter "Target -eq '{{ trust_target_domain }}'"
      if ($trust.Direction -ne 'BiDirectional') {
        throw "Trust is not bidirectional: $($trust.Direction)"
      }
      Write-Output "Trust direction: BiDirectional"

- name: Verify cross-domain query works
  ansible.windows.win_powershell:
    script: |
      try {
        $remoteUser = Get-ADUser -Identity "Administrator" -Server "{{ trust_target_domain }}"
        Write-Output "Cross-domain query successful: $($remoteUser.SamAccountName)"
      } catch {
        throw "Cannot query remote domain {{ trust_target_domain }}: $_"
      }
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/forest_trust/tasks/main.yml`:

```yaml
- name: Verify forest trust deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/forest_trust/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/forest_trust/tasks/
git commit -m "feat(forest_trust): add deployment verification"
```

---

## Task 4: Domain Member Verification

**Files:**
- Create: `ansible/roles/domain_member/tasks/verify.yml`
- Modify: `ansible/roles/domain_member/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for domain_member role

- name: Verify machine joined to domain
  ansible.windows.win_powershell:
    script: |
      $cs = Get-WmiObject Win32_ComputerSystem
      if (-not $cs.PartOfDomain) {
        throw "Machine is not joined to a domain"
      }
      Write-Output "Joined to domain: $($cs.Domain)"

- name: Verify correct domain membership
  ansible.windows.win_powershell:
    script: |
      $cs = Get-WmiObject Win32_ComputerSystem
      $expected = "{{ domain_name }}"
      if ($cs.Domain.ToLower() -ne $expected.ToLower()) {
        throw "Wrong domain: expected $expected, got $($cs.Domain)"
      }
      Write-Output "Domain membership verified: $($cs.Domain)"

- name: Verify domain authentication works
  ansible.windows.win_powershell:
    script: |
      try {
        $ctx = New-Object DirectoryServices.AccountManagement.PrincipalContext(
          [DirectoryServices.AccountManagement.ContextType]::Domain
        )
        if (-not $ctx.ConnectedServer) {
          throw "Cannot connect to domain"
        }
        Write-Output "Domain authentication verified: $($ctx.ConnectedServer)"
      } catch {
        throw "Domain authentication failed: $_"
      }
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/domain_member/tasks/main.yml`:

```yaml
- name: Verify domain member deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/domain_member/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/domain_member/tasks/
git commit -m "feat(domain_member): add deployment verification"
```

---

## Task 5: Organizational Units Verification

**Files:**
- Create: `ansible/roles/organizational_units/tasks/verify.yml`
- Modify: `ansible/roles/organizational_units/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for organizational_units role

- name: Verify OUs exist
  ansible.windows.win_powershell:
    script: |
      $ouPath = "{{ item.path }}"
      $ouName = "{{ item.name }}"
      $fullDN = "OU=$ouName,$ouPath"
      try {
        $ou = Get-ADOrganizationalUnit -Identity $fullDN
        Write-Output "OU verified: $($ou.DistinguishedName)"
      } catch {
        throw "OU not found: $fullDN - $_"
      }
    arguments:
      - "{{ item.name }}"
      - "{{ item.path }}"
  loop: "{{ organizational_units }}"
  when: organizational_units is defined
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/organizational_units/tasks/main.yml`:

```yaml
- name: Verify organizational units deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/organizational_units/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/organizational_units/tasks/
git commit -m "feat(organizational_units): add deployment verification"
```

---

## Task 6: Users Verification

**Files:**
- Create: `ansible/roles/users/tasks/verify.yml`
- Modify: `ansible/roles/users/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for users role

- name: Verify users exist
  ansible.windows.win_powershell:
    script: |
      $username = $args[0]
      try {
        $user = Get-ADUser -Identity $username
        Write-Output "User verified: $($user.SamAccountName)"
      } catch {
        throw "User not found: $username - $_"
      }
    arguments:
      - "{{ item.key }}"
  loop: "{{ ad_users | dict2items }}"
  when: ad_users is defined
  no_log: true

- name: Verify SPNs set correctly
  ansible.windows.win_powershell:
    script: |
      $username = $args[0]
      $expectedSpn = $args[1]
      $user = Get-ADUser -Identity $username -Properties ServicePrincipalNames
      if ($user.ServicePrincipalNames -notcontains $expectedSpn) {
        throw "SPN '$expectedSpn' not found on user '$username'. Current SPNs: $($user.ServicePrincipalNames -join ', ')"
      }
      Write-Output "SPN verified: $username has $expectedSpn"
    arguments:
      - "{{ item.key }}"
      - "{{ item.value.spn }}"
  loop: "{{ ad_users | dict2items }}"
  when:
    - ad_users is defined
    - item.value.spn is defined
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/users/tasks/main.yml`:

```yaml
- name: Verify users deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/users/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/users/tasks/
git commit -m "feat(users): add deployment verification"
```

---

## Task 7: Groups Verification

**Files:**
- Create: `ansible/roles/groups/tasks/verify.yml`
- Modify: `ansible/roles/groups/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for groups role

- name: Verify groups exist
  ansible.windows.win_powershell:
    script: |
      $groupName = $args[0]
      try {
        $group = Get-ADGroup -Identity $groupName
        Write-Output "Group verified: $($group.SamAccountName)"
      } catch {
        throw "Group not found: $groupName - $_"
      }
    arguments:
      - "{{ item.key }}"
  loop: "{{ ad_groups | dict2items }}"
  when: ad_groups is defined

- name: Verify group membership
  ansible.windows.win_powershell:
    script: |
      $groupName = $args[0]
      $expectedMembers = $args[1] -split ','
      $members = Get-ADGroupMember -Identity $groupName | Select-Object -ExpandProperty SamAccountName
      foreach ($expected in $expectedMembers) {
        if ($expected -and $members -notcontains $expected) {
          throw "Member '$expected' not in group '$groupName'. Current members: $($members -join ', ')"
        }
      }
      Write-Output "Group membership verified: $groupName"
    arguments:
      - "{{ item.key }}"
      - "{{ item.value.members | default([]) | join(',') }}"
  loop: "{{ ad_groups | dict2items }}"
  when:
    - ad_groups is defined
    - item.value.members is defined
    - item.value.members | length > 0
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/groups/tasks/main.yml`:

```yaml
- name: Verify groups deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/groups/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/groups/tasks/
git commit -m "feat(groups): add deployment verification"
```

---

## Task 8: Kerberoast Vulnerability Verification

**Files:**
- Create: `ansible/roles/vulns/kerberoast/tasks/verify.yml`
- Modify: `ansible/roles/vulns/kerberoast/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for kerberoast vulnerability
# Actually requests TGS tickets to verify accounts are kerberoastable

- name: Verify kerberoastable accounts - request TGS ticket
  ansible.windows.win_powershell:
    script: |
      Add-Type -AssemblyName System.IdentityModel
      $spn = $args[0]
      $user = $args[1]
      try {
        $token = New-Object System.IdentityModel.Tokens.KerberosRequestorSecurityToken -ArgumentList $spn
        if ($token) {
          Write-Output "KERBEROASTABLE VERIFIED: $user ($spn) - TGS ticket obtained"
        }
      } catch {
        throw "KERBEROAST FAILED for $user ($spn): Cannot request TGS ticket - $_"
      }
    arguments:
      - "{{ item.spn }}"
      - "{{ item.user }}"
  loop: "{{ kerberoast_accounts }}"
  when: kerberoast_accounts is defined
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/vulns/kerberoast/tasks/main.yml`:

```yaml
- name: Verify kerberoast vulnerability
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/vulns/kerberoast/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/vulns/kerberoast/tasks/
git commit -m "feat(vulns/kerberoast): add exploit verification"
```

---

## Task 9: AS-REP Roast Vulnerability Verification

**Files:**
- Create: `ansible/roles/vulns/asreproast/tasks/verify.yml`
- Modify: `ansible/roles/vulns/asreproast/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for asreproast vulnerability
# Confirms preauth is disabled making accounts AS-REP roastable

- name: Verify asreproastable accounts - check preauth disabled
  ansible.windows.win_powershell:
    script: |
      $username = $args[0]
      $user = Get-ADUser -Identity $username -Properties DoesNotRequirePreAuth
      if ($user.DoesNotRequirePreAuth -ne $true) {
        throw "ASREPROAST FAILED for $username: Preauth is ENABLED (DoesNotRequirePreAuth = $($user.DoesNotRequirePreAuth))"
      }
      Write-Output "ASREPROASTABLE VERIFIED: $username - Preauth disabled"
    arguments:
      - "{{ item.user }}"
  loop: "{{ asreproast_accounts }}"
  when: asreproast_accounts is defined
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/vulns/asreproast/tasks/main.yml`:

```yaml
- name: Verify asreproast vulnerability
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/vulns/asreproast/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/vulns/asreproast/tasks/
git commit -m "feat(vulns/asreproast): add exploit verification"
```

---

## Task 10: Delegation Vulnerability Verification

**Files:**
- Create: `ansible/roles/vulns/delegation/tasks/verify.yml`
- Modify: `ansible/roles/vulns/delegation/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for delegation vulnerabilities
# Verifies unconstrained, constrained, and RBCD are configured

- name: Verify unconstrained delegation
  ansible.windows.win_powershell:
    script: |
      $computer = $args[0]
      $comp = Get-ADComputer -Identity $computer -Properties TrustedForDelegation
      if (-not $comp.TrustedForDelegation) {
        throw "UNCONSTRAINED DELEGATION FAILED for $computer: TrustedForDelegation = $($comp.TrustedForDelegation)"
      }
      Write-Output "UNCONSTRAINED DELEGATION VERIFIED: $computer"
    arguments:
      - "{{ item.computer }}"
  loop: "{{ unconstrained_delegation | default([]) }}"
  when: unconstrained_delegation is defined and unconstrained_delegation | length > 0

- name: Verify constrained delegation
  ansible.windows.win_powershell:
    script: |
      $account = $args[0]
      $obj = Get-ADObject -Filter "SamAccountName -eq '$account'" -Properties msDS-AllowedToDelegateTo
      if (-not $obj.'msDS-AllowedToDelegateTo' -or $obj.'msDS-AllowedToDelegateTo'.Count -eq 0) {
        throw "CONSTRAINED DELEGATION FAILED for $account: No delegation targets configured"
      }
      $targets = $obj.'msDS-AllowedToDelegateTo' -join ', '
      Write-Output "CONSTRAINED DELEGATION VERIFIED: $account -> $targets"
    arguments:
      - "{{ item.account }}"
  loop: "{{ constrained_delegation | default([]) }}"
  when: constrained_delegation is defined and constrained_delegation | length > 0

- name: Verify RBCD (Resource-Based Constrained Delegation)
  ansible.windows.win_powershell:
    script: |
      $target = $args[0]
      $comp = Get-ADComputer -Identity $target -Properties msDS-AllowedToActOnBehalfOfOtherIdentity
      if (-not $comp.'msDS-AllowedToActOnBehalfOfOtherIdentity') {
        throw "RBCD FAILED for $target: msDS-AllowedToActOnBehalfOfOtherIdentity not configured"
      }
      Write-Output "RBCD VERIFIED: $target has delegation configured"
    arguments:
      - "{{ item.target }}"
  loop: "{{ rbcd_delegation | default([]) }}"
  when: rbcd_delegation is defined and rbcd_delegation | length > 0
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/vulns/delegation/tasks/main.yml`:

```yaml
- name: Verify delegation vulnerabilities
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/vulns/delegation/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/vulns/delegation/tasks/
git commit -m "feat(vulns/delegation): add exploit verification"
```

---

## Task 11: ACL Vulnerability Verification

**Files:**
- Create: `ansible/roles/vulns/acl/tasks/verify.yml`
- Modify: `ansible/roles/vulns/acl/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for ACL vulnerabilities
# Queries ACLs to confirm vulnerable ACEs exist

- name: Verify vulnerable ACLs exist
  ansible.windows.win_powershell:
    script: |
      Import-Module ActiveDirectory
      Set-Location AD:

      $principal = $args[0]
      $targetName = $args[1]
      $expectedRight = $args[2]

      # Find target object
      $target = Get-ADObject -Filter "SamAccountName -eq '$targetName'" -ErrorAction SilentlyContinue
      if (-not $target) {
        $target = Get-ADObject -Filter "Name -eq '$targetName'" -ErrorAction SilentlyContinue
      }
      if (-not $target) {
        throw "ACL TARGET NOT FOUND: $targetName"
      }

      # Get ACL
      $acl = Get-Acl -Path $target.DistinguishedName

      # Find matching ACE
      $found = $acl.Access | Where-Object {
        $_.IdentityReference -match $principal -and
        $_.ActiveDirectoryRights -match $expectedRight -and
        $_.AccessControlType -eq 'Allow'
      }

      if (-not $found) {
        $allAces = $acl.Access | Where-Object { $_.IdentityReference -match $principal } |
          ForEach-Object { "$($_.ActiveDirectoryRights)" } | Select-Object -Unique
        throw "ACL VERIFICATION FAILED: $principal does not have $expectedRight on $targetName. Found rights: $($allAces -join ', ')"
      }

      Write-Output "ACL VERIFIED: $principal has $expectedRight on $targetName"
    arguments:
      - "{{ item.for }}"
      - "{{ item.to }}"
      - "{{ item.right }}"
  loop: "{{ vulnerable_acls }}"
  when: vulnerable_acls is defined
  vars:
    ansible_become: true
    ansible_become_method: runas
    ansible_become_user: "{{ domain_username }}"
    ansible_become_password: "{{ domain_password }}"
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/vulns/acl/tasks/main.yml`:

```yaml
- name: Verify ACL vulnerabilities
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/vulns/acl/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/vulns/acl/tasks/
git commit -m "feat(vulns/acl): add exploit verification"
```

---

## Task 12: ADCS Verification

**Files:**
- Create: `ansible/roles/adcs/tasks/verify.yml`
- Modify: `ansible/roles/adcs/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for adcs role

- name: Verify Certificate Services running
  ansible.windows.win_service:
    name: CertSvc
    state: started
  check_mode: true
  register: certsvc_check
  failed_when: certsvc_check.changed

- name: Verify CA responding to ping
  ansible.windows.win_powershell:
    script: |
      $result = certutil -ping 2>&1
      if ($LASTEXITCODE -ne 0) {
        throw "CA not responding: $result"
      }
      Write-Output "CA responding: $result"

- name: Verify CA configuration
  ansible.windows.win_powershell:
    script: |
      $ca = certutil -CAInfo 2>&1
      if ($LASTEXITCODE -ne 0) {
        throw "Cannot get CA info: $ca"
      }
      Write-Output "CA info retrieved successfully"
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/adcs/tasks/main.yml`:

```yaml
- name: Verify ADCS deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/adcs/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/adcs/tasks/
git commit -m "feat(adcs): add deployment verification"
```

---

## Task 13: ADCS Templates (ESC1) Verification

**Files:**
- Create: `ansible/roles/adcs_templates/tasks/verify.yml`
- Modify: `ansible/roles/adcs_templates/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for adcs_templates role
# Verifies ESC1 vulnerability conditions are met

- name: Verify vulnerable certificate templates (ESC1)
  ansible.windows.win_powershell:
    script: |
      $templateName = $args[0]
      $configNC = (Get-ADRootDSE).configurationNamingContext
      $searchBase = "CN=Certificate Templates,CN=Public Key Services,CN=Services,$configNC"

      $template = Get-ADObject -SearchBase $searchBase `
        -Filter "Name -eq '$templateName' -or DisplayName -eq '$templateName'" `
        -Properties msPKI-Certificate-Name-Flag, msPKI-RA-Signature, pKIExtendedKeyUsage, DisplayName

      if (-not $template) {
        throw "ESC1 TEMPLATE NOT FOUND: $templateName"
      }

      $errors = @()

      # Check: Enrollee supplies subject (ENROLLEE_SUPPLIES_SUBJECT = 1)
      $nameFlag = $template.'msPKI-Certificate-Name-Flag'
      if (($nameFlag -band 1) -ne 1) {
        $errors += "Does not allow enrollee to supply subject (flag: $nameFlag)"
      }

      # Check: No manager approval (signature = 0)
      $sigRequired = $template.'msPKI-RA-Signature'
      if ($sigRequired -ne 0) {
        $errors += "Requires manager approval (signatures required: $sigRequired)"
      }

      # Check: Client Authentication EKU (1.3.6.1.5.5.7.3.2)
      $ekus = $template.pKIExtendedKeyUsage
      if ($ekus -notcontains '1.3.6.1.5.5.7.3.2') {
        $errors += "Missing Client Authentication EKU (has: $($ekus -join ', '))"
      }

      if ($errors.Count -gt 0) {
        throw "ESC1 VERIFICATION FAILED for $templateName`: $($errors -join '; ')"
      }

      Write-Output "ESC1 VULNERABLE VERIFIED: $templateName - enrollee supplies subject, no approval, has client auth EKU"
    arguments:
      - "{{ item }}"
  loop: "{{ adcs_vulnerable_templates }}"
  when: adcs_vulnerable_templates is defined
  vars:
    ansible_become: true
    ansible_become_method: runas
    ansible_become_user: "{{ domain_username }}"
    ansible_become_password: "{{ vault_domain_admin_pass }}"
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/adcs_templates/tasks/main.yml`:

```yaml
- name: Verify ADCS templates deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/adcs_templates/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/adcs_templates/tasks/
git commit -m "feat(adcs_templates): add ESC1 vulnerability verification"
```

---

## Task 14: Sysmon Verification

**Files:**
- Create: `ansible/roles/sysmon/tasks/verify.yml`
- Modify: `ansible/roles/sysmon/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for sysmon role

- name: Verify Sysmon service running
  ansible.windows.win_service:
    name: Sysmon64
    state: started
  check_mode: true
  register: sysmon_check
  failed_when: sysmon_check.changed

- name: Verify Sysmon generating events
  ansible.windows.win_powershell:
    script: |
      try {
        $events = Get-WinEvent -LogName "Microsoft-Windows-Sysmon/Operational" -MaxEvents 10 -ErrorAction Stop
        if ($events.Count -eq 0) {
          throw "No Sysmon events found in log"
        }
        Write-Output "Sysmon generating events: $($events.Count) recent events found"
      } catch [System.Exception] {
        if ($_.Exception.Message -match "No events were found") {
          throw "Sysmon log exists but contains no events"
        }
        throw "Cannot read Sysmon log: $_"
      }
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/sysmon/tasks/main.yml`:

```yaml
- name: Verify Sysmon deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/sysmon/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/sysmon/tasks/
git commit -m "feat(sysmon): add deployment verification"
```

---

## Task 15: Wazuh Server Verification

**Files:**
- Create: `ansible/roles/wazuh_server/tasks/verify.yml`
- Modify: `ansible/roles/wazuh_server/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for wazuh_server role

- name: Verify Wazuh manager service running
  ansible.builtin.service:
    name: wazuh-manager
    state: started
  check_mode: true
  register: wazuh_mgr_check
  failed_when: wazuh_mgr_check.changed

- name: Verify Wazuh API responding
  ansible.builtin.uri:
    url: "https://localhost:55000/"
    validate_certs: false
    status_code: 200
    timeout: 30
  register: wazuh_api_check

- name: Verify Wazuh indexer service running
  ansible.builtin.service:
    name: wazuh-indexer
    state: started
  check_mode: true
  register: indexer_check
  failed_when: indexer_check.changed

- name: Verify Wazuh dashboard service running
  ansible.builtin.service:
    name: wazuh-dashboard
    state: started
  check_mode: true
  register: dashboard_check
  failed_when: dashboard_check.changed
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/wazuh_server/tasks/main.yml`:

```yaml
- name: Verify Wazuh server deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/wazuh_server/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/wazuh_server/tasks/
git commit -m "feat(wazuh_server): add deployment verification"
```

---

## Task 16: Wazuh Agent Verification

**Files:**
- Create: `ansible/roles/wazuh_agent/tasks/verify.yml`
- Modify: `ansible/roles/wazuh_agent/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for wazuh_agent role

- name: Verify Wazuh agent service running (Windows)
  ansible.windows.win_service:
    name: WazuhSvc
    state: started
  check_mode: true
  register: agent_win_check
  failed_when: agent_win_check.changed
  when: ansible_os_family == 'Windows'

- name: Verify Wazuh agent service running (Linux)
  ansible.builtin.service:
    name: wazuh-agent
    state: started
  check_mode: true
  register: agent_linux_check
  failed_when: agent_linux_check.changed
  when: ansible_os_family != 'Windows'

- name: Verify agent status (Windows)
  ansible.windows.win_powershell:
    script: |
      $agentControl = "C:\Program Files (x86)\ossec-agent\agent-control.exe"
      if (-not (Test-Path $agentControl)) {
        $agentControl = "C:\Program Files\ossec-agent\agent-control.exe"
      }
      if (-not (Test-Path $agentControl)) {
        throw "Wazuh agent-control not found"
      }
      $status = & $agentControl -s 2>&1
      Write-Output "Agent status: $status"
  when: ansible_os_family == 'Windows'

- name: Verify agent status (Linux)
  ansible.builtin.command:
    cmd: /var/ossec/bin/agent_control -s
  register: agent_status_linux
  changed_when: false
  when: ansible_os_family != 'Windows'
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/wazuh_agent/tasks/main.yml`:

```yaml
- name: Verify Wazuh agent deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/wazuh_agent/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/wazuh_agent/tasks/
git commit -m "feat(wazuh_agent): add deployment verification"
```

---

## Task 17: Velociraptor Server Verification

**Files:**
- Create: `ansible/roles/velociraptor_server/tasks/verify.yml`
- Modify: `ansible/roles/velociraptor_server/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for velociraptor_server role

- name: Verify Velociraptor service running
  ansible.builtin.service:
    name: velociraptor
    state: started
  check_mode: true
  register: velo_check
  failed_when: velo_check.changed

- name: Verify Velociraptor frontend responding
  ansible.builtin.uri:
    url: "https://localhost:8889/app/index.html"
    validate_certs: false
    status_code: [200, 302, 303]
    timeout: 30
  register: velo_frontend
  retries: 3
  delay: 10
  until: velo_frontend is not failed

- name: Verify Velociraptor API port listening
  ansible.builtin.wait_for:
    port: 8001
    host: localhost
    timeout: 10
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/velociraptor_server/tasks/main.yml`:

```yaml
- name: Verify Velociraptor server deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/velociraptor_server/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/velociraptor_server/tasks/
git commit -m "feat(velociraptor_server): add deployment verification"
```

---

## Task 18: Velociraptor Agent Verification

**Files:**
- Create: `ansible/roles/velociraptor_agent/tasks/verify.yml`
- Modify: `ansible/roles/velociraptor_agent/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for velociraptor_agent role

- name: Verify Velociraptor client service running (Windows)
  ansible.windows.win_service:
    name: Velociraptor
    state: started
  check_mode: true
  register: velo_client_check
  failed_when: velo_client_check.changed
  when: ansible_os_family == 'Windows'

- name: Verify Velociraptor client service running (Linux)
  ansible.builtin.service:
    name: velociraptor_client
    state: started
  check_mode: true
  register: velo_client_linux_check
  failed_when: velo_client_linux_check.changed
  when: ansible_os_family != 'Windows'

- name: Verify client config exists (Windows)
  ansible.windows.win_stat:
    path: "C:\\Program Files\\Velociraptor\\client.config.yaml"
  register: velo_config_win
  failed_when: not velo_config_win.stat.exists
  when: ansible_os_family == 'Windows'

- name: Verify client config exists (Linux)
  ansible.builtin.stat:
    path: /etc/velociraptor/client.config.yaml
  register: velo_config_linux
  failed_when: not velo_config_linux.stat.exists
  when: ansible_os_family != 'Windows'
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/velociraptor_agent/tasks/main.yml`:

```yaml
- name: Verify Velociraptor agent deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/velociraptor_agent/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/velociraptor_agent/tasks/
git commit -m "feat(velociraptor_agent): add deployment verification"
```

---

## Task 19: File Server Verification

**Files:**
- Create: `ansible/roles/file_server/tasks/verify.yml`
- Modify: `ansible/roles/file_server/tasks/main.yml`

**Step 1: Create verify.yml**

```yaml
---
# Verification tasks for file_server role

- name: Verify SMB shares exist
  ansible.windows.win_powershell:
    script: |
      $shareName = $args[0]
      $share = Get-SmbShare -Name $shareName -ErrorAction SilentlyContinue
      if (-not $share) {
        throw "SMB share not found: $shareName"
      }
      Write-Output "Share verified: $shareName at $($share.Path)"
    arguments:
      - "{{ item.name }}"
  loop: "{{ smb_shares }}"

- name: Verify share directories have content
  ansible.windows.win_find:
    paths: "{{ share_base_path }}\\{{ item.name }}"
    recurse: true
    file_type: file
  register: share_files
  failed_when: share_files.matched == 0
  loop: "{{ smb_shares }}"
  when: item.content_source is defined

- name: Verify share permissions configured
  ansible.windows.win_powershell:
    script: |
      $shareName = $args[0]
      $acl = Get-SmbShareAccess -Name $shareName
      if (-not $acl) {
        throw "Cannot get share permissions for: $shareName"
      }
      $perms = $acl | ForEach-Object { "$($_.AccountName): $($_.AccessRight)" }
      Write-Output "Share permissions for $shareName`: $($perms -join ', ')"
    arguments:
      - "{{ item.name }}"
  loop: "{{ smb_shares }}"
```

**Step 2: Add include to main.yml**

Add at end of `ansible/roles/file_server/tasks/main.yml`:

```yaml
- name: Verify file server deployment
  ansible.builtin.include_tasks: verify.yml
```

**Step 3: Lint check**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint roles/file_server/`
Expected: PASS

**Step 4: Commit**

```bash
git add ansible/roles/file_server/tasks/
git commit -m "feat(file_server): add deployment verification"
```

---

## Task 20: Final Lint and Integration Test

**Step 1: Run full lint**

Run: `cd /root/SCRAM/.worktrees/ansible-verify/ansible && ansible-lint --profile production`
Expected: PASS (0 failures, 0 warnings)

**Step 2: Verify all verify.yml files created**

Run: `find /root/SCRAM/.worktrees/ansible-verify/ansible/roles -name "verify.yml" | wc -l`
Expected: 19 (17 main roles + 4 vulns subroles - common which has no verify)

**Step 3: Final commit**

```bash
git add -A
git commit -m "feat(ansible): complete deployment verification for all roles

- Added verify.yml to 19 roles
- Vulnerability verification uses actual exploit techniques
- All checks fail immediately on error
- Verification runs automatically at end of each role"
```

---

## Summary

| Task | Role | Verification Type |
|------|------|------------------|
| 1 | domain_controller | Service + AD query |
| 2 | ot_domain_controller | Service + AD query |
| 3 | forest_trust | Trust + cross-domain query |
| 4 | domain_member | Domain join + auth |
| 5 | organizational_units | OU existence |
| 6 | users | User + SPN verification |
| 7 | groups | Group + membership |
| 8 | vulns/kerberoast | TGS ticket request |
| 9 | vulns/asreproast | Preauth flag check |
| 10 | vulns/delegation | Delegation attributes |
| 11 | vulns/acl | ACE existence |
| 12 | adcs | CA service + ping |
| 13 | adcs_templates | ESC1 conditions |
| 14 | sysmon | Service + events |
| 15 | wazuh_server | Services + API |
| 16 | wazuh_agent | Service + status |
| 17 | velociraptor_server | Service + frontend |
| 18 | velociraptor_agent | Service + config |
| 19 | file_server | Shares + content |
| 20 | Final integration | Lint + file count |
