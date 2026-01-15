# opentofu/main.tf
terraform {
  required_version = ">= 1.6.0"
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 1.52"
    }
    external = {
      source  = "hashicorp/external"
      version = "~> 2.3"
    }
  }
}

provider "openstack" {
  # Credentials (ID and Secret) are automatically loaded from environment variables
  # set by sourcing /root/app-cred-openrc.sh
  auth_url = "https://openstack.cyberrange.rit.edu:5000/v3"
  region   = "CyberRange"
}

# Validate credentials are loaded
data "external" "check_openstack_creds" {
  program = ["bash", "-c", <<-EOF
    if [ -z "$OS_APPLICATION_CREDENTIAL_ID" ]; then
      echo '{"error": "OpenStack credentials not loaded. Run: source /root/app-cred-openrc.sh"}'
      exit 1
    fi
    echo '{"status": "ok", "auth_url": "'$OS_AUTH_URL'"}'
  EOF
  ]
}

# External network data source
data "openstack_networking_network_v2" "external" {
  name = var.external_network
}

# Image data sources
data "openstack_images_image_v2" "windows_2016" {
  name        = var.windows_2016_image
  most_recent = true
}

data "openstack_images_image_v2" "windows_2019" {
  name        = var.windows_2019_image
  most_recent = true
}

data "openstack_images_image_v2" "windows_2022" {
  name        = var.windows_2022_image
  most_recent = true
}

data "openstack_images_image_v2" "windows_2025" {
  name        = var.windows_2025_image
  most_recent = true
}

data "openstack_images_image_v2" "kali" {
  name        = var.kali_image
  most_recent = true
}

data "openstack_images_image_v2" "rocky9" {
  name        = var.rocky9_image
  most_recent = true
}

data "openstack_images_image_v2" "rocky10" {
  name        = var.rocky10_image
  most_recent = true
}

locals {
  # Common tags for all resources
  common_tags = {
    project     = "scram"
    environment = var.environment
    managed_by  = "opentofu"
  }
}
