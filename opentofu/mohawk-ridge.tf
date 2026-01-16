# opentofu/instances/mohawk-ridge.tf
# Mohawk Ridge Plant Instances (mr.esn.local) - Network: 10.10.30.0/24
#
# VM Inventory:
# - ESN-MR-DC01    (10.10.30.11) - Plant Domain Controller
# - ESN-MR-HIST01  (10.10.30.21) - Historian Server
# - ESN-MR-SEC01   (10.10.30.22) - Security System Server
# - ESN-MR-EWS01   (10.10.30.51) - Engineering Workstation
# - ESN-MR-HMI01   (10.10.30.52) - HMI Workstation
# - ESN-MR-OPS01   (10.10.30.53) - Operator Console

# =============================================================================
# Domain Controller
# =============================================================================

# ESN-MR-DC01 - Plant Domain Controller
resource "openstack_compute_instance_v2" "mr_dc01" {
  name        = "ESN-MR-DC01"
  image_id    = data.openstack_images_image_v2.windows_2022.id
  flavor_name = var.dc_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.11"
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
    "site:mohawk-ridge",
    "role:dc",
    "os:windows_2022"
  ]

  depends_on = [openstack_networking_router_interface_v2.mr]
}

resource "openstack_networking_floatingip_v2" "mr_dc01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "mr_dc01" {
  floating_ip = openstack_networking_floatingip_v2.mr_dc01.address
  instance_id = openstack_compute_instance_v2.mr_dc01.id
}

# =============================================================================
# Member Servers
# =============================================================================

# ESN-MR-HIST01 - Historian Server
resource "openstack_compute_instance_v2" "mr_hist01" {
  name        = "ESN-MR-HIST01"
  image_id    = data.openstack_images_image_v2.windows_2016.id
  flavor_name = var.server_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.21"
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
    "site:mohawk-ridge",
    "role:historian",
    "os:windows_2016"
  ]

  depends_on = [openstack_networking_router_interface_v2.mr]
}

resource "openstack_networking_floatingip_v2" "mr_hist01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "mr_hist01" {
  floating_ip = openstack_networking_floatingip_v2.mr_hist01.address
  instance_id = openstack_compute_instance_v2.mr_hist01.id
}

# ESN-MR-SEC01 - Security System Server
resource "openstack_compute_instance_v2" "mr_sec01" {
  name        = "ESN-MR-SEC01"
  image_id    = data.openstack_images_image_v2.windows_2019.id
  flavor_name = var.server_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.22"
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
    "site:mohawk-ridge",
    "role:security",
    "os:windows_2019"
  ]

  depends_on = [openstack_networking_router_interface_v2.mr]
}

resource "openstack_networking_floatingip_v2" "mr_sec01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "mr_sec01" {
  floating_ip = openstack_networking_floatingip_v2.mr_sec01.address
  instance_id = openstack_compute_instance_v2.mr_sec01.id
}

# =============================================================================
# Workstations
# =============================================================================

# ESN-MR-EWS01 - Engineering Workstation
resource "openstack_compute_instance_v2" "mr_ews01" {
  name        = "ESN-MR-EWS01"
  image_id    = data.openstack_images_image_v2.windows_2019.id
  flavor_name = var.workstation_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.51"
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
    "site:mohawk-ridge",
    "role:engineering_workstation",
    "os:windows_2019"
  ]

  depends_on = [openstack_networking_router_interface_v2.mr]
}

resource "openstack_networking_floatingip_v2" "mr_ews01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "mr_ews01" {
  floating_ip = openstack_networking_floatingip_v2.mr_ews01.address
  instance_id = openstack_compute_instance_v2.mr_ews01.id
}

# ESN-MR-HMI01 - HMI Workstation
resource "openstack_compute_instance_v2" "mr_hmi01" {
  name        = "ESN-MR-HMI01"
  image_id    = data.openstack_images_image_v2.windows_2016.id
  flavor_name = var.workstation_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.52"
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
    "site:mohawk-ridge",
    "role:hmi",
    "os:windows_2016"
  ]

  depends_on = [openstack_networking_router_interface_v2.mr]
}

resource "openstack_networking_floatingip_v2" "mr_hmi01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "mr_hmi01" {
  floating_ip = openstack_networking_floatingip_v2.mr_hmi01.address
  instance_id = openstack_compute_instance_v2.mr_hmi01.id
}

# ESN-MR-OPS01 - Operator Console
resource "openstack_compute_instance_v2" "mr_ops01" {
  name        = "ESN-MR-OPS01"
  image_id    = data.openstack_images_image_v2.windows_2019.id
  flavor_name = var.workstation_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.mr.id
    fixed_ip_v4 = "10.10.30.53"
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
    "site:mohawk-ridge",
    "role:operator_console",
    "os:windows_2019"
  ]

  depends_on = [openstack_networking_router_interface_v2.mr]
}

resource "openstack_networking_floatingip_v2" "mr_ops01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "mr_ops01" {
  floating_ip = openstack_networking_floatingip_v2.mr_ops01.address
  instance_id = openstack_compute_instance_v2.mr_ops01.id
}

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
