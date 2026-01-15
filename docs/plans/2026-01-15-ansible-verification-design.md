# Ansible Role Health Check Verification Design

## Overview

Add comprehensive health checks to all Ansible roles that verify deployment success. Each role will self-validate by confirming resources were created correctly and vulnerabilities are actually exploitable.

## Design Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Verification location | `tasks/verify.yml` per role | Clean separation, keeps main.yml focused on provisioning |
| Failure behavior | Fail immediately | Fast feedback for AI-driven deployments |
| Execution | Always run | Guarantees every deployment is validated |
| Vulnerability checks | Actual exploit verification | Confirms vulnerabilities are exploitable, not just configured |

## File Structure

Each role gets a `tasks/verify.yml` included at the end of `tasks/main.yml`:

```
ansible/roles/<role>/
├── tasks/
│   ├── main.yml      # Existing provisioning tasks
│   └── verify.yml    # New verification tasks
```

For nested vulns roles:
```
ansible/roles/vulns/
├── kerberoast/tasks/verify.yml
├── asreproast/tasks/verify.yml
├── delegation/tasks/verify.yml
└── acl/tasks/verify.yml
```

The include pattern at the end of each `main.yml`:
```yaml
- name: Verify deployment
  ansible.builtin.include_tasks: verify.yml
```

## Verification Patterns by Role

### Domain Controllers (domain_controller, ot_domain_controller)

```yaml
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
```

### Forest Trust (forest_trust)

```yaml
- name: Verify forest trust exists and is bidirectional
  ansible.windows.win_powershell:
    script: |
      $trust = Get-ADTrust -Filter "Target -eq '$($args[0])'"
      if (-not $trust) {
        throw "Trust to $($args[0]) not found"
      }
      if ($trust.Direction -ne 'BiDirectional') {
        throw "Trust is not bidirectional: $($trust.Direction)"
      }
      # Actually query the remote domain
      $remoteUser = Get-ADUser -Identity "Administrator" -Server $args[0]
      if (-not $remoteUser) {
        throw "Cannot query remote domain $($args[0])"
      }
    arguments:
      - "{{ trust_target_domain }}"
```

### Domain Member (domain_member)

```yaml
- name: Verify machine joined to domain
  ansible.windows.win_powershell:
    script: |
      $cs = Get-WmiObject Win32_ComputerSystem
      if (-not $cs.PartOfDomain) { throw "Not joined to domain" }
      if ($cs.Domain -ne "{{ domain_name }}") {
        throw "Wrong domain: $($cs.Domain)"
      }

- name: Verify domain authentication works
  ansible.windows.win_powershell:
    script: |
      $ctx = New-Object DirectoryServices.AccountManagement.PrincipalContext([DirectoryServices.AccountManagement.ContextType]::Domain)
      if (-not $ctx.ConnectedServer) { throw "Cannot authenticate to domain" }
```

### Organizational Units (organizational_units)

```yaml
- name: Verify OUs exist
  microsoft.ad.ou:
    name: "{{ item.name }}"
    path: "{{ item.path }}"
    state: present
  check_mode: true
  register: ou_check
  failed_when: ou_check.changed
  loop: "{{ organizational_units }}"
```

### Users (users)

```yaml
- name: Verify users exist
  microsoft.ad.user:
    name: "{{ item.key }}"
    state: present
  check_mode: true
  register: user_check
  failed_when: user_check.changed
  loop: "{{ ad_users | dict2items }}"

- name: Verify SPNs set correctly
  ansible.windows.win_powershell:
    script: |
      $user = Get-ADUser -Identity $args[0] -Properties ServicePrincipalNames
      $expectedSpn = $args[1]
      if ($user.ServicePrincipalNames -notcontains $expectedSpn) {
        throw "SPN $expectedSpn not found on $($args[0])"
      }
    arguments:
      - "{{ item.key }}"
      - "{{ item.value.spn }}"
  loop: "{{ ad_users | dict2items }}"
  when: item.value.spn is defined
```

### Groups (groups)

