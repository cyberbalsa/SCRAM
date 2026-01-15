# opentofu/instances/hq.tf
# Corporate HQ Instances (esn.local) - Network: 10.10.10.0/24
#
# VM Inventory:
# - ESN-HQ-DC01    (10.10.10.11) - Primary Domain Controller
# - ESN-HQ-DC02    (10.10.10.12) - Secondary Domain Controller
# - ESN-HQ-FS01    (10.10.10.21) - File Server
# - ESN-HQ-EX01    (10.10.10.22) - Mail Server (Exchange)
# - ESN-HQ-WS01    (10.10.10.51) - Admin Workstation
# - ESN-HQ-JMP01   (10.10.10.52) - Jump Box
# - ESN-HQ-IR##    (10.10.10.101+) - IR Workstations (count-based)

# =============================================================================
# Domain Controllers
# =============================================================================

# ESN-HQ-DC01 - Primary Domain Controller
resource "openstack_compute_instance_v2" "hq_dc01" {
  name        = "ESN-HQ-DC01"
  image_id    = data.openstack_images_image_v2.windows_2022.id
  flavor_name = var.dc_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.11"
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
    "site:hq",
    "role:dc",
    "os:windows_2022"
  ]

  depends_on = [openstack_networking_router_interface_v2.hq]
}

resource "openstack_networking_floatingip_v2" "hq_dc01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "hq_dc01" {
  floating_ip = openstack_networking_floatingip_v2.hq_dc01.address
  instance_id = openstack_compute_instance_v2.hq_dc01.id
}

# ESN-HQ-DC02 - Secondary Domain Controller
resource "openstack_compute_instance_v2" "hq_dc02" {
  name        = "ESN-HQ-DC02"
  image_id    = data.openstack_images_image_v2.windows_2022.id
  flavor_name = var.dc_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.12"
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
    "site:hq",
    "role:dc",
    "os:windows_2022"
  ]

  depends_on = [openstack_networking_router_interface_v2.hq]
}

resource "openstack_networking_floatingip_v2" "hq_dc02" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "hq_dc02" {
  floating_ip = openstack_networking_floatingip_v2.hq_dc02.address
  instance_id = openstack_compute_instance_v2.hq_dc02.id
}

# =============================================================================
# Member Servers
# =============================================================================

# ESN-HQ-FS01 - File Server
resource "openstack_compute_instance_v2" "hq_fs01" {
  name        = "ESN-HQ-FS01"
  image_id    = data.openstack_images_image_v2.windows_2019.id
  flavor_name = var.server_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.21"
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
    "site:hq",
    "role:fileserver",
    "os:windows_2019"
  ]

  depends_on = [openstack_networking_router_interface_v2.hq]
}

resource "openstack_networking_floatingip_v2" "hq_fs01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "hq_fs01" {
  floating_ip = openstack_networking_floatingip_v2.hq_fs01.address
  instance_id = openstack_compute_instance_v2.hq_fs01.id
}

# ESN-HQ-EX01 - Mail Server (Exchange)
resource "openstack_compute_instance_v2" "hq_ex01" {
  name        = "ESN-HQ-EX01"
  image_id    = data.openstack_images_image_v2.windows_2019.id
  flavor_name = var.server_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.22"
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
    "site:hq",
    "role:mailserver",
    "os:windows_2019"
  ]

  depends_on = [openstack_networking_router_interface_v2.hq]
}

resource "openstack_networking_floatingip_v2" "hq_ex01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "hq_ex01" {
  floating_ip = openstack_networking_floatingip_v2.hq_ex01.address
  instance_id = openstack_compute_instance_v2.hq_ex01.id
}

# =============================================================================
# Workstations
# =============================================================================

# ESN-HQ-WS01 - Admin Workstation
resource "openstack_compute_instance_v2" "hq_ws01" {
  name        = "ESN-HQ-WS01"
  image_id    = data.openstack_images_image_v2.windows_2022.id
  flavor_name = var.workstation_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.51"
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
    "site:hq",
    "role:workstation",
    "os:windows_2022"
  ]

  depends_on = [openstack_networking_router_interface_v2.hq]
}

resource "openstack_networking_floatingip_v2" "hq_ws01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "hq_ws01" {
  floating_ip = openstack_networking_floatingip_v2.hq_ws01.address
  instance_id = openstack_compute_instance_v2.hq_ws01.id
}

# ESN-HQ-JMP01 - Jump Box
resource "openstack_compute_instance_v2" "hq_jmp01" {
  name        = "ESN-HQ-JMP01"
  image_id    = data.openstack_images_image_v2.windows_2025.id
  flavor_name = var.workstation_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = "10.10.10.52"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.windows_2025.id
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
    "site:hq",
    "role:jumpbox",
    "os:windows_2025"
  ]

  depends_on = [openstack_networking_router_interface_v2.hq]
}

resource "openstack_networking_floatingip_v2" "hq_jmp01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "hq_jmp01" {
  floating_ip = openstack_networking_floatingip_v2.hq_jmp01.address
  instance_id = openstack_compute_instance_v2.hq_jmp01.id
}

# =============================================================================
# IR Workstations (Dynamic Count)
# =============================================================================

# ESN-HQ-IR## - Incident Response Workstations
resource "openstack_compute_instance_v2" "hq_ir" {
  count = var.ir_workstation_count

  name        = format("ESN-HQ-IR%02d", count.index + 1)
  image_id    = data.openstack_images_image_v2.windows_2022.id
  flavor_name = var.workstation_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/windows-base.ps1")

  network {
    uuid        = openstack_networking_network_v2.hq.id
    fixed_ip_v4 = format("10.10.10.%d", 101 + count.index)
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
    "site:hq",
    "role:ir_workstation",
    "os:windows_2022"
  ]

  depends_on = [openstack_networking_router_interface_v2.hq]
}

resource "openstack_networking_floatingip_v2" "hq_ir" {
  count = var.ir_workstation_count
  pool  = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "hq_ir" {
  count = var.ir_workstation_count

  floating_ip = openstack_networking_floatingip_v2.hq_ir[count.index].address
  instance_id = openstack_compute_instance_v2.hq_ir[count.index].id
}
