# SCRAM File Shares & Document Design

**Project:** SCRAM - Security Cyber Range for Active-directory Mastery
**Date:** 2026-01-15
**Status:** Approved
**Extends:** 2026-01-14-scram-design.md

---

## 1. Overview

This document defines the file share structure, document types, and generation pipeline for creating realistic "lived-in" corporate file shares across the SCRAM environment.

### Design Goals

- **Red team loot hunting** - Documents contain credentials, sensitive data, and breadcrumbs that reward thorough enumeration
- **IR investigation fodder** - Documents tell a story for forensic analysis and incident investigation
- **Realistic chaos** - 10+ years of ungoverned corporate file share mess
- **Industry authenticity** - Corporate docs reflect power grid/utility business; plant docs reflect nuclear/OT operations

### Scale

- Initial deployment: 500-1000 documents
- Pipeline supports on-demand growth
- Distributed across three sites with inconsistent replication

---

## 2. Share Infrastructure

### File Servers

| Server | Location | Share Name | Purpose |
|--------|----------|------------|---------|
| ESN-HQ-FS01 | Albany HQ | `\\ESN-HQ-FS01\Corporate` | Main departmental share |
| ESN-HQ-FS01 | Albany HQ | `\\ESN-HQ-FS01\IT` | IT department (restricted) |
| ESN-HQ-FS01 | Albany HQ | `\\ESN-HQ-FS01\Public` | Company-wide dumping ground |
| ESN-SF-HIST01 | Seneca Falls | `\\ESN-SF-HIST01\PlantDocs` | SF operational documents |
| ESN-SF-HIST01 | Seneca Falls | `\\ESN-SF-HIST01\Engineering` | SF engineering files |
| ESN-MR-HIST01 | Mohawk Ridge | `\\ESN-MR-HIST01\PlantDocs` | MR operational documents |
| ESN-MR-HIST01 | Mohawk Ridge | `\\ESN-MR-HIST01\Engineering` | MR engineering files |

### The Replication Disaster

A "PlantSync" initiative was attempted in 2021 to replicate critical documents between sites. It partially worked, then broke, and was never fixed:

- `\\ESN-HQ-FS01\Corporate\PlantSync_Backup` - Stale copy from 2022
- `\\ESN-SF-HIST01\PlantDocs\HQ_Mirror` - Incomplete sync, some files corrupted
- `\\ESN-MR-HIST01\PlantDocs\SenecaFalls_Copy` - Manual copy someone made "just in case"

This creates duplicate files with different versions, conflicting naming, and breadcrumbs about what someone thought was important enough to copy.

---

## 3. Folder Structure

### Corporate Share (`\\ESN-HQ-FS01\Corporate`)

```
Corporate/
├── HR/
│   ├── Benefits 2024/
│   ├── Benefits 2023/
│   ├── Old Benefits/
│   ├── Onboarding/
│   ├── Terminations/
│   ├── Employee Records/          ← PII goldmine
│   ├── Org Charts/
│   ├── Recruiting/
│   └── Kathy's Folder/            ← Former HR director, never cleaned up
├── Finance/
│   ├── AP/
│   ├── AR/
│   ├── Budgets/
│   │   ├── FY2024/
│   │   ├── FY2023/
│   │   ├── FY2022 FINAL/
│   │   ├── FY2022 FINAL (2)/
│   │   └── FY2022 FINAL USE THIS ONE/
│   ├── Audits/
│   ├── Vendor Contracts/          ← Third-party info
│   └── Credit Card Receipts/
├── Legal/
│   ├── Contracts/
│   ├── NRC Correspondence/        ← Regulatory letters
│   ├── Litigation Hold - DO NOT DELETE/
│   └── M&A/
│       └── Project Lighthouse/    ← Acquisition docs
├── Engineering/
│   ├── Grid Operations/
│   ├── Transmission Planning/
│   ├── Substation Docs/
│   └── SCADA_OLD - DONT USE/      ← Legacy OT docs that shouldn't be here
├── Executive/
│   ├── Board Meetings/
│   ├── Strategic Planning/
│   └── Misc/
├── Shared/
│   ├── Templates/
│   ├── Company Photos/
│   ├── Holiday Party 2023/
│   └── New Folder (3)/            ← The classic
└── PlantSync_Backup/              ← The failed sync
```

