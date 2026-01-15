# OT Network Simulation Expansion Design

**Project:** SCRAM - OT Network Expansion
**Date:** 2026-01-15
**Status:** Approved

---

## 1. Overview

Expand SCRAM's OT networks with functional PLC simulation and HMI systems to enable purple team training with real industrial protocols, comprehensive detection, and scripted attack scenarios.

### Goals

- **Training realism** - Students see real Modbus TCP traffic, attack it, and see alerts in Wazuh
- **Detection engineering** - Generate specific ICS security events for writing detection rules
- **Red team scenarios** - Enable IT-to-OT pivot attacks with actual OT exploitation

### Technology Choices

| Component | Selection | Rationale |
|-----------|-----------|-----------|
| PLC Simulation | OpenPLC | Open-source, Modbus TCP/DNP3, web-based ladder logic editor, common in ICS training |
| HMI | FUXA | Modern Node.js HMI, drag-and-drop editor, looks like real industrial HMIs |
| Network Monitor | Zeek + ICS plugins | Protocol-aware analysis, integrates with Wazuh |
| Attack Scripts | Python (pymodbus) | Integrates with existing attack-sim framework |

---

## 2. Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         Seneca Falls (10.10.20.0/24)                     │
│  ┌─────────────┐   ┌─────────────┐   ┌─────────────┐                    │
│  │ ESN-SF-PLC01│   │ ESN-SF-PLC02│   │ ESN-SF-HMI02│                    │
│  │ OpenPLC     │   │ OpenPLC     │   │ FUXA HMI    │                    │
│  │ Cooling Sys │   │ Turbine Aux │   │ (both PLCs) │                    │
│  │ Modbus:502  │   │ Modbus:502  │   │ Web:1881    │                    │
│  └─────────────┘   └─────────────┘   └─────────────┘                    │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────┐
│                         Mohawk Ridge (10.10.30.0/24)                     │
│  ┌─────────────┐   ┌─────────────┐                                      │
│  │ ESN-MR-PLC01│   │ ESN-MR-HMI02│                                      │
│  │ OpenPLC     │   │ FUXA HMI    │                                      │
│  │ Rad Monitor │   │ (rad mon)   │                                      │
│  │ Modbus:502  │   │ Web:1881    │                                      │
│  └─────────────┘   └─────────────┘                                      │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────┐
│                         Defense (10.10.50.0/24)                          │
│  ┌───────────────────────────────────────┐                              │
│  │ ESN-DEF-SIEM01 (existing)             │                              │
│  │ + Zeek with ICS plugins               │                              │
│  │ + Wazuh rules for Modbus/OT events    │                              │
│  │ + Traffic mirror from OT networks     │                              │
│  └───────────────────────────────────────┘                              │
└─────────────────────────────────────────────────────────────────────────┘
```

### New VMs

| VM | Site | Purpose | OS | IP |
|----|------|---------|----|----|
| ESN-SF-PLC01 | Seneca Falls | Cooling water PLC | Rocky Linux 9 | 10.10.20.61 |
| ESN-SF-PLC02 | Seneca Falls | Turbine aux PLC | Rocky Linux 9 | 10.10.20.62 |
| ESN-SF-HMI02 | Seneca Falls | FUXA HMI | Rocky Linux 9 | 10.10.20.63 |
| ESN-MR-PLC01 | Mohawk Ridge | Radiation monitor PLC | Rocky Linux 9 | 10.10.30.61 |
| ESN-MR-HMI02 | Mohawk Ridge | FUXA HMI | Rocky Linux 9 | 10.10.30.62 |

---

## 3. Process Simulations

### Seneca Falls - Cooling Water System (ESN-SF-PLC01)

Simulates primary cooling loop for the turbine condenser.

| Register | Type | Description | Normal Range |
|----------|------|-------------|--------------|
| 0-1 | Holding | Inlet temperature (°F) | 55-75 |
| 2-3 | Holding | Outlet temperature (°F) | 85-105 |
| 4-5 | Holding | Flow rate (GPM) | 8000-12000 |
| 6-7 | Holding | Pump 1 speed (%) | 0-100 |
| 8-9 | Holding | Pump 2 speed (%) | 0-100 |
| 0 | Coil | Pump 1 run | ON/OFF |
| 1 | Coil | Pump 2 run | ON/OFF |
| 2 | Coil | Inlet valve | OPEN/CLOSE |
| 3 | Coil | Outlet valve | OPEN/CLOSE |

**Attack scenarios:** Stop pumps → temperature rises → alarm. Close valves → flow drops → trip condition.

### Seneca Falls - Turbine Auxiliaries (ESN-SF-PLC02)

Monitors turbine bearing health and lube oil system.

| Register | Type | Description | Normal Range |
|----------|------|-------------|--------------|
| 0-1 | Holding | Bearing 1 temp (°F) | 140-180 |
| 2-3 | Holding | Bearing 2 temp (°F) | 140-180 |
| 4-5 | Holding | Lube oil pressure (PSI) | 25-35 |
| 6-7 | Holding | Lube oil temp (°F) | 110-130 |
| 8-9 | Holding | Turbine speed (RPM) | 1800 |
| 0 | Coil | Lube oil pump | ON/OFF |
| 1 | Coil | Backup pump | ON/OFF |
| 2 | Coil | Trip signal | NORMAL/TRIP |

**Attack scenarios:** Manipulate bearing temps → false alarm or masked real alarm. Kill lube pump → turbine damage scenario.

### Mohawk Ridge - Radiation Monitoring (ESN-MR-PLC01)

Area radiation monitors for fuel handling building.

| Register | Type | Description | Normal Range |
|----------|------|-------------|--------------|
| 0-1 | Holding | Area monitor 1 (mR/hr) | 0.1-2.0 |
| 2-3 | Holding | Area monitor 2 (mR/hr) | 0.1-2.0 |
| 4-5 | Holding | Stack monitor (mR/hr) | 0.01-0.5 |
| 6-7 | Holding | Effluent rate (CFM) | 1000-2000 |
| 0 | Coil | Area 1 alarm | NORMAL/ALARM |
| 1 | Coil | Area 2 alarm | NORMAL/ALARM |
| 2 | Coil | Stack high alarm | NORMAL/ALARM |
| 3 | Coil | Evac signal | OFF/ON |

**Attack scenarios:** Suppress alarms while raising readings → masked contamination. Trigger false evacuation → operational disruption.

---

## 4. Software Stack

### PLC VMs

| Component | Details |
|-----------|---------|
| OS | Rocky Linux 9 |
| Flavor | small (2 vCPU, 4GB RAM) |
| OpenPLC | Runtime v3, installed from source |
| Protocol | Modbus TCP on port 502 |
| Wazuh Agent | Yes - file integrity, auth logs |

OpenPLC runs a background simulation loop that:
- Updates sensor values with realistic drift and noise
- Responds to coil writes (pump start/stop, valve open/close)
- Calculates consequences (temperature rises when pumps stop, etc.)

### HMI VMs

| Component | Details |
|-----------|---------|
| OS | Rocky Linux 9 |
| Flavor | small (2 vCPU, 4GB RAM) |
| FUXA | Latest from npm, systemd service |
| Web UI | Port 1881 (HTTP) |
| Wazuh Agent | Yes - tracks login, config changes |

FUXA provides:
- Real-time mimic displays for each process
- Trend charts for historical values
- Alarm management panel
- Operator login (generates auth events)

---

## 5. Detection Stack

### Zeek ICS Integration (ESN-DEF-SIEM01)

| Component | Purpose |
|-----------|---------|
| Zeek 6.x | Network security monitor |
| zeek-plugin-modbus | Parse Modbus TCP traffic |
| zeek-plugin-dnp3 | Future DNP3 support |
| Corelight ICS scripts | Community detection scripts |

### Traffic Mirroring

OpenStack port mirroring from OT networks to defense network:
```
scram-sf-net (10.10.20.0/24) ──mirror──► ESN-DEF-SIEM01 (eth1)
scram-mr-net (10.10.30.0/24) ──mirror──► ESN-DEF-SIEM01 (eth1)
```

### Zeek Logs Generated

| Log | Content |
|-----|---------|
| modbus.log | All Modbus transactions (reads, writes, function codes) |
| conn.log | Connection metadata (who talked to PLCs, duration) |
| notice.log | Anomaly alerts (unauthorized function codes, etc.) |

### Wazuh Rules for OT Events

| Rule ID | Trigger | Severity |
|---------|---------|----------|
| 100100 | Modbus write to coil (any) | Low |
| 100101 | Modbus write from non-HMI IP | High |
| 100102 | Modbus function code 5 (force single coil) | Medium |
| 100103 | Modbus function code 15 (force multiple coils) | High |
| 100104 | PLC connection from red team network | Critical |
| 100105 | Multiple failed Modbus requests | Medium |
| 100106 | HMI login failure | Medium |
| 100107 | HMI config file modified | High |

---

## 6. Attack Simulation Integration

### New Atomic Attacks

| Script | Technique | Description |
|--------|-----------|-------------|
| `modbus_enum.py` | T0802 | Scan for Modbus devices, enumerate unit IDs |
| `modbus_read.py` | T0801 | Read holding registers and coils from PLCs |
| `modbus_write.py` | T0855 | Write to coils/registers (stop pump, change setpoint) |
| `plc_scan.py` | T0846 | Nmap-based PLC discovery on OT networks |
| `hmi_bruteforce.py` | T1110 | Attempt default credentials on FUXA login |

### New Kill Chain: OT Sabotage

```
Phase 1: Reconnaissance
  └─► Scan OT network for Modbus devices
  └─► Enumerate PLC registers and coils
  └─► Identify HMI web interface

