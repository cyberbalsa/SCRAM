# opentofu/variables.tf

# Environment
variable "environment" {
  description = "Environment name (dev, prod)"
  type        = string
  default     = "dev"
}

# Network
variable "external_network" {
  description = "External network name for floating IPs"
  type        = string
  default     = "MAIN-NAT"
}

# Images
variable "windows_2016_image" {
  description = "Windows Server 2016 image name"
  type        = string
  default     = "WindowsServer2016"
}

variable "windows_2019_image" {
  description = "Windows Server 2019 image name"
  type        = string
  default     = "WindowsServer2019"
}

variable "windows_2022_image" {
  description = "Windows Server 2022 image name"
  type        = string
  default     = "WindowsServer2022"
}

variable "windows_2025_image" {
  description = "Windows Server 2025 image name"
  type        = string
  default     = "WindowsServer2025"
}

variable "kali_image" {
  description = "Kali Linux image name"
  type        = string
  default     = "Kali2025"
}

variable "rocky9_image" {
  description = "Rocky Linux 9 image name"
  type        = string
  default     = "rockylinux-9-server"
}

variable "rocky10_image" {
  description = "Rocky Linux 10 image name"
  type        = string
  default     = "rockylinux-10-server"
}

# Flavors
variable "dc_flavor" {
  description = "Flavor for domain controllers"
  type        = string
  default     = "large"
}

variable "server_flavor" {
  description = "Flavor for member servers"
  type        = string
  default     = "medium"
}

variable "workstation_flavor" {
  description = "Flavor for workstations"
  type        = string
  default     = "medium"
}

variable "linux_flavor" {
  description = "Flavor for Linux VMs"
  type        = string
  default     = "medium"
}

# SSH Key
variable "keypair" {
  description = "SSH keypair name for Linux VMs"
  type        = string
  default     = "homefedora"
}

# Windows credentials
variable "windows_admin_user" {
  description = "Windows local admin username"
  type        = string
  default     = "Administrator"
}

variable "windows_admin_pass" {
  description = "Windows local admin password"
  type        = string
  sensitive   = true
  default     = "ESNuclear2025!"
}

# Dynamic counts
variable "ir_workstation_count" {
  description = "Number of IR workstations to create"
  type        = number
  default     = 5
}

variable "redteam_count" {
  description = "Number of red team Kali boxes"
  type        = number
  default     = 3
}

# Volume sizes
variable "windows_volume_size" {
  description = "Volume size for Windows VMs in GB"
  type        = number
  default     = 100
}

variable "linux_volume_size" {
  description = "Volume size for Linux VMs in GB"
  type        = number
  default     = 50
}