### Seneca Falls Plant (`\\ESN-SF-HIST01\PlantDocs`)

```
PlantDocs/
├── Control Room/
│   ├── Shift Logs/
│   ├── Procedures/
│   │   ├── Normal Operations/
│   │   ├── Emergency/
│   │   ├── Annunciator Response/
│   │   └── OLD PROCEDURES - DO NOT USE/
│   ├── Operator Rounds/
│   └── Turnover Sheets/
├── Maintenance/
│   ├── Work Orders/
│   ├── PM Schedules/
│   ├── Valve Lineups/
│   ├── Contractor Docs/           ← Vendor credentials sometimes here
│   └── Outage 2024/
│       ├── Schedule/
│       ├── Contracts/
│       └── Contractor Badges/     ← Badge photos, access info
├── Health Physics/
│   ├── Dosimetry/
│   ├── Contamination Surveys/
│   ├── RWP/                       ← Radiation work permits
│   └── Source Inventory/
├── Chemistry/
│   ├── Lab Results/
│   ├── Water Treatment/
│   └── Sample Schedules/
├── Training/
│   ├── Lesson Plans/
│   ├── Simulator Scenarios/
│   ├── Operator Quals/
│   └── NRC Exam Prep/             ← Sensitive - exam materials
├── Emergency Response/
│   ├── ERO Roster/                ← Contact info, roles
│   ├── Drill Reports/
│   └── FEMA Correspondence/
├── Security/
│   ├── Access Lists/              ← Who can go where
│   ├── Badge Requests/
│   ├── Vehicle Permits/
│   └── FFD/                       ← Fitness for duty records
├── HQ_Mirror/                     ← Broken sync from corporate
│   └── (partial, outdated files)
└── Mike_Retirement_Backup/        ← 30-year plant engineer's files
```

### Mohawk Ridge Plant (`\\ESN-MR-HIST01\PlantDocs`)

Same structure as Seneca Falls with different chaos artifacts:
- `SenecaFalls_Copy/` - Someone's manual backup
- `Licensing_Project_2019/` - Abandoned license renewal docs
- `Temp/` - Full of files from 2017

---

## 4. Document Types & Sensitive Loot

### Credentials (Red Team Gold)

| Document | Location | What's Hidden |
|----------|----------|---------------|
| `IT_Asset_Inventory.xlsx` | `Corporate/IT/` | Service account passwords in "Notes" column |
| `Vendor_Access_Procedures.docx` | `Corporate/IT/` | Default passwords for vendor accounts |
| `SCADA_Upgrade_Notes.txt` | `Engineering/SCADA_OLD/` | Historian SA password |
| `Contractor_Onboarding.xlsx` | `PlantDocs/Maintenance/Contractor Docs/` | Temp passwords that were never changed |
| `Backup_Script.ps1` | `IT/Scripts/` | Hardcoded credentials for backup service |
| `KeePass_Export_DONT_DELETE.csv` | `Kathy's Folder/` | Password export from departed employee |
| `VPN_Setup_Instructions.docx` | `Corporate/IT/Remote Access/` | VPN credentials "for reference" |
| `ERO_Roster_2024.xlsx` | `PlantDocs/Emergency Response/` | Cell phones, some have password hints in notes |
| `PI_Historian_Config.docx` | `Engineering/OT_Integration/` | OPC server credentials |
| `ServiceAccounts.xlsx` | `IT/AD Administration/Old/` | "Temporary" tracking sheet with plaintext passwords |

### Network Intelligence

| Document | Location | Value |
|----------|----------|-------|
| `Network_Diagram_2023.vsdx` | `Corporate/IT/Infrastructure/` | Full network topology |
| `Firewall_Rules_Export.xlsx` | `IT/Security/` | What's allowed between zones |
| `IP_Allocation.xlsx` | `IT/Infrastructure/` | Every system's IP and purpose |
| `DR_Runbook.docx` | `IT/Disaster Recovery/` | Recovery procedures, system relationships |
| `OT_Network_Segmentation.pdf` | `Engineering/SCADA_OLD/` | IT/OT boundary documentation |
| `VendorVPN_Connections.xlsx` | `IT/Remote Access/` | Third-party access paths |

