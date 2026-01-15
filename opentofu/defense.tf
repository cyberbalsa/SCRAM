# opentofu/instances/defense.tf
# Defense Stack Instances - Network: 10.10.50.0/24
#
# VM Inventory:
# - ESN-DEF-SIEM01  (10.10.50.21) - Wazuh SIEM Server
# - ESN-DEF-DFIR01  (10.10.50.22) - Velociraptor DFIR Server
# - ESN-DEF-ADM01   (10.10.50.11) - Admin/Management Server

# =============================================================================
# Defense Operations Servers
# =============================================================================

# ESN-DEF-SIEM01 - Wazuh SIEM Server
resource "openstack_compute_instance_v2" "def_siem01" {
  name        = "ESN-DEF-SIEM01"
  image_id    = data.openstack_images_image_v2.rocky10.id
  flavor_name = var.linux_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/rocky-wazuh.yaml")

  network {
    uuid        = openstack_networking_network_v2.def.id
    fixed_ip_v4 = "10.10.50.21"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.rocky10.id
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
    "site:defense",
    "role:siem",
    "os:rocky10"
  ]

  depends_on = [openstack_networking_router_interface_v2.def]
}

resource "openstack_networking_floatingip_v2" "def_siem01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "def_siem01" {
  floating_ip = openstack_networking_floatingip_v2.def_siem01.address
  instance_id = openstack_compute_instance_v2.def_siem01.id
}

# ESN-DEF-DFIR01 - Velociraptor DFIR Server
resource "openstack_compute_instance_v2" "def_dfir01" {
  name        = "ESN-DEF-DFIR01"
  image_id    = data.openstack_images_image_v2.rocky10.id
  flavor_name = var.linux_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/rocky-velociraptor.yaml")

  network {
    uuid        = openstack_networking_network_v2.def.id
    fixed_ip_v4 = "10.10.50.22"
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.rocky10.id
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
    "site:defense",
    "role:dfir",
    "os:rocky10"
  ]

  depends_on = [openstack_networking_router_interface_v2.def]
}

resource "openstack_networking_floatingip_v2" "def_dfir01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "def_dfir01" {
  floating_ip = openstack_networking_floatingip_v2.def_dfir01.address
  instance_id = openstack_compute_instance_v2.def_dfir01.id
}

# ESN-DEF-ADM01 - Admin/Management Server
resource "openstack_compute_instance_v2" "def_adm01" {
  name        = "ESN-DEF-ADM01"
  image_id    = data.openstack_images_image_v2.rocky9.id
  flavor_name = var.linux_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/rocky-admin.yaml")

  network {
    uuid        = openstack_networking_network_v2.def.id
    fixed_ip_v4 = "10.10.50.11"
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
    "site:defense",
    "role:admin",
    "os:rocky9"
  ]

  depends_on = [openstack_networking_router_interface_v2.def]
}

resource "openstack_networking_floatingip_v2" "def_adm01" {
  pool = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "def_adm01" {
  floating_ip = openstack_networking_floatingip_v2.def_adm01.address
  instance_id = openstack_compute_instance_v2.def_adm01.id
}
