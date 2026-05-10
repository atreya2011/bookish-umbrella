#!/usr/bin/env bash
set -euo pipefail

# Test the Ansible playbook in a Vagrant VM
# Usage: ./test.sh [--destroy]
#   --destroy: destroy the VM after testing (default: keep it for debugging)

DESTROY_AFTER=false
if [[ "${1:-}" == "--destroy" ]]; then
  DESTROY_AFTER=true
fi

echo "=== Starting Vagrant VM test ==="

# Destroy any existing VM to start fresh
vagrant destroy -f 2>/dev/null || true

# Run all provisioning steps (apply, idempotency, verify)
vagrant up --provision

echo ""
echo "=== All tests passed ==="

if [[ "$DESTROY_AFTER" == true ]]; then
  echo "Destroying VM..."
  vagrant destroy -f
else
  echo "VM is still running. Use 'vagrant destroy -f' to clean up."
  echo "Use 'vagrant ssh' to inspect the VM."
fi
