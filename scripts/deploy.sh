#!/bin/bash
# SCRAM Full Deployment Script
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║  SCRAM - Security Cyber Range for Active-directory Mastery   ║"
echo "║  Full Deployment                                              ║"
echo "╚═══════════════════════════════════════════════════════════════╝"

# Check for OpenStack credentials
if [ -z "$OS_APPLICATION_CREDENTIAL_ID" ]; then
    echo "ERROR: OpenStack credentials not loaded"
    echo "Run: source /root/app-cred-openrc.sh"
    exit 1
fi

echo ""
echo "=== Phase 1: Provisioning Infrastructure ==="
cd "$PROJECT_DIR/opentofu"

if [ ! -d ".terraform" ]; then
    echo "Initializing OpenTofu..."
    tofu init
fi

echo "Applying deployment..."
tofu apply -var-file=scram.tfvars -auto-approve

echo ""
echo "=== Phase 2: Generating Ansible Inventory ==="
cd "$PROJECT_DIR"
python3 scripts/import-tofu-to-ansible.py

echo ""
echo "=== Phase 3: Waiting for VMs ==="
echo "Waiting 120 seconds for VMs to initialize..."
sleep 120

echo ""
echo "=== Phase 4: Configuring with Ansible ==="
cd "$PROJECT_DIR/ansible"
ansible-playbook site.yml

echo ""
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║  Deployment Complete!                                         ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