Phase 2: Access
  └─► Attempt HMI default credentials
  └─► Or pivot from compromised IT host (via trust)

Phase 3: Impact
  └─► Read current process values
  └─► Write malicious coil values (stop cooling pump)
  └─► Observe HMI alarm response

Phase 4: Persistence (Hard mode only)
  └─► Modify PLC logic via OpenPLC web interface
  └─► Create backdoor HMI account
```

### Answer Key Example

```yaml
scenario: ot_sabotage
difficulty: medium
duration: 25min
expected_events:
  - source: zeek
    log: modbus.log
    pattern: "function=read_holding_registers"
    count: ">10"
  - source: zeek
    log: notice.log
    pattern: "Modbus write from unexpected source"
  - source: wazuh
    rule_id: 100101
    description: "Modbus write from non-HMI IP"
  - source: wazuh
    rule_id: 100104
    description: "PLC connection from red team network"
sample_queries:
  - name: "Find all Modbus writes"
    query: "data.zeek.function:write*"
  - name: "PLC connections from RT network"
    query: "src_ip:10.10.99.* AND dst_port:502"
```

---

## 7. Implementation

### New Ansible Roles

| Role | Purpose |
|------|---------|
| `openplc/` | Install OpenPLC runtime, deploy ladder logic, configure Modbus |
| `fuxa/` | Install Node.js, FUXA, deploy HMI project files |
| `zeek_ics/` | Install Zeek with ICS plugins, configure traffic capture |
| `ot_simulation/` | Deploy process simulation scripts, systemd services |

### New Playbook: 13-ot-simulation.yml

```yaml
- hosts: ot_plcs
  roles:
    - openplc
    - ot_simulation
    - wazuh_agent

