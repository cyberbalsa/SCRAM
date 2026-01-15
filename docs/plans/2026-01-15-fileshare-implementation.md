# Fileshare Generator Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Create the fileshare_generator scaffolding and Ansible file_server role for deploying realistic corporate file shares.

**Architecture:** Configuration-driven document generation using Claude Code as the engine. YAML configs define personas, loot placement, and folder structures. Ansible role deploys generated content to Windows file servers.

**Tech Stack:** YAML configs, Markdown instructions, Ansible (win_share, win_copy, win_acl)

---

## Task 1: Create Directory Structure

**Files:**
- Create: `fileshare_generator/`
- Create: `fileshare_generator/templates/`
- Create: `fileshare_generator/reference/`
- Create: `fileshare_generator/output/corporate/`
- Create: `fileshare_generator/output/seneca_falls/`
- Create: `fileshare_generator/output/mohawk_ridge/`

**Step 1: Create the directory tree**

```bash
mkdir -p fileshare_generator/{templates,reference,output/{corporate,seneca_falls,mohawk_ridge}}
```

**Step 2: Verify structure**

Run: `tree fileshare_generator`
Expected:
```
fileshare_generator
├── output
│   ├── corporate
│   ├── mohawk_ridge
│   └── seneca_falls
├── reference
└── templates
```

**Step 3: Add .gitkeep files to empty directories**

```bash
touch fileshare_generator/templates/.gitkeep
touch fileshare_generator/reference/.gitkeep
touch fileshare_generator/output/corporate/.gitkeep
touch fileshare_generator/output/seneca_falls/.gitkeep
touch fileshare_generator/output/mohawk_ridge/.gitkeep
```

**Step 4: Commit**

```bash
git add fileshare_generator/
git commit -m "feat(fileshare): scaffold directory structure"
```

---

## Task 2: Create Personas Configuration

**Files:**
- Create: `fileshare_generator/personas.yml`

**Step 1: Write personas.yml**

```yaml
# ESN Employee Personas
# Used for consistent names, backstories, and document attribution across file shares

---
# Departed employees (left artifacts behind)
departed:
  - name: "Katherine Walsh"
    username: "kwalsh"
    title: "HR Director"
    department: "Corporate HR"
    site: "HQ"
    years_employed: 15
    termination_date: "2023-08-15"
    termination_reason: "resigned"
    folder: "Kathy's Folder"
    left_behind:
      - "KeePass_Export_DONT_DELETE.csv"
      - "Personal_Budget.xlsx"
      - "Vacation_Request_Template.docx"

  - name: "Michael Chen"
    username: "mchen"
    title: "Senior Plant Engineer"
    department: "Plant Engineering"
    site: "SF"
    years_employed: 28
    termination_date: "2024-06-30"
    termination_reason: "retired"
    folder: "Mike_Retirement_Backup"
    left_behind:
      - "Reactor_Coolant_System_Notes.docx"
      - "Outage_Lessons_Learned_1996-2024.xlsx"
      - "Training_Materials_OLD/"

  - name: "David Thompson"
    username: "dthompson"
    title: "IT Manager"
    department: "Corporate IT"
    site: "HQ"
    years_employed: 8
    termination_date: "2022-03-01"
    termination_reason: "terminated"
    folder: "DThompson_Archive"
    left_behind:
      - "Password_List_TEMP.txt"
      - "Server_Inventory_2021.xlsx"

# Active employees (create current documents)
active:
  - name: "Robert Martinez"
    username: "rmartinez"
    title: "IT Security Analyst"
    department: "Corporate IT"
    site: "HQ"
    years_employed: 5
    creates:
      - "Phishing_Report_Oct2024.msg"
      - "Security_Awareness_Failures.xlsx"
      - "Incident_Response_Playbook.docx"

  - name: "Jennifer Adams"
    username: "jadams"
    title: "HR Manager"
    department: "Corporate HR"
    site: "HQ"
    years_employed: 7
    creates:
      - "Employee_Master_List.xlsx"
      - "Onboarding_Checklist.docx"
      - "Termination_Procedures.docx"

  - name: "William Park"
    username: "wpark"
    title: "Control Room Supervisor"
    department: "Operations"
    site: "SF"
    years_employed: 18
    creates:
      - "Shift_Turnover_Template.docx"
      - "ERO_Roster_2024.xlsx"
      - "Simulator_Scenario_Bank.xlsx"

  - name: "Maria Garcia"
    username: "mgarcia"
    title: "Health Physics Technician"
    department: "Health Physics"
    site: "SF"
    years_employed: 12
    creates:
      - "RWP_Template.docx"
      - "Dosimetry_Report_Q4_2024.xlsx"

  - name: "James Wilson"
    username: "jwilson"
    title: "Maintenance Supervisor"
    department: "Maintenance"
    site: "MR"
    years_employed: 15
    creates:
      - "Outage_Schedule_2024.xlsx"
      - "Contractor_Onboarding.xlsx"
      - "Work_Order_Tracking.xlsx"

  - name: "Sarah Chen"
    username: "schen"
    title: "Grid Operations Engineer"
    department: "Engineering"
    site: "HQ"
    years_employed: 4
    creates:
      - "Grid_Reliability_Report.docx"
      - "Transmission_Planning_2025.pptx"

  - name: "Thomas Brown"
    username: "tbrown"
    title: "Finance Manager"
    department: "Finance"
    site: "HQ"
    years_employed: 11
    creates:
      - "Budget_FY2024.xlsx"
      - "Vendor_Contracts_Summary.xlsx"
      - "Credit_Card_Reconciliation.xlsx"

  - name: "Lisa Anderson"
    username: "landerson"
    title: "Executive Assistant"
    department: "Executive"
    site: "HQ"
    years_employed: 9
    creates:
      - "Board_Meeting_Minutes.docx"
      - "Strategic_Planning_Draft.pptx"
      - "Executive_Travel_Schedule.xlsx"

# Vendor/contractor personas (temporary access, external)
vendors:
  - name: "Flowserve Support"
    company: "Flowserve Corporation"
    account: "flowserve_support"
    access_type: "VPN"
    purpose: "Pump maintenance support"
    credentials_location: "Contractor_Docs/Vendor_Access.docx"

  - name: "ABB Service"
    company: "ABB Ltd"
    account: "abb_service"
    access_type: "VPN"
    purpose: "DCS maintenance and upgrades"
    credentials_location: "Engineering/OT_Integration/PI_Historian_Config.docx"

  - name: "Siemens OEM"
    company: "Siemens Energy"
    account: "siemens_oem"
    access_type: "VPN"
    purpose: "Turbine control system support"
    credentials_location: "IT/Remote Access/VPN_Setup_Instructions.docx"
```

