#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
[ -f "$ROOT_DIR/.env" ] && source "$ROOT_DIR/.env"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
GENERATED="$SCRIPT_DIR/generated"

echo "This will DELETE the bastion and network."
read -p "Are you sure? (yes/no): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
  echo "Aborted."
  exit 0
fi

# Disconnect WireGuard
if [ -f "$GENERATED/wg-client.conf" ]; then
  sudo wg-quick down "$GENERATED/wg-client.conf" 2>/dev/null || true
fi

# Re-export WireGuard keys for terraform
if [ -f "$GENERATED/wg_server_private.key" ]; then
  export TF_VAR_wg_server_private_key=$(cat "$GENERATED/wg_server_private.key")
  export TF_VAR_wg_server_public_key=$(cat "$GENERATED/wg_server_public.key")
  export TF_VAR_wg_client_private_key=$(cat "$GENERATED/wg_client_private.key")
  export TF_VAR_wg_client_public_key=$(cat "$GENERATED/wg_client_public.key")
fi

cd "$SCRIPT_DIR/terraform"
terraform destroy -auto-approve

echo "Done."