### Business Intelligence

| Document | Location | Contents |
|----------|----------|----------|
| `Employee_Master_List.xlsx` | `HR/Employee Records/` | SSNs, DOBs, addresses, emergency contacts |
| `Salary_Bands_2024.xlsx` | `HR/Compensation/` | Everyone's pay grades |
| `Project_Lighthouse_Summary.pptx` | `Legal/M&A/Project Lighthouse/` | Acquisition target details, deal terms |
| `Board_Deck_Q4_2024.pptx` | `Executive/Board Meetings/` | Financial performance, strategic plans |
| `Grid_Reliability_Report.docx` | `Engineering/Grid Operations/` | Infrastructure vulnerabilities |
| `NRC_Inspection_Findings.pdf` | `Legal/NRC Correspondence/` | Regulatory violations, remediation status |
| `Union_Negotiation_Notes.docx` | `HR/Labor Relations/` | Management strategy, bottom lines |
| `Security_Clearance_Tracker.xlsx` | `PlantDocs/Security/` | Who has what clearance level |
| `Outage_Cost_Estimates.xlsx` | `PlantDocs/Maintenance/Outage 2024/` | Budget details, contractor rates |

### IR Investigation Documents

| Document | Location | IR Value |
|----------|----------|----------|
| `Phishing_Report_Oct2024.msg` | `IT/Security/Incidents/` | Previous security incident details |
| `Suspicious_Login_Alert.pdf` | `IT/Security/` | Shows what they've detected before |
| `Password_Reset_Requests.xlsx` | `IT/Helpdesk/` | Patterns of account compromise |
| `VPN_Usage_Audit.xlsx` | `IT/Remote Access/` | Who connects from where |
| `Terminated_Employees_2024.xlsx` | `HR/Terminations/` | Disgruntled insider possibilities |
| `Vendor_Access_Log.xlsx` | `Corporate/IT/` | Third-party access timeline |
| `IT_Change_Log.docx` | `IT/Change Management/` | What changed when |
| `Security_Awareness_Failures.xlsx` | `IT/Security/Training/` | Who failed phishing tests |

---

## 5. Everyday Documents (The Haystack)

### Corporate Mundane

| Type | Examples | Volume |
|------|----------|--------|
| Meeting notes | `Staff_Meeting_2024-03-12.docx`, `Project_Kickoff_Notes.docx` | ~80 files |
| Email exports | `RE_RE_FW_Budget_Question.msg`, `Lunch_Order_Friday.msg` | ~50 files |
| Draft documents | `Annual_Report_DRAFT_v3.docx`, `Press_Release_DRAFT.docx` | ~40 files |
| Presentations | `Safety_Stand_Down_2024.pptx`, `New_Employee_Orientation.pptx` | ~30 files |
| Policies | `Travel_Policy.pdf`, `Remote_Work_Guidelines.docx` | ~25 files |
| Random personal | `Vacation_Photos/`, `Recipes.docx`, `Fantasy_Football.xlsx` | ~20 files |
| Blank/corrupt | `Document1.docx` (empty), `~$Budget.xlsx` (temp file) | ~15 files |

### Plant Operations Mundane

| Type | Examples | Volume |
|------|----------|--------|
| Shift logs | `Shift_Log_2024-11-15_Day.docx` (hundreds of these) | ~100 files |
| Procedures | `SOP-4.2.1_Valve_Lineup.docx`, `ARP-A1-2_High_Level_Alarm.docx` | ~60 files |
| Training records | `Operator_Requal_Smith_J.pdf`, `Simulator_Eval_2024Q3.docx` | ~40 files |
| Work orders | `WO-2024-4521_Pump_Repair.pdf` | ~50 files |
| Vendor manuals | `Flowserve_Pump_Manual.pdf`, `ABB_DCS_Reference.pdf` | ~20 files |
| Safety docs | `JSA_Scaffold_Work.docx`, `LOTO_Procedure_Turbine.docx` | ~30 files |

### Chaos Artifacts