**Step 2: Validate YAML syntax**

Run: `python3 -c "import yaml; yaml.safe_load(open('fileshare_generator/personas.yml'))"`
Expected: No output (successful parse)

**Step 3: Commit**

```bash
git add fileshare_generator/personas.yml
git commit -m "feat(fileshare): add personas configuration"
```

---

## Task 3: Create Loot Map Configuration

**Files:**
- Create: `fileshare_generator/loot_map.yml`

**Step 1: Write loot_map.yml**

```yaml
# ESN Loot Map
# Defines sensitive documents and their contents for red team discovery

---
credentials:
  # Corporate IT - Service Accounts
  - file: "corporate/Corporate/IT/AD Administration/Old/ServiceAccounts.xlsx"
    secret_type: password_list
    description: "Tracking spreadsheet for service accounts with passwords in Notes column"
    accounts:
      - {name: "svc_backup", pass: "Backup2023!", desc: "Veeam backup service"}
      - {name: "svc_scada", pass: "Nuclear123!", desc: "SCADA integration account"}
      - {name: "svc_sql", pass: "SQLServer2019!", desc: "SQL Server service"}
      - {name: "svc_sccm", pass: "ConfigMgr2022!", desc: "SCCM service account"}

  # Departed HR Director's folder
  - file: "corporate/Corporate/HR/Kathy's Folder/KeePass_Export_DONT_DELETE.csv"
    secret_type: keepass_export
    description: "CSV export from KeePass, includes executive accounts"
    accounts:
      - {title: "CEO Portal", user: "ceo_admin", pass: "Executive2024!"}
      - {title: "Board Portal", user: "board_access", pass: "BoardRoom99"}
      - {title: "SAP Admin", user: "sap_admin", pass: "SAPadmin123"}

  # IT Scripts folder
  - file: "corporate/Corporate/IT/Scripts/Backup_Script.ps1"
    secret_type: hardcoded_script
    description: "PowerShell backup script with embedded credentials"
    content: |
      # Backup script - DO NOT MODIFY
      $cred = New-Object PSCredential("ESN\svc_backup", (ConvertTo-SecureString "Backup2023!" -AsPlainText -Force))
      Invoke-Command -ComputerName ESN-HQ-FS01 -Credential $cred -ScriptBlock { ... }

  # VPN setup doc
  - file: "corporate/Corporate/IT/Remote Access/VPN_Setup_Instructions.docx"
    secret_type: embedded_creds
    description: "VPN setup guide with default credentials for testing"
    creds_in_text: "For initial testing, use account: vpn_test / VPNtest2024!"

  # Plant contractor docs
  - file: "seneca_falls/PlantDocs/Maintenance/Contractor Docs/Contractor_Onboarding.xlsx"
    secret_type: password_list
    description: "Contractor temp passwords that were never changed"
    accounts:
      - {name: "flowserve_temp", pass: "Flowserve2024", desc: "Flowserve support"}
      - {name: "abb_temp", pass: "ABBservice1", desc: "ABB DCS support"}
      - {name: "contractor_wifi", pass: "ContractorWifi!", desc: "Guest wifi"}

  # OT credentials
  - file: "corporate/Corporate/Engineering/SCADA_OLD - DONT USE/SCADA_Upgrade_Notes.txt"
    secret_type: plaintext_file
    description: "Legacy SCADA notes with historian credentials"
    content: |
      PI Historian Connection:
      Server: ESN-SF-HIST01
      User: piuser
      Pass: PIhistorian2019

      OPC Server:
      User: opc_admin
      Pass: OPCadmin123!

  # Emergency roster with password hints
  - file: "seneca_falls/PlantDocs/Emergency Response/ERO_Roster_2024.xlsx"
    secret_type: password_hints
    description: "Emergency roster with personal info and password hints in notes"
    sensitive_fields: ["cell_phone", "home_address", "password_hint"]

network_intel:
  - file: "corporate/Corporate/IT/Infrastructure/Network_Diagram_2023.vsdx"
    description: "Full network topology with IPs and VLAN assignments"
    content_hint: "Include all subnets: 10.10.10.0/24 (HQ), 10.10.20.0/24 (SF), 10.10.30.0/24 (MR)"

  - file: "corporate/Corporate/IT/Infrastructure/IP_Allocation.xlsx"
    description: "IP address assignments for all systems"
    content_hint: "Every server, workstation, and network device with IP, MAC, and purpose"

  - file: "corporate/Corporate/IT/Security/Firewall_Rules_Export.xlsx"
    description: "Firewall ruleset export showing allowed traffic between zones"
    content_hint: "Rules between IT/OT, external access, vendor VPN paths"

  - file: "corporate/Corporate/IT/Disaster Recovery/DR_Runbook.docx"
    description: "Disaster recovery procedures with system dependencies"
    content_hint: "Recovery order, backup locations, critical system list"

  - file: "corporate/Corporate/IT/Remote Access/VendorVPN_Connections.xlsx"
    description: "Third-party VPN access documentation"
    content_hint: "Vendor names, VPN IPs, access schedules, contact info"

  - file: "corporate/Corporate/Engineering/SCADA_OLD - DONT USE/OT_Network_Segmentation.pdf"
    description: "IT/OT network boundary documentation"
    content_hint: "Segmentation architecture, allowed cross-boundary traffic, jump hosts"

business_intel:
  - file: "corporate/Corporate/HR/Employee Records/Employee_Master_List.xlsx"
    description: "Full employee roster with PII"
    content_hint: "Name, SSN, DOB, address, emergency contact, hire date, salary grade"

  - file: "corporate/Corporate/HR/Compensation/Salary_Bands_2024.xlsx"
    description: "Salary bands and employee compensation"
    content_hint: "Job grades, salary ranges, who's at what level"

  - file: "corporate/Corporate/Legal/M&A/Project Lighthouse/Project_Lighthouse_Summary.pptx"
    description: "Confidential acquisition target details"
    content_hint: "Target company valuation, deal terms, timeline, due diligence findings"

  - file: "corporate/Corporate/Executive/Board Meetings/Board_Deck_Q4_2024.pptx"
    description: "Executive board presentation"
    content_hint: "Financial results, strategic initiatives, risk assessment, executive compensation"

  - file: "corporate/Corporate/Legal/NRC Correspondence/NRC_Inspection_Findings.pdf"
    description: "NRC inspection violations and remediation status"
    content_hint: "Safety violations, corrective actions, fines, compliance timeline"

  - file: "seneca_falls/PlantDocs/Security/Security_Clearance_Tracker.xlsx"
    description: "Personnel security clearance status"
    content_hint: "Employee names, clearance level, expiration date, access areas"

ir_investigation:
  - file: "corporate/Corporate/IT/Security/Incidents/Phishing_Report_Oct2024.msg"
    description: "Previous phishing incident report"
    content_hint: "Attack details, affected users, indicators of compromise, remediation"

  - file: "corporate/Corporate/IT/Security/Suspicious_Login_Alert.pdf"
    description: "Security alert about suspicious login activity"
    content_hint: "Anomalous authentication patterns detected in past"

  - file: "corporate/Corporate/IT/Helpdesk/Password_Reset_Requests.xlsx"
    description: "Helpdesk ticket log for password resets"
    content_hint: "Who requested resets, when, patterns that might indicate compromise"

  - file: "corporate/Corporate/IT/Remote Access/VPN_Usage_Audit.xlsx"
    description: "VPN connection audit log"
    content_hint: "User, source IP, connection times, data transferred"

  - file: "corporate/Corporate/HR/Terminations/Terminated_Employees_2024.xlsx"
    description: "Recently terminated employee list"
    content_hint: "Name, termination date, reason, access revocation status"

  - file: "corporate/Corporate/IT/Change Management/IT_Change_Log.docx"
    description: "IT change management records"
    content_hint: "System changes, who made them, when, approval status"

  - file: "corporate/Corporate/IT/Security/Training/Security_Awareness_Failures.xlsx"
    description: "Employees who failed phishing simulations"
    content_hint: "Names, click rates, training status - potential targets"
```

