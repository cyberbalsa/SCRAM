# opentofu/outputs.tf
# Output definitions for Ansible inventory generation

# =============================================================================
# Corporate HQ Hosts (esn.local) - 10.10.10.0/24
# =============================================================================

output "hq_hosts" {
  description = "Corporate HQ hosts"
  value = {
    domain_controllers = {
      "ESN-HQ-DC01" = {
        internal_ip = "10.10.10.11"
        floating_ip = openstack_networking_floatingip_v2.hq_dc01.address
        role        = "primary_dc"
      }
      "ESN-HQ-DC02" = {
        internal_ip = "10.10.10.12"
        floating_ip = openstack_networking_floatingip_v2.hq_dc02.address
        role        = "secondary_dc"
      }
    }
    servers = {
      "ESN-HQ-FS01" = {
        internal_ip = "10.10.10.21"
        floating_ip = openstack_networking_floatingip_v2.hq_fs01.address
        role        = "fileserver"
      }
      "ESN-HQ-EX01" = {
        internal_ip = "10.10.10.22"
        floating_ip = openstack_networking_floatingip_v2.hq_ex01.address
        role        = "mailserver"
      }
    }
    workstations = {
      "ESN-HQ-WS01" = {
        internal_ip = "10.10.10.51"
        floating_ip = openstack_networking_floatingip_v2.hq_ws01.address
        role        = "workstation"
      }
      "ESN-HQ-JMP01" = {
        internal_ip = "10.10.10.52"
        floating_ip = openstack_networking_floatingip_v2.hq_jmp01.address
        role        = "jumpbox"
      }
    }
    ir_workstations = {
      for idx, instance in openstack_compute_instance_v2.hq_ir : instance.name => {
        internal_ip = format("10.10.10.%d", 101 + idx)
        floating_ip = openstack_networking_floatingip_v2.hq_ir[idx].address
        role        = "ir_workstation"
      }
    }
  }
}

# =============================================================================
# Seneca Falls Plant Hosts (sf.esn.local) - 10.10.20.0/24
# =============================================================================

output "sf_hosts" {
  description = "Seneca Falls plant hosts"
  value = {
    domain_controllers = {
      "ESN-SF-DC01" = {
        internal_ip = "10.10.20.11"
        floating_ip = openstack_networking_floatingip_v2.sf_dc01.address
        role        = "plant_dc"
      }
    }
    servers = {
      "ESN-SF-HIST01" = {
        internal_ip = "10.10.20.21"
        floating_ip = openstack_networking_floatingip_v2.sf_hist01.address
        role        = "historian"
      }
      "ESN-SF-SEC01" = {
        internal_ip = "10.10.20.22"
        floating_ip = openstack_networking_floatingip_v2.sf_sec01.address
        role        = "security"
      }
    }
    workstations = {
      "ESN-SF-EWS01" = {
        internal_ip = "10.10.20.51"
        floating_ip = openstack_networking_floatingip_v2.sf_ews01.address
        role        = "engineering_workstation"
      }
      "ESN-SF-HMI01" = {
        internal_ip = "10.10.20.52"
        floating_ip = openstack_networking_floatingip_v2.sf_hmi01.address
        role        = "hmi"
      }
      "ESN-SF-OPS01" = {
        internal_ip = "10.10.20.53"
        floating_ip = openstack_networking_floatingip_v2.sf_ops01.address
        role        = "operator_console"
      }
    }
  }
}

# =============================================================================
# Mohawk Ridge Plant Hosts (mr.esn.local) - 10.10.30.0/24
# =============================================================================

output "mr_hosts" {
  description = "Mohawk Ridge plant hosts"
  value = {
    domain_controllers = {
      "ESN-MR-DC01" = {
        internal_ip = "10.10.30.11"
        floating_ip = openstack_networking_floatingip_v2.mr_dc01.address
        role        = "plant_dc"
      }
    }
    servers = {
      "ESN-MR-HIST01" = {
        internal_ip = "10.10.30.21"
        floating_ip = openstack_networking_floatingip_v2.mr_hist01.address
        role        = "historian"
      }
      "ESN-MR-SEC01" = {
        internal_ip = "10.10.30.22"
        floating_ip = openstack_networking_floatingip_v2.mr_sec01.address
        role        = "security"
      }
    }
    workstations = {
      "ESN-MR-EWS01" = {
        internal_ip = "10.10.30.51"
        floating_ip = openstack_networking_floatingip_v2.mr_ews01.address
        role        = "engineering_workstation"
      }
      "ESN-MR-HMI01" = {
        internal_ip = "10.10.30.52"
        floating_ip = openstack_networking_floatingip_v2.mr_hmi01.address
        role        = "hmi"
      }
      "ESN-MR-OPS01" = {
        internal_ip = "10.10.30.53"
        floating_ip = openstack_networking_floatingip_v2.mr_ops01.address
        role        = "operator_console"
      }
    }
  }
}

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

# =============================================================================
# Defense Stack Hosts - 10.10.50.0/24
# =============================================================================

output "defense_hosts" {
  description = "Defense stack hosts (SIEM, DFIR, Admin)"
  value = {
    "ESN-DEF-SIEM01" = {
      internal_ip = "10.10.50.21"
      floating_ip = openstack_networking_floatingip_v2.def_siem01.address
      role        = "siem"
    }
    "ESN-DEF-DFIR01" = {
      internal_ip = "10.10.50.22"
      floating_ip = openstack_networking_floatingip_v2.def_dfir01.address
      role        = "dfir"
    }
    "ESN-DEF-ADM01" = {
      internal_ip = "10.10.50.11"
      floating_ip = openstack_networking_floatingip_v2.def_adm01.address
      role        = "admin"
    }
  }
}

# =============================================================================
# Red Team Hosts - 10.10.99.0/24
# =============================================================================

output "redteam_hosts" {
  description = "Red team Kali attack boxes"
  value = {
    for idx, instance in openstack_compute_instance_v2.rt_atk : instance.name => {
      internal_ip = format("10.10.99.%d", 101 + idx)
      floating_ip = openstack_networking_floatingip_v2.rt_atk[idx].address
      role        = "attack_box"
    }
  }
}

# =============================================================================
# Sensitive Outputs
# =============================================================================

output "windows_admin_pass" {
  description = "Windows admin password"
  value       = var.windows_admin_pass
  sensitive   = true
}
