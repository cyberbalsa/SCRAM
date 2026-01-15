# opentofu/instances/redteam.tf
# Red Team Instances - Network: 10.10.99.0/24
#
# VM Inventory:
# - ESN-RT-ATK01..N (10.10.99.101+) - Kali Attack Boxes (dynamic count)

# =============================================================================
# Red Team Attack Boxes (Dynamic Count)
# =============================================================================

# ESN-RT-ATK## - Red Team Kali Attack Boxes
resource "openstack_compute_instance_v2" "rt_atk" {
  count = var.redteam_count

  name        = format("ESN-RT-ATK%02d", count.index + 1)
  image_id    = data.openstack_images_image_v2.kali.id
  flavor_name = var.linux_flavor
  key_pair    = var.keypair
  user_data   = file("${path.module}/cloud-init/kali-base.sh")

  network {
    uuid        = openstack_networking_network_v2.rt.id
    fixed_ip_v4 = format("10.10.99.%d", 101 + count.index)
  }

  block_device {
    uuid                  = data.openstack_images_image_v2.kali.id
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
    "site:redteam",
    "role:attack_box",
    "os:kali"
  ]

  depends_on = [openstack_networking_router_interface_v2.rt]
}

resource "openstack_networking_floatingip_v2" "rt_atk" {
  count = var.redteam_count
  pool  = var.external_network
}

resource "openstack_compute_floatingip_associate_v2" "rt_atk" {
  count = var.redteam_count

  floating_ip = openstack_networking_floatingip_v2.rt_atk[count.index].address
  instance_id = openstack_compute_instance_v2.rt_atk[count.index].id
}