**Step 2: Validate YAML syntax**

Run: `python3 -c "import yaml; yaml.safe_load(open('fileshare_generator/loot_map.yml'))"`
Expected: No output (successful parse)

**Step 3: Commit**

```bash
git add fileshare_generator/loot_map.yml
git commit -m "feat(fileshare): add loot map configuration"
```

---

## Task 4: Create Folder Structure Configuration

**Files:**
- Create: `fileshare_generator/folder_structure.yml`

**Step 1: Write folder_structure.yml**

```yaml
# ESN Folder Structure
# Defines the directory tree for each file share

---
corporate:
  # Main departmental share on ESN-HQ-FS01
  Corporate:
    HR:
      - "Benefits 2024/"
      - "Benefits 2023/"
      - "Old Benefits/"
      - "Onboarding/"
      - "Terminations/"
      - "Employee Records/"
      - "Org Charts/"
      - "Recruiting/"
      - "Compensation/"
      - "Labor Relations/"
      - "Kathy's Folder/"          # Departed HR director
    Finance:
      AP: []
      AR: []
      Budgets:
        - "FY2024/"
        - "FY2023/"
        - "FY2022 FINAL/"
        - "FY2022 FINAL (2)/"
        - "FY2022 FINAL USE THIS ONE/"
      Audits: []
      "Vendor Contracts": []
      "Credit Card Receipts": []
    Legal:
      Contracts: []
      "NRC Correspondence": []
      "Litigation Hold - DO NOT DELETE": []
      M&A:
        "Project Lighthouse": []
    Engineering:
      "Grid Operations": []
      "Transmission Planning": []
      "Substation Docs": []
      "SCADA_OLD - DONT USE": []   # Legacy OT docs
      "OT_Integration": []
    Executive:
      "Board Meetings": []
      "Strategic Planning": []
      Misc: []
    IT:
      Infrastructure: []
      Security:
        Incidents: []
        Training: []
      Scripts: []
      "AD Administration":
        Old: []
      Helpdesk: []
      "Remote Access": []
      "Change Management": []
      "Disaster Recovery": []
    Shared:
      Templates: []
      "Company Photos": []
      "Holiday Party 2023": []
      "New Folder (3)": []         # Classic abandoned folder
    "PlantSync_Backup": []         # Failed sync from 2022

  # IT-only share
  IT:
    Scripts: []
    "AD Administration":
      Old: []
      Current: []
    Infrastructure: []
    Security:
      Incidents: []
      Training: []
    Helpdesk: []
    "Remote Access": []
    "Change Management": []
    "Disaster Recovery": []

  # Public dumping ground
  Public:
    Announcements: []
    "Company Events": []
    "Lost and Found": []
    Misc: []

seneca_falls:
  PlantDocs:
    "Control Room":
      "Shift Logs": []
      Procedures:
        "Normal Operations": []
        Emergency: []
        "Annunciator Response": []
        "OLD PROCEDURES - DO NOT USE": []
      "Operator Rounds": []
      "Turnover Sheets": []
    Maintenance:
      "Work Orders": []
      "PM Schedules": []
      "Valve Lineups": []
      "Contractor Docs": []
      "Outage 2024":
        Schedule: []
        Contracts: []
        "Contractor Badges": []
    "Health Physics":
      Dosimetry: []
      "Contamination Surveys": []
      RWP: []
      "Source Inventory": []
    Chemistry:
      "Lab Results": []
      "Water Treatment": []
      "Sample Schedules": []
    Training:
      "Lesson Plans": []
      "Simulator Scenarios": []
      "Operator Quals": []
      "NRC Exam Prep": []
    "Emergency Response":
      "ERO Roster": []
      "Drill Reports": []
      "FEMA Correspondence": []
    Security:
      "Access Lists": []
      "Badge Requests": []
      "Vehicle Permits": []
      FFD: []
    "HQ_Mirror": []                # Broken sync from corporate
    "Mike_Retirement_Backup": []   # Retired engineer's files

  Engineering:
    Drawings: []
    Calculations: []
    "Design Changes": []
    "System Descriptions": []
    Vendor: []

mohawk_ridge:
  PlantDocs:
    "Control Room":
      "Shift Logs": []
      Procedures:
        "Normal Operations": []
        Emergency: []
        "Annunciator Response": []
        "OLD PROCEDURES - DO NOT USE": []
      "Operator Rounds": []
      "Turnover Sheets": []
    Maintenance:
      "Work Orders": []
      "PM Schedules": []
      "Valve Lineups": []
      "Contractor Docs": []
    "Health Physics":
      Dosimetry: []
      "Contamination Surveys": []
      RWP: []
    Chemistry:
      "Lab Results": []
      "Water Treatment": []
    Training:
      "Lesson Plans": []
      "Simulator Scenarios": []
    "Emergency Response":
      "ERO Roster": []
      "Drill Reports": []
    Security:
      "Access Lists": []
      "Badge Requests": []
      FFD: []
    "SenecaFalls_Copy": []         # Manual backup attempt
    "Licensing_Project_2019": []   # Abandoned project
    "Temp": []                     # Files from 2017

  Engineering:
    Drawings: []
    Calculations: []
    "Design Changes": []
    Vendor: []

# Chaos artifacts to scatter
chaos_artifacts:
  empty_folders:
    - "New Folder/"
    - "New Folder (2)/"
    - "Untitled Folder/"
    - "temp/"
    - "OLD/"
    - "Archive/"
    - "DO NOT DELETE/"

  temp_files:
    - "~$*.docx"
    - "~$*.xlsx"
    - "Thumbs.db"
    - ".DS_Store"
    - "desktop.ini"
```

