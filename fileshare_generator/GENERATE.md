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

## Document Generation Tooling

### Setup (one-time)

```bash
pip install python-docx openpyxl python-pptx
apt install pandoc  # Already installed on most systems
```

### Using docgen.py

The `docgen.py` module provides helper functions for creating real Office documents:

```python
from docgen import create_docx, create_xlsx, create_pptx, create_pdf, create_email_txt, create_csv, create_text

# Word document
create_docx(
    "output/corporate/Corporate/HR/Onboarding/Welcome_Letter.docx",
    title="Welcome to Empire State Nuclear",
    content="Dear New Employee,\n\nWelcome to the ESN family...",
    author="Jennifer Adams",
    created_date="2024-01-15"
)

# Excel spreadsheet
create_xlsx(
    "output/corporate/Corporate/IT/AD Administration/Old/ServiceAccounts.xlsx",
    sheets_data=[{
        "name": "Service Accounts",
        "headers": ["Account", "Password", "Description", "Owner"],
        "rows": [
            ["svc_backup", "Backup2023!", "Veeam backup service", "IT"],
            ["svc_sql", "SQLServer2019!", "SQL Server service", "DBA"],
        ]
    }],
    author="David Thompson"
)

# PowerPoint presentation
create_pptx(
    "output/corporate/Corporate/Executive/Board Meetings/Board_Deck_Q4_2024.pptx",
    slides_data=[
        {"title": "Q4 2024 Results", "layout": "title"},
        {"title": "Financial Highlights", "content": ["Revenue: $2.1B", "EBITDA: $450M", "Net Income: $180M"]},
        {"title": "Operational Excellence", "content": ["Capacity factor: 92%", "Zero safety incidents", "NRC rating: Excellent"]},
    ],
    author="Lisa Anderson"
)

# PDF from Markdown
create_pdf(
    "output/corporate/Corporate/Legal/NRC Correspondence/NRC_Inspection_Findings.pdf",
    markdown_content="# NRC Inspection Report\n\n## Findings\n\n1. Minor documentation gap...",
    title="NRC Inspection Report - Seneca Falls 2024"
)

# Email as .msg (text with headers)
create_email_txt(
    "output/corporate/Corporate/IT/Security/Incidents/Phishing_Report_Oct2024.msg",
    from_addr="rmartinez@esn.local",
    to_addr="security-team@esn.local",
    subject="RE: Phishing Campaign Analysis - October 2024",
    body="Team,\n\nAttached is the analysis of last month's phishing attempts...",
    date="2024-10-28"
)

# CSV file
create_csv(
    "output/corporate/Corporate/HR/Kathy's Folder/KeePass_Export_DONT_DELETE.csv",
    headers=["Title", "Username", "Password", "URL", "Notes"],
    rows=[
        ["CEO Portal", "ceo_admin", "Executive2024!", "https://portal.esn.local", ""],
        ["Board Portal", "board_access", "BoardRoom99", "https://board.esn.local", ""],
    ]
)

# Plain text / PowerShell
create_text(
    "output/corporate/Corporate/IT/Scripts/Backup_Script.ps1",
    content='# Backup script\n$cred = New-Object PSCredential("ESN\\svc_backup", ...)'
)
```

### Format Guidelines

| Extension | Function | Best For |
|-----------|----------|----------|
| .docx | `create_docx()` | Procedures, reports, memos, letters |
| .xlsx | `create_xlsx()` | Rosters, inventories, budgets, password lists |
| .pptx | `create_pptx()` | Board decks, presentations, training materials |
| .pdf | `create_pdf()` | Official documents, NRC correspondence, policies |
| .msg | `create_email_txt()` | Email artifacts (text with RFC 2822 headers) |
| .csv | `create_csv()` | Data exports, KeePass dumps |
| .txt/.ps1 | `create_text()` | Scripts, notes, config files |

### Metadata for Realism

All functions support `author` and `created_date` parameters:
- Set `author` from `personas.yml` for attribution
- Set `created_date` (ISO format) for realistic timestamps
- Ansible will further randomize timestamps during deployment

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
