# opentofu/networks.tf
# OVN Network Configuration for SCRAM Environment
#
# Network Layout:
# - scram-hq-net    (10.10.10.0/24) - Corporate HQ
# - scram-sf-net    (10.10.20.0/24) - Seneca Falls Plant
# - scram-mr-net    (10.10.30.0/24) - Mohawk Ridge Plant
# - scram-def-net   (10.10.50.0/24) - Defense Network
# - scram-rt-net    (10.10.99.0/24) - Red Team Network

# =============================================================================
# Router
# =============================================================================

resource "openstack_networking_router_v2" "scram_router" {
  name                = "scram-router"
  admin_state_up      = true
  external_network_id = data.openstack_networking_network_v2.external.id

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu"
  ]
}

# =============================================================================
# HQ Network (10.10.10.0/24) - Corporate Headquarters
# =============================================================================
# DNS: Primary DC (10.10.10.11), Secondary DC (10.10.10.12), External (8.8.8.8)

resource "openstack_networking_network_v2" "hq" {
  name           = "scram-hq-net"
  admin_state_up = true

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:hq"
  ]
}

resource "openstack_networking_subnet_v2" "hq" {
  name            = "scram-hq-subnet"
  network_id      = openstack_networking_network_v2.hq.id
  cidr            = "10.10.10.0/24"
  ip_version      = 4
  gateway_ip      = "10.10.10.1"
  dns_nameservers = ["10.10.10.11", "10.10.10.12", "8.8.8.8"]

  allocation_pool {
    start = "10.10.10.200"
    end   = "10.10.10.254"
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:hq"
  ]
}

resource "openstack_networking_router_interface_v2" "hq" {
  router_id = openstack_networking_router_v2.scram_router.id
  subnet_id = openstack_networking_subnet_v2.hq.id
}

# =============================================================================
# Seneca Falls Network (10.10.20.0/24) - Manufacturing Plant
# =============================================================================
# DNS: Local DC (10.10.20.11), HQ DC (10.10.10.11), External (8.8.8.8)

resource "openstack_networking_network_v2" "sf" {
  name           = "scram-sf-net"
  admin_state_up = true

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls"
  ]
}

resource "openstack_networking_subnet_v2" "sf" {
  name            = "scram-sf-subnet"
  network_id      = openstack_networking_network_v2.sf.id
  cidr            = "10.10.20.0/24"
  ip_version      = 4
  gateway_ip      = "10.10.20.1"
  dns_nameservers = ["10.10.20.11", "10.10.10.11", "8.8.8.8"]

  allocation_pool {
    start = "10.10.20.200"
    end   = "10.10.20.254"
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:seneca-falls"
  ]
}

resource "openstack_networking_router_interface_v2" "sf" {
  router_id = openstack_networking_router_v2.scram_router.id
  subnet_id = openstack_networking_subnet_v2.sf.id
}

# =============================================================================
# Mohawk Ridge Network (10.10.30.0/24) - Manufacturing Plant
# =============================================================================
# DNS: Local DC (10.10.30.11), HQ DC (10.10.10.11), External (8.8.8.8)

resource "openstack_networking_network_v2" "mr" {
  name           = "scram-mr-net"
  admin_state_up = true

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:mohawk-ridge"
  ]
}

resource "openstack_networking_subnet_v2" "mr" {
  name            = "scram-mr-subnet"
  network_id      = openstack_networking_network_v2.mr.id
  cidr            = "10.10.30.0/24"
  ip_version      = 4
  gateway_ip      = "10.10.30.1"
  dns_nameservers = ["10.10.30.11", "10.10.10.11", "8.8.8.8"]

  allocation_pool {
    start = "10.10.30.200"
    end   = "10.10.30.254"
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:mohawk-ridge"
  ]
}

resource "openstack_networking_router_interface_v2" "mr" {
  router_id = openstack_networking_router_v2.scram_router.id
  subnet_id = openstack_networking_subnet_v2.mr.id
}

# =============================================================================
# Defense Network (10.10.50.0/24) - IR/Defense Operations
# =============================================================================
# DNS: External only (8.8.8.8) - isolated from internal DNS

resource "openstack_networking_network_v2" "def" {
  name           = "scram-def-net"
  admin_state_up = true

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:defense"
  ]
}

resource "openstack_networking_subnet_v2" "def" {
  name            = "scram-def-subnet"
  network_id      = openstack_networking_network_v2.def.id
  cidr            = "10.10.50.0/24"
  ip_version      = 4
  gateway_ip      = "10.10.50.1"
  dns_nameservers = ["8.8.8.8"]

  allocation_pool {
    start = "10.10.50.200"
    end   = "10.10.50.254"
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:defense"
  ]
}

resource "openstack_networking_router_interface_v2" "def" {
  router_id = openstack_networking_router_v2.scram_router.id
  subnet_id = openstack_networking_subnet_v2.def.id
}

# =============================================================================
# Red Team Network (10.10.99.0/24) - Adversary Simulation
# =============================================================================
# DNS: External only (8.8.8.8) - isolated from internal DNS

resource "openstack_networking_network_v2" "rt" {
  name           = "scram-rt-net"
  admin_state_up = true

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:redteam"
  ]
}

resource "openstack_networking_subnet_v2" "rt" {
  name            = "scram-rt-subnet"
  network_id      = openstack_networking_network_v2.rt.id
  cidr            = "10.10.99.0/24"
  ip_version      = 4
  gateway_ip      = "10.10.99.1"
  dns_nameservers = ["8.8.8.8"]

  allocation_pool {
    start = "10.10.99.200"
    end   = "10.10.99.254"
  }

  tags = [
    "project:scram",
    "environment:${var.environment}",
    "managed_by:opentofu",
    "site:redteam"
  ]
}

resource "openstack_networking_router_interface_v2" "rt" {
  router_id = openstack_networking_router_v2.scram_router.id
  subnet_id = openstack_networking_subnet_v2.rt.id
}