**Step 2: Validate YAML syntax**

Run: `python3 -c "import yaml; yaml.safe_load(open('fileshare_generator/folder_structure.yml'))"`
Expected: No output (successful parse)

**Step 3: Commit**

```bash
git add fileshare_generator/folder_structure.yml
git commit -m "feat(fileshare): add folder structure configuration"
```

---

## Task 5: Create GENERATE.md Instructions

**Files:**
- Create: `fileshare_generator/GENERATE.md`

**Step 1: Write GENERATE.md**

```markdown
# ESN File Share Generation

> **For Claude Code:** This document provides instructions for generating realistic file share content.

## Context

Empire State Nuclear (ESN) is a fictional nuclear utility operating two plants in upstate New York:

- **Corporate HQ (Albany)** - `esn.local` domain
  - Grid operations, regulatory compliance, HR, Finance, IT, Legal, Executive
  - Power utility business focus (not just generic corporate)

- **Seneca Falls Generating Station** - `esn-ot.local` domain
  - Nuclear power plant operations
  - Control room, maintenance, health physics, chemistry, training, security

- **Mohawk Ridge Nuclear Facility** - `esn-ot.local` domain
  - Second nuclear plant, similar structure to Seneca Falls
  - Has unique chaos artifacts (abandoned projects, manual backups)

## Document Generation Goals

1. **Red Team Loot** - Credentials, network intel, business secrets hidden throughout
2. **IR Investigation Material** - Documents that tell a story for forensic analysis
3. **Realistic Chaos** - 10+ years of ungoverned file share mess
4. **Industry Authenticity** - Real utility/nuclear terminology and document formats

## Running Generation

### Prerequisites

1. Read configuration files:
   - `personas.yml` - Employee names and backstories
   - `loot_map.yml` - What secrets go where
   - `folder_structure.yml` - Directory hierarchy

2. Reference the design doc:
   - `docs/plans/2026-01-15-fileshare-design.md`

### Execution Steps

1. **Create TodoWrite checklist** from document categories:
   - [ ] Corporate HR documents
   - [ ] Corporate Finance documents
   - [ ] Corporate IT documents (including loot)
   - [ ] Corporate Engineering documents
   - [ ] Corporate Legal/Executive documents
   - [ ] Seneca Falls plant operations
   - [ ] Seneca Falls technical documents
   - [ ] Mohawk Ridge plant operations
   - [ ] Loot injection pass
   - [ ] Chaos pass (duplicates, temp files, timestamps)

2. **Use superpowers:dispatching-parallel-agents** for department batches:
   - Each subagent handles one department/category
   - Use haiku model for cost efficiency
   - Write files directly to `output/` directories

3. **Mark todos complete** as each batch finishes

4. **Run chaos pass** at end:
   - Create duplicate files with mangled names
   - Add temp files (~$, Thumbs.db)
   - Create empty "New Folder" directories

## Document Style Guide

### General Rules

- Use realistic typos occasionally (teh, recieve, definately)
- Inconsistent date formats (MM/DD/YYYY, DD/MM/YYYY, YYYY-MM-DD)
- Mix formal and informal tone
- Some files have tracked changes left on
- Email chains reference other documents in the share
- Use real employee names from `personas.yml`

### Nuclear/Utility Terminology

**Corporate (Grid Operations):**
- NERC (North American Electric Reliability Corporation)
- FERC (Federal Energy Regulatory Commission)
- ISO (Independent System Operator)
- PJM, NYISO (regional grid operators)
- Load forecasting, capacity planning, transmission constraints
- Renewable integration, demand response

**Plant Operations:**
- NRC (Nuclear Regulatory Commission)
- INPO (Institute of Nuclear Power Operations)
- RWP (Radiation Work Permit)
- ALARA (As Low As Reasonably Achievable)
- LCO (Limiting Condition for Operation)
- TS (Technical Specifications)
- FSAR (Final Safety Analysis Report)
- SRO (Senior Reactor Operator)
- RO (Reactor Operator)
- AOP (Abnormal Operating Procedure)
- EOP (Emergency Operating Procedure)

### File Naming Patterns

**Corporate:**
- `Meeting_Notes_2024-03-15.docx`
- `Budget_FY2024_DRAFT_v3.xlsx`
- `RE_RE_FW_Question_About_Benefits.msg`
- `Policy_Remote_Work_FINAL_APPROVED.docx`

**Plant:**
- `Shift_Log_2024-11-15_Day.docx`
- `SOP-4.2.1_Valve_Lineup_Primary.docx`
- `ARP-A1-2_High_Reactor_Level.docx`
- `WO-2024-4521_Pump_Repair.pdf`
- `RWP-2024-0156_Reactor_Head.docx`

## Document Volume Targets

| Category | Target Count |
|----------|--------------|
| Corporate HR | ~60 files |
| Corporate Finance | ~50 files |
| Corporate IT | ~70 files |
| Corporate Engineering | ~40 files |
| Corporate Legal/Executive | ~30 files |
| Seneca Falls Operations | ~150 files |
| Mohawk Ridge Operations | ~100 files |
| Loot documents | ~40 files |
| Chaos artifacts | ~60 items |
| **Total** | **~600 files** |

## Output Structure

Generated documents go to:

```
output/
├── corporate/           → ESN-HQ-FS01
│   ├── Corporate/       → \\ESN-HQ-FS01\Corporate
│   ├── IT/              → \\ESN-HQ-FS01\IT
│   └── Public/          → \\ESN-HQ-FS01\Public
├── seneca_falls/        → ESN-SF-HIST01
│   ├── PlantDocs/       → \\ESN-SF-HIST01\PlantDocs
│   └── Engineering/     → \\ESN-SF-HIST01\Engineering
└── mohawk_ridge/        → ESN-MR-HIST01
    ├── PlantDocs/       → \\ESN-MR-HIST01\PlantDocs
    └── Engineering/     → \\ESN-MR-HIST01\Engineering