```yaml
- name: Verify groups exist
  microsoft.ad.group:
    name: "{{ item.key }}"
    state: present
  check_mode: true
  register: group_check
  failed_when: group_check.changed
  loop: "{{ ad_groups | dict2items }}"

- name: Verify group membership
  ansible.windows.win_powershell:
    script: |
      $group = Get-ADGroup -Identity $args[0]
      $members = Get-ADGroupMember -Identity $group | Select -ExpandProperty SamAccountName
      $expected = $args[1] -split ','
      foreach ($m in $expected) {
        if ($members -notcontains $m) {
          throw "Member $m not in group $($args[0])"
        }
      }
    arguments:
      - "{{ item.key }}"
      - "{{ item.value.members | join(',') }}"
  loop: "{{ ad_groups | dict2items }}"
  when: item.value.members is defined
```

### Kerberoasting (vulns/kerberoast)

Requests an actual TGS ticket to verify the account is kerberoastable:

```yaml
- name: Verify kerberoastable - request TGS ticket
  ansible.windows.win_powershell:
    script: |
      Add-Type -AssemblyName System.IdentityModel
      $spn = $args[0]
      try {
        $token = New-Object System.IdentityModel.Tokens.KerberosRequestorSecurityToken -ArgumentList $spn
        if ($token) { Write-Output "KERBEROASTABLE: $spn" }
      } catch {
        throw "Failed to request TGS for $spn - NOT kerberoastable: $_"
      }
    arguments:
      - "{{ item.spn }}"
  loop: "{{ kerberoast_accounts }}"
  when: kerberoast_accounts is defined
```

### AS-REP Roasting (vulns/asreproast)

Confirms preauth is disabled:

```yaml
- name: Verify asreproastable - check preauth disabled
  ansible.windows.win_powershell:
    script: |
      $user = Get-ADUser -Identity $args[0] -Properties DoesNotRequirePreAuth
      if ($user.DoesNotRequirePreAuth -ne $true) {
        throw "$($args[0]) has preauth enabled - NOT asreproastable"
      }
      Write-Output "ASREPROASTABLE: $($args[0])"
    arguments:
      - "{{ item.user }}"
  loop: "{{ asreproast_accounts }}"
  when: asreproast_accounts is defined
```

### Delegation (vulns/delegation)

Verifies delegation attributes are set:

```yaml
- name: Verify unconstrained delegation
  ansible.windows.win_powershell:
    script: |
      $comp = Get-ADComputer -Identity $args[0] -Properties TrustedForDelegation
      if (-not $comp.TrustedForDelegation) {
        throw "$($args[0]) NOT trusted for unconstrained delegation"
      }
      Write-Output "UNCONSTRAINED: $($args[0])"
    arguments:
      - "{{ item.computer }}"
  loop: "{{ unconstrained_delegation }}"
  when: unconstrained_delegation is defined

- name: Verify constrained delegation
  ansible.windows.win_powershell:
    script: |
      $obj = Get-ADObject -Filter "SamAccountName -eq '$($args[0])'" -Properties msDS-AllowedToDelegateTo
      if (-not $obj.'msDS-AllowedToDelegateTo') {
        throw "$($args[0]) has no constrained delegation targets"
      }
      Write-Output "CONSTRAINED: $($args[0]) -> $($obj.'msDS-AllowedToDelegateTo' -join ', ')"
    arguments:
      - "{{ item.account }}"
  loop: "{{ constrained_delegation }}"
  when: constrained_delegation is defined

- name: Verify RBCD
  ansible.windows.win_powershell:
    script: |
      $comp = Get-ADComputer -Identity $args[0] -Properties msDS-AllowedToActOnBehalfOfOtherIdentity
      if (-not $comp.'msDS-AllowedToActOnBehalfOfOtherIdentity') {
        throw "$($args[0]) has no RBCD configured"
      }
      Write-Output "RBCD: $($args[0])"
    arguments:
      - "{{ item.target }}"
  loop: "{{ rbcd_delegation }}"
  when: rbcd_delegation is defined
```

### ACL Abuse (vulns/acl)

Queries ACL to confirm the ACE exists:

