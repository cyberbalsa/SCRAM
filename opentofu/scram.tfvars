# SCRAM Default Configuration
environment = "dev"

# Network
external_network = "MAIN-NAT"

# Images (RIT OpenStack)
windows_2016_image = "WindowsServer2016"
windows_2019_image = "WindowsServer2019"
windows_2022_image = "WindowsServer2022"
windows_2025_image = "WindowsServer2025"
kali_image         = "Kali2025"
rocky9_image       = "rockylinux-9-server"
rocky10_image      = "rockylinux-10-server"

# Flavors
dc_flavor          = "large"
server_flavor      = "medium"
workstation_flavor = "medium"
linux_flavor       = "medium"

# SSH key - use goad-key which matches ~/.ssh/goad-key on the deploy host
# For SSH: ssh -i ~/.ssh/goad-key cyberrange@<floating_ip>
keypair = "goad-key"

# Dynamic counts
ir_workstation_count = 5
redteam_count        = 3

# Volume sizes
windows_volume_size = 100
linux_volume_size   = 50
