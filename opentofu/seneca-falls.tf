# opentofu/instances/seneca-falls.tf
# Seneca Falls Plant Instances (sf.esn.local) - Network: 10.10.20.0/24
#
# VM Inventory:
# - ESN-SF-DC01    (10.10.20.11) - Plant Domain Controller
# - ESN-SF-HIST01  (10.10.20.21) - Historian Server
# - ESN-SF-SEC01   (10.10.20.22) - Security System Server
# - ESN-SF-EWS01   (10.10.20.51) - Engineering Workstation
# - ESN-SF-HMI01   (10.10.20.52) - HMI Workstation
# - ESN-SF-OPS01   (10.10.20.53) - Operator Console

# =============================================================================
# Domain Controller
# =============================================================================

# ESN-SF-DC01 - Plant Domain Controller
resource "openstack_compute_instance_v2" "sf_dc01" {
  name        = "ESN-SF-DC01"
  image_id    = data.openstack_images_image_v2.windows_2022.id
  flavor_name = var.dc_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.11"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2022.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls",
    "role:dc",
    "os:windows_2022"
  ]

  depends_on = [openstack_networking_router_interface_v2.sf]
}

resource "openstack_networking_floatingip_v2" "sf_dc01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "sf_dc01" {
  floating_ip = openstack_networking_floatingip_v2.sf_dc01.address
  instance_id = openstack_compute_instance_v2.sf_dc01.id
}

# =============================================================================
# Member Servers
# =============================================================================

# ESN-SF-HIST01 - Historian Server
resource "openstack_compute_instance_v2" "sf_hist01" {
  name        = "ESN-SF-HIST01"
  image_id    = data.openstack_images_image_v2.windows_2016.id
  flavor_name = var.server_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.21"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2016.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls",
    "role:historian",
    "os:windows_2016"
  ]

  depends_on = [openstack_networking_router_interface_v2.sf]
}

resource "openstack_networking_floatingip_v2" "sf_hist01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "sf_hist01" {
  floating_ip = openstack_networking_floatingip_v2.sf_hist01.address
  instance_id = openstack_compute_instance_v2.sf_hist01.id
}

# ESN-SF-SEC01 - Security System Server
resource "openstack_compute_instance_v2" "sf_sec01" {
  name        = "ESN-SF-SEC01"
  image_id    = data.openstack_images_image_v2.windows_2019.id
  flavor_name = var.server_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.22"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls",
    "role:security",
    "os:windows_2019"
  ]

  depends_on = [openstack_networking_router_interface_v2.sf]
}

resource "openstack_networking_floatingip_v2" "sf_sec01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "sf_sec01" {
  floating_ip = openstack_networking_floatingip_v2.sf_sec01.address
  instance_id = openstack_compute_instance_v2.sf_sec01.id
}

# =============================================================================
# Workstations
# =============================================================================

# ESN-SF-EWS01 - Engineering Workstation
resource "openstack_compute_instance_v2" "sf_ews01" {
  name        = "ESN-SF-EWS01"
  image_id    = data.openstack_images_image_v2.windows_2019.id
  flavor_name = var.workstation_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.51"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls",
    "role:engineering_workstation",
    "os:windows_2019"
  ]

  depends_on = [openstack_networking_router_interface_v2.sf]
}

resource "openstack_networking_floatingip_v2" "sf_ews01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "sf_ews01" {
  floating_ip = openstack_networking_floatingip_v2.sf_ews01.address
  instance_id = openstack_compute_instance_v2.sf_ews01.id
}

# ESN-SF-HMI01 - HMI Workstation
resource "openstack_compute_instance_v2" "sf_hmi01" {
  name        = "ESN-SF-HMI01"
  image_id    = data.openstack_images_image_v2.windows_2016.id
  flavor_name = var.workstation_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.52"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2016.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls",
    "role:hmi",
    "os:windows_2016"
  ]

  depends_on = [openstack_networking_router_interface_v2.sf]
}

resource "openstack_networking_floatingip_v2" "sf_hmi01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "sf_hmi01" {
  floating_ip = openstack_networking_floatingip_v2.sf_hmi01.address
  instance_id = openstack_compute_instance_v2.sf_hmi01.id
}

# ESN-SF-OPS01 - Operator Console
resource "openstack_compute_instance_v2" "sf_ops01" {
  name        = "ESN-SF-OPS01"
  image_id    = data.openstack_images_image_v2.windows_2019.id
  flavor_name = var.workstation_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.sf.id
    fixed_ip_v4 = "10.10.20.53"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2019.id
    source_type           = "image"
    destination_type      = "volume"
    volume_size           = var.windows_volume_size
    boot_index            = 0
    delete_on_termination = true
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls",
    "role:operator_console",
    "os:windows_2019"
  ]

  depends_on = [openstack_networking_router_interface_v2.sf]
}

resource "openstack_networking_floatingip_v2" "sf_ops01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "sf_ops01" {
  floating_ip = openstack_networking_floatingip_v2.sf_ops01.address
  instance_id = openstack_compute_instance_v2.sf_ops01.id
}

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