```yaml
- name: Verify vulnerable ACL exists
  ansible.windows.win_powershell:
    script: |
      Import-Module ActiveDirectory
      Set-Location AD:
      $target = Get-ADObject -Filter "SamAccountName -eq '$($args[1])'"
      if (-not $target) {
        $target = Get-ADObject -Filter "Name -eq '$($args[1])'"
      }
      $acl = Get-Acl -Path $target.DistinguishedName
      $principal = $args[0]
      $right = $args[2]
      $found = $acl.Access | Where-Object {
        $_.IdentityReference -match $principal -and
        $_.ActiveDirectoryRights -match $right
      }
      if (-not $found) {
        throw "ACE not found: $principal -> $right on $($args[1])"
      }
      Write-Output "ACL VERIFIED: $principal has $right on $($args[1])"
    arguments:
      - "{{ item.for }}"
      - "{{ item.to }}"
      - "{{ item.right }}"
  loop: "{{ vulnerable_acls }}"
  when: vulnerable_acls is defined
```

### ADCS (adcs)

```yaml
- name: Verify CA service running
  ansible.windows.win_service:
    name: CertSvc
    state: started
  check_mode: true
  register: ca_check
  failed_when: ca_check.changed

- name: Verify CA responding
  ansible.windows.win_powershell:
    script: |
      $result = certutil -ping
      if ($LASTEXITCODE -ne 0) { throw "CA not responding: $result" }
      Write-Output "CA responding"
```

### ADCS Templates (adcs_templates)

Verifies ESC1 vulnerability conditions:

```yaml
- name: Verify ESC1 template is vulnerable
  ansible.windows.win_powershell:
    script: |
      $templateName = $args[0]
      $configNC = (Get-ADRootDSE).configurationNamingContext
      $template = Get-ADObject -SearchBase "CN=Certificate Templates,CN=Public Key Services,CN=Services,$configNC" `
        -Filter "Name -eq '$templateName'" `
        -Properties msPKI-Certificate-Name-Flag, msPKI-RA-Signature, pKIExtendedKeyUsage

      if (-not $template) {
        throw "Template $templateName not found"
      }

      # Check: Enrollee supplies subject (flag includes ENROLLEE_SUPPLIES_SUBJECT = 1)
      if (($template.'msPKI-Certificate-Name-Flag' -band 1) -ne 1) {
        throw "Template $templateName does not allow enrollee to supply subject"
      }

      # Check: No manager approval (signature = 0)
      if ($template.'msPKI-RA-Signature' -ne 0) {
        throw "Template $templateName requires manager approval"
      }

      # Check: Client Authentication EKU (1.3.6.1.5.5.7.3.2)
      if ($template.pKIExtendedKeyUsage -notcontains '1.3.6.1.5.5.7.3.2') {
        throw "Template $templateName missing Client Authentication EKU"
      }

      Write-Output "ESC1 VULNERABLE: $templateName"
    arguments:
      - "{{ item }}"
  loop: "{{ adcs_vulnerable_templates }}"
  when: adcs_vulnerable_templates is defined
```

### Sysmon (sysmon)

```yaml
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
      $events = Get-WinEvent -LogName "Microsoft-Windows-Sysmon/Operational" -MaxEvents 5 -ErrorAction Stop
      if ($events.Count -eq 0) { throw "No Sysmon events found" }
      Write-Output "Sysmon generating events: $($events.Count) recent events found"
```

### Wazuh Server (wazuh_server)

```yaml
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
  register: wazuh_api

- name: Verify Wazuh indexer healthy
  ansible.builtin.uri:
    url: "https://localhost:9200/_cluster/health"
    user: "admin"
    password: "{{ wazuh_admin_password }}"
    validate_certs: false
    return_content: true
  register: indexer_health
  failed_when: indexer_health.json.status == 'red'
```

### Wazuh Agent (wazuh_agent)

```yaml
- name: Verify Wazuh agent service running
  ansible.windows.win_service:
    name: WazuhSvc
    state: started
  check_mode: true
  register: agent_check
  failed_when: agent_check.changed

- name: Verify agent connected to server
  ansible.windows.win_shell: |
    $status = & "C:\Program Files (x86)\ossec-agent\agent-control.exe" -s
    if ($status -notmatch "connected") { exit 1 }
  register: agent_status
  failed_when: agent_status.rc != 0
```

### Velociraptor Server (velociraptor_server)

```yaml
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
    status_code: 200
```

