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
  # Authentication via environment variables:
  # OS_AUTH_URL, OS_APPLICATION_CREDENTIAL_ID, OS_APPLICATION_CREDENTIAL_SECRET
  # Source these from: source /root/app-cred-openrc.sh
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