```

## Verification

After generation, verify:

1. **File counts** match targets (within 10%)
2. **Loot files** exist in correct locations per `loot_map.yml`
3. **Folder structure** matches `folder_structure.yml`
4. **No empty share roots** - each share has content
```

**Step 2: Commit**

```bash
git add fileshare_generator/GENERATE.md
git commit -m "feat(fileshare): add generation instructions"
```

---

## Task 6: Create Ansible file_server Role Structure

**Files:**
- Create: `ansible/roles/file_server/tasks/main.yml`
- Create: `ansible/roles/file_server/defaults/main.yml`
- Create: `ansible/roles/file_server/handlers/main.yml`

**Step 1: Create role directories**

```bash
mkdir -p ansible/roles/file_server/{tasks,defaults,handlers}
```

**Step 2: Write defaults/main.yml**

```yaml
---
# Default variables for file_server role

# Base path for shares on Windows
share_base_path: "C:\\Shares"

# Path to generated fileshare content (relative to ansible/)
fileshare_output: "../fileshare_generator/output"

# Default share permissions
default_share_permissions:
  - user: "Domain Users"
    rights: "Read"

# Timestamp randomization range (days ago)
timestamp_min_days: 30
timestamp_max_days: 1800
```

**Step 3: Write tasks/main.yml**