- `Copy of Copy of Budget.xlsx`
- `OLD - DO NOT USE/` folders everywhere
- `Thumbs.db`, `.DS_Store` files
- `~$` temp files left behind
- Files with dates in names: `Report_FINAL_2024-01-15_v2_UPDATED.docx`

---

## 6. Generation Pipeline

### Claude Code Orchestration Model

```
┌─────────────────────────────────────────────────────────────────┐
│              Claude Code Orchestrated Generation                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Main Session (Coordinator)                                      │
│  ├── Loads GENERATE.md context                                  │
│  ├── Creates TodoWrite checklist from loot_map.yml              │
│  ├── Dispatches parallel subagents per department/category      │
│  └── Tracks completion, handles failures                        │
│                                                                  │
│  Subagent: Corporate HR          ┐                              │
│  Subagent: Corporate Finance     │                              │
│  Subagent: Corporate IT          ├── Run in parallel (haiku)   │
│  Subagent: Seneca Falls Ops      │                              │
│  Subagent: Mohawk Ridge Ops      │                              │
│  Subagent: Loot Injection        ┘                              │
│                                                                  │
│  Final Pass: Chaos Agent                                        │
│  └── Duplicates, renames, corrupts, scatters                    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### Directory Structure

```
scram/
└── fileshare_generator/
    ├── GENERATE.md          # Claude Code instructions
    ├── loot_map.yml         # Secret placement map
    ├── personas.yml         # Consistent fake employees
    ├── templates/           # Base Office documents
    ├── reference/           # Downloaded real examples
    └── output/              # Generated docs before deployment
        ├── corporate/
        ├── seneca_falls/
        └── mohawk_ridge/
```

### Configuration Files

#### `loot_map.yml`

```yaml
credentials:
  - file: "Corporate/IT/AD Administration/Old/ServiceAccounts.xlsx"
    secret_type: password_list
    accounts:
      - {name: svc_backup, pass: "Backup2023!", desc: "Backup service"}
      - {name: svc_scada, pass: "Nuclear123!", desc: "SCADA integration"}

  - file: "PlantDocs/Maintenance/Contractor Docs/Vendor_Access.docx"
    secret_type: embedded_creds
    content_hint: "Contains Flowserve support credentials in appendix"

network_intel:
  - file: "Corporate/IT/Infrastructure/Network_Diagram_2023.vsdx"
    content_hint: "Full topology with IPs, VLANs, firewall zones"

business_intel:
  - file: "HR/Employee Records/Employee_Master_List.xlsx"
    content_hint: "SSNs, DOBs, addresses for all employees"
```

#### `personas.yml`

```yaml
employees:
  - name: "Michael Chen"
    title: "Senior Plant Engineer"
    department: "Seneca Falls Engineering"
    years: 28
    retired: true
    folder: "Mike_Retirement_Backup"

  - name: "Katherine Walsh"
    title: "HR Director"
    department: "Corporate HR"
    years: 15
    terminated: 2023
    folder: "Kathy's Folder"
    left_behind: ["KeePass_Export_DONT_DELETE.csv"]

  - name: "Robert Martinez"
    title: "IT Security Analyst"
    department: "Corporate IT"
    years: 5
    active: true
    creates: ["Phishing_Report_Oct2024.msg", "Security_Awareness_Failures.xlsx"]
```

#### `GENERATE.md`

```markdown
# ESN File Share Generation

## Context
Empire State Nuclear (ESN) is a fictional nuclear utility operating two plants
in upstate New York. The corporate headquarters in Albany handles grid operations,
regulatory compliance, and business functions. Plant sites at Seneca Falls and
Mohawk Ridge handle nuclear operations.

## Running Generation

1. Load this file and loot_map.yml
2. Create TodoWrite items for each department/category
3. Use superpowers:dispatching-parallel-agents for department batches
4. Each subagent uses haiku model, writes files directly
5. Mark todos complete as each batch finishes
6. Run chaos pass at end

## Document Style Guide

