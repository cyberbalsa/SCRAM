#!/bin/bash
# SCRAM Destroy Script
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║  SCRAM - Destroy All Resources                                ║"
echo "╚═══════════════════════════════════════════════════════════════╝"

# Check for OpenStack credentials
if [ -z "$OS_APPLICATION_CREDENTIAL_ID" ]; then
    echo "ERROR: OpenStack credentials not loaded"
    echo "Run: source /root/app-cred-openrc.sh"
    exit 1
fi

echo ""
echo "WARNING: This will destroy all SCRAM resources!"
read -p "Type 'destroy' to confirm: " confirm

if [ "$confirm" != "destroy" ]; then
    echo "Aborted."
    exit 1
fi

cd "$PROJECT_DIR/opentofu"
echo ""
echo "Destroying infrastructure..."
tofu destroy -var-file=scram.tfvars -auto-approve

echo ""
echo "Cleanup complete."