- hosts: ot_hmis
  roles:
    - fuxa
    - wazuh_agent

- hosts: ESN-DEF-SIEM01
  roles:
    - zeek_ics
```

### OpenTofu Changes

- Add 5 new VM resources in `opentofu/instances/seneca-falls.tf` and `mohawk-ridge.tf`
- Add port mirror configuration for OT network traffic
- Add new cloud-init script `rocky-openplc.yaml`

### New Attack-Sim Files

- `atomic-attacks/modbus_enum.py`
- `atomic-attacks/modbus_read.py`
- `atomic-attacks/modbus_write.py`
- `atomic-attacks/plc_scan.py`
- `atomic-attacks/hmi_bruteforce.py`
- `killchains/ot_sabotage.py`

### Inventory Groups

```yaml
ot_plcs:
  hosts:
    ESN-SF-PLC01:
    ESN-SF-PLC02:
    ESN-MR-PLC01:

ot_hmis:
  hosts:
    ESN-SF-HMI02:
    ESN-MR-HMI02:
```

---

## 8. Dependencies

- OpenPLC Runtime v3: https://github.com/thiagoralves/OpenPLC_v3
- FUXA: https://github.com/frangoteam/FUXA
- Zeek: https://zeek.org/
- zeek-plugin-modbus: https://github.com/zeek/zeek
- pymodbus: https://github.com/pymodbus-dev/pymodbus (for attack scripts)