```yaml
---
# file_server role - Deploy SMB shares with generated content

- name: Create share directories
  ansible.windows.win_file:
    path: "{{ share_base_path }}\\{{ item.name }}"
    state: directory
  loop: "{{ smb_shares }}"

- name: Create SMB shares
  ansible.windows.win_share:
    name: "{{ item.name }}"
    path: "{{ share_base_path }}\\{{ item.name }}"
    full: "{{ item.full_access | default(['Domain Admins']) }}"
    change: "{{ item.change_access | default([]) }}"
    read: "{{ item.read_access | default(['Domain Users']) }}"
    state: present
  loop: "{{ smb_shares }}"

- name: Copy generated documents to shares
  ansible.windows.win_copy:
    src: "{{ fileshare_output }}/{{ site_name }}/{{ item.content_source }}/"
    dest: "{{ share_base_path }}\\{{ item.name }}\\"
  loop: "{{ smb_shares }}"
  when: item.content_source is defined

- name: Randomize file timestamps for realism
  ansible.windows.win_shell: |
    $files = Get-ChildItem -Path "{{ share_base_path }}\\{{ item.name }}" -Recurse -File
    foreach ($file in $files) {
        $daysAgo = Get-Random -Minimum {{ timestamp_min_days }} -Maximum {{ timestamp_max_days }}
        $newDate = (Get-Date).AddDays(-$daysAgo)
        $file.LastWriteTime = $newDate
        $file.CreationTime = $newDate.AddDays(-(Get-Random -Minimum 0 -Maximum 30))
    }
  loop: "{{ smb_shares }}"
  when: item.randomize_timestamps | default(true)

- name: Set weak permissions on public paths (vulnerable by design)
  ansible.windows.win_acl:
    path: "{{ share_base_path }}\\{{ item }}"
    user: "Everyone"
    rights: Read
    type: allow
    state: present
    inherit: ContainerInherit, ObjectInherit
  loop: "{{ share_public_paths | default([]) }}"
```