- Use realistic typos occasionally
- Date formats inconsistent (MM/DD vs DD/MM vs YYYY-MM-DD)
- Mix of formal and informal tone
- Reference real nuclear industry terms (NRC, INPO, NERC, etc.)
- Some files have tracked changes left on
- Email chains should reference other documents in the share
```

---

## 7. Web Research Sources

### Real Document Sources for Reference

| Source | URL Pattern | What to Grab |
|--------|-------------|--------------|
| NRC ADAMS | `nrc.gov/reading-rm/adams.html` | Inspection reports, license amendments, event reports |
| NRC FOIA | `nrc.gov/reading-rm/foia` | Released internal communications, procedures |
| Utility 10-K Filings | SEC EDGAR | Annual reports, risk disclosures, org structures |
| NERC Standards | `nerc.com/pa/Stand` | Grid reliability procedures, compliance templates |
| OSHA Nuclear | `osha.gov` | Safety procedures, incident reports |
| INL/DOE Public | `inl.gov`, `energy.gov` | Technical procedures, research docs |
| Nuclear Industry Job Posts | LinkedIn, Indeed | Real job titles, department names, responsibilities |
| Sample SOPs | Industry blogs, Scribd | Procedure formatting, terminology |

### Research Tasks

Before generation, run research subagents to gather:

```yaml
research_tasks:
  - topic: "NRC inspection report format"
    search: "NRC inspection report filetype:pdf site:nrc.gov"
    extract: "Document structure, terminology, finding categories"

  - topic: "Nuclear plant shift log format"
    search: "control room shift log nuclear plant"
    extract: "Log entry patterns, abbreviations, typical events"

  - topic: "Utility org chart"
    search: "electric utility organization chart nuclear"
    extract: "Department names, reporting structures, titles"

  - topic: "NERC compliance documentation"
    search: "NERC CIP compliance documentation template"
    extract: "Compliance report format, evidence types"

  - topic: "OT historian data"
    search: "PI historian OSIsoft data export example"
    extract: "Tag naming, data formats, typical process values"
```

---

## 8. Ansible Deployment

### Deployment Flow

```
fileshare_generator/output/     Ansible file_server role
├── corporate/            ───►  ESN-HQ-FS01
├── seneca_falls/         ───►  ESN-SF-HIST01
└── mohawk_ridge/         ───►  ESN-MR-HIST01
```

### Ansible Role: `file_server`

```yaml
# roles/file_server/tasks/main.yml
---
- name: Create SMB shares
  win_share:
    name: "{{ item.name }}"
    path: "{{ item.path }}"
    full: "Domain Users"
  loop: "{{ smb_shares }}"

- name: Copy generated documents
  win_copy:
    src: "{{ fileshare_output }}/{{ inventory_hostname_short | lower }}/"
    dest: "{{ item.path }}"
  loop: "{{ smb_shares }}"

- name: Randomize file timestamps (chaos)
  win_shell: |
    Get-ChildItem -Recurse "{{ item.path }}" | ForEach-Object {
      $days = Get-Random -Minimum 30 -Maximum 1800
      $_.LastWriteTime = (Get-Date).AddDays(-$days)
    }
  loop: "{{ smb_shares }}"

- name: Set weak share permissions (vulnerable by design)
  win_acl:
    path: "{{ item.path }}"
    user: "Everyone"
    rights: Read
    type: Allow
  loop: "{{ share_public_paths }}"
```

### Share Variables

```yaml
# group_vars/hq_servers.yml
smb_shares:
  - name: Corporate
    path: C:\Shares\Corporate
  - name: IT
    path: C:\Shares\IT
  - name: Public
    path: C:\Shares\Public

# group_vars/sf_hosts.yml
smb_shares:
  - name: PlantDocs
    path: C:\Shares\PlantDocs
  - name: Engineering
    path: C:\Shares\Engineering

# group_vars/mr_hosts.yml
smb_shares:
  - name: PlantDocs
    path: C:\Shares\PlantDocs
  - name: Engineering
    path: C:\Shares\Engineering
```

---

## 9. Next Steps

1. Create `fileshare_generator/` directory structure
2. Write initial `GENERATE.md`, `loot_map.yml`, `personas.yml`
3. Run web research to gather reference documents
4. Create base templates for common document types
5. Test generation pipeline with small batch
6. Full generation run
7. Integrate with Ansible `file_server` role