### Velociraptor Agent (velociraptor_agent)

```yaml
- name: Verify Velociraptor client service
  ansible.windows.win_service:
    name: Velociraptor
    state: started
  check_mode: true
  register: velo_client_check
  failed_when: velo_client_check.changed

- name: Verify client has writeback (enrolled)
  ansible.windows.win_powershell:
    script: |
      $configPath = "C:\Program Files\Velociraptor\client.config.yaml"
      if (-not (Test-Path $configPath)) {
        throw "Client config not found"
      }
      $config = Get-Content $configPath -Raw
      if ($config -notmatch "writeback") {
        throw "Client not enrolled (no writeback)"
      }
      Write-Output "Velociraptor client enrolled"
```

### File Server (file_server)

```yaml
- name: Verify SMB shares exist
  ansible.windows.win_powershell:
    script: |
      $share = Get-SmbShare -Name $args[0] -ErrorAction Stop
      if (-not $share) { throw "Share $($args[0]) not found" }
      Write-Output "Share exists: $($args[0])"
    arguments:
      - "{{ item.name }}"
  loop: "{{ smb_shares }}"

- name: Verify share content present
  ansible.windows.win_find:
    paths: "{{ share_base_path }}\\{{ item.name }}"
    recurse: true
    file_type: file
  register: share_files
  failed_when: share_files.matched == 0
  loop: "{{ smb_shares }}"
  when: item.content_source is defined

- name: Verify share permissions
  ansible.windows.win_powershell:
    script: |
      $acl = Get-SmbShareAccess -Name $args[0]
      Write-Output "Share $($args[0]) permissions:"
      $acl | ForEach-Object { Write-Output "  $($_.AccountName): $($_.AccessRight)" }
    arguments:
      - "{{ item.name }}"
  loop: "{{ smb_shares }}"
```

## Roles Summary

| Role | Verification Type | Key Checks |
|------|------------------|------------|
| common | None | Base setup only |
| domain_controller | Service + Query | NTDS, DNS, domain queryable |
| ot_domain_controller | Service + Query | NTDS, DNS, domain queryable |
| forest_trust | Query + Resolution | Trust exists, bidirectional, cross-domain query |
| domain_member | Query | Domain joined, authentication works |
| organizational_units | Idempotent check | OUs exist |
| users | Idempotent + Query | Users exist, SPNs set |
| groups | Idempotent + Query | Groups exist, membership correct |
| vulns/kerberoast | Exploit verification | TGS ticket requestable |
| vulns/asreproast | Attribute check | DoesNotRequirePreAuth = true |
| vulns/delegation | Attribute check | Delegation flags/attributes set |
| vulns/acl | ACL query | ACE exists on target |
| adcs | Service + Ping | CertSvc running, CA responding |
| adcs_templates | Attribute check | ESC1 conditions met |
| sysmon | Service + Events | Service running, events generating |
| wazuh_server | Service + API | Manager running, API/indexer healthy |
| wazuh_agent | Service + Status | Agent running, connected |
| velociraptor_server | Service + HTTP | Service running, frontend accessible |
| velociraptor_agent | Service + Config | Service running, enrolled |
| file_server | SMB + Files | Shares exist, content present |

## References

- [Red Team Notes - Kerberoasting](https://www.ired.team/offensive-security-experiments/active-directory-kerberos-abuse/t1208-kerberoasting)
- [Netwrix - AS-REP Roasting](https://blog.netwrix.com/2022/11/03/cracking_ad_password_with_as_rep_roasting/)
- [Netwrix - Unconstrained Delegation](https://netwrix.com/en/resources/blog/unconstrained-delegation/)
- [Redfox Security - ADCS ESC1](https://redfoxsec.com/blog/exploiting-misconfigured-active-directory-certificate-template-esc1/)
- [Red Team Notes - ACL Abuse](https://www.ired.team/offensive-security-experiments/active-directory-kerberos-abuse/abusing-active-directory-acls-aces)
- [Microsoft Learn - Get-ADTrust](https://learn.microsoft.com/en-us/powershell/module/activedirectory/get-adtrust)
- [Wazuh API Documentation](https://documentation.wazuh.com/current/user-manual/api/reference.html)