**Step 4: Write handlers/main.yml**

```yaml
---
# Handlers for file_server role
# (Currently no handlers needed - shares are stateless)
```

**Step 5: Verify role structure**

Run: `tree ansible/roles/file_server`
Expected:
```
ansible/roles/file_server
├── defaults
│   └── main.yml
├── handlers
│   └── main.yml
└── tasks
    └── main.yml
```

**Step 6: Lint the role**

Run: `ansible-lint ansible/roles/file_server/`
Expected: No errors

**Step 7: Commit**

```bash
git add ansible/roles/file_server/
git commit -m "feat(ansible): add file_server role for SMB share deployment"
```

---

## Task 7: Add Share Variables to Group Vars

**Files:**
- Modify: `ansible/inventory/group_vars/hq_servers.yml`
- Create: `ansible/inventory/group_vars/sf_hosts.yml` (if not exists)
- Create: `ansible/inventory/group_vars/mr_hosts.yml` (if not exists)

**Step 1: Check existing group_vars files**

Run: `ls -la ansible/inventory/group_vars/`

**Step 2: Add HQ share configuration**

Append to `ansible/inventory/group_vars/hq_servers.yml` (or create if missing):

```yaml
# File server configuration for ESN-HQ-FS01
smb_shares:
  - name: Corporate
    content_source: Corporate
    full_access:
      - "Domain Admins"
    read_access:
      - "Domain Users"
    randomize_timestamps: true

  - name: IT
    content_source: IT
    full_access:
      - "Domain Admins"
      - "IT Admins"
    read_access:
      - "IT Staff"
    randomize_timestamps: true

  - name: Public
    content_source: Public
    full_access:
      - "Domain Users"
    read_access:
      - "Everyone"
    randomize_timestamps: true

site_name: corporate

share_public_paths:
  - "Public"
```

**Step 3: Create SF share configuration**

Create/update `ansible/inventory/group_vars/sf_hosts.yml`:

```yaml
# File server configuration for ESN-SF-HIST01
smb_shares:
  - name: PlantDocs
    content_source: PlantDocs
    full_access:
      - "Domain Admins"
      - "Plant Managers"
    read_access:
      - "Domain Users"
    randomize_timestamps: true

  - name: Engineering
    content_source: Engineering
    full_access:
      - "Domain Admins"
      - "Plant Engineers"
    read_access:
      - "Engineering Staff"
    randomize_timestamps: true

site_name: seneca_falls
```

**Step 4: Create MR share configuration**

Create/update `ansible/inventory/group_vars/mr_hosts.yml`:

```yaml
# File server configuration for ESN-MR-HIST01
smb_shares:
  - name: PlantDocs
    content_source: PlantDocs
    full_access:
      - "Domain Admins"
      - "Plant Managers"
    read_access:
      - "Domain Users"
    randomize_timestamps: true

  - name: Engineering
    content_source: Engineering
    full_access:
      - "Domain Admins"
      - "Plant Engineers"
    read_access:
      - "Engineering Staff"
    randomize_timestamps: true

site_name: mohawk_ridge
```

**Step 5: Commit**

```bash
git add ansible/inventory/group_vars/
git commit -m "feat(ansible): add file share variables for all sites"
```

---

## Task 8: Create File Server Playbook

**Files:**
- Create: `ansible/playbooks/12-file-shares.yml`

**Step 1: Write playbook**

```yaml
---
# 12-file-shares.yml
# Deploy SMB file shares with generated content
#
# Prerequisites:
# - Domain controllers configured
# - Machines joined to domain
# - Generated content in fileshare_generator/output/
#
# Usage:
#   ansible-playbook playbooks/12-file-shares.yml

- name: Deploy Corporate File Shares (ESN-HQ-FS01)
  hosts: ESN-HQ-FS01
  gather_facts: true
  roles:
    - role: file_server
      tags:
        - file_server
        - corporate_shares

- name: Deploy Seneca Falls File Shares (ESN-SF-HIST01)
  hosts: ESN-SF-HIST01
  gather_facts: true
  roles:
    - role: file_server
      tags:
        - file_server
        - plant_shares
        - sf_shares

- name: Deploy Mohawk Ridge File Shares (ESN-MR-HIST01)
  hosts: ESN-MR-HIST01
  gather_facts: true
  roles:
    - role: file_server
      tags:
        - file_server
        - plant_shares
        - mr_shares
```

**Step 2: Lint playbook**

Run: `ansible-lint ansible/playbooks/12-file-shares.yml`
Expected: No errors

**Step 3: Commit**

```bash
git add ansible/playbooks/12-file-shares.yml
git commit -m "feat(ansible): add file shares deployment playbook"
```

---

## Task 9: Update Site Playbook

**Files:**
- Modify: `ansible/site.yml`

**Step 1: Read current site.yml**

Run: `cat ansible/site.yml`

**Step 2: Add file shares phase**

Add after the last playbook import:

```yaml
- name: Phase 12 - File Shares
  import_playbook: playbooks/12-file-shares.yml
```

**Step 3: Commit**

```bash
git add ansible/site.yml
git commit -m "feat(ansible): add file shares phase to site.yml"
```

---

## Task 10: Update CLAUDE.md

**Files:**
- Modify: `CLAUDE.md`

**Step 1: Add fileshare_generator to directory structure**

In the Directory Structure section, add:

```markdown
fileshare_generator/    # Document generation pipeline
├── GENERATE.md         # Claude Code generation instructions
├── loot_map.yml        # Secret placement configuration
├── personas.yml        # Employee personas
├── folder_structure.yml # Directory hierarchy
├── templates/          # Document templates
├── reference/          # Research materials
└── output/             # Generated documents (deploy from here)
```

**Step 2: Add File Share Generation section**

Add new section:

```markdown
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
```

**Step 3: Commit**

```bash
git add CLAUDE.md
git commit -m "docs: add fileshare generator documentation to CLAUDE.md"
```

---

## Summary

After completing all tasks, you will have:

1. **`fileshare_generator/`** directory with:
   - `GENERATE.md` - Instructions for Claude Code document generation
   - `personas.yml` - 15 employee personas (departed, active, vendors)
   - `loot_map.yml` - 30+ loot items mapped to file paths
   - `folder_structure.yml` - Complete directory hierarchy
   - `templates/` - For document templates (initially empty)
   - `reference/` - For research materials (initially empty)
   - `output/` - Where generated docs go (initially empty)

2. **Ansible `file_server` role** that:
   - Creates SMB shares
   - Deploys generated content
   - Randomizes timestamps for realism
   - Sets appropriate (weak) permissions

3. **Playbook `12-file-shares.yml`** targeting:
   - ESN-HQ-FS01 (Corporate, IT, Public shares)
   - ESN-SF-HIST01 (PlantDocs, Engineering shares)
   - ESN-MR-HIST01 (PlantDocs, Engineering shares)

4. **Updated documentation** in CLAUDE.md

Total commits: 10
