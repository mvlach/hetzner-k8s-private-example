#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
[ -f "$ROOT_DIR/.env" ] && source "$ROOT_DIR/.env"

: "${TF_VAR_hcloud_token:?Set TF_VAR_hcloud_token in .env or environment}"
: "${CLUSTER_NAME:?Set CLUSTER_NAME in .env or environment}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG="$SCRIPT_DIR/hetzner-k3s-config.yaml"

# Step 1: Generate config from template
echo "=== [1/3] Generating hetzner-k3s config ==="
sed -e "s|__HCLOUD_TOKEN__|${TF_VAR_hcloud_token}|" -e "s|__CLUSTER_NAME__|${CLUSTER_NAME}|" "$SCRIPT_DIR/hetzner-k3s-config.yaml.tpl" > "$CONFIG"
chmod 600 "$CONFIG"

# Step 2: Verify VPN connectivity
echo "=== [2/3] Checking VPN connectivity ==="
if ! ping -c 1 -W 3 10.0.0.254 > /dev/null 2>&1; then
  echo "ERROR: Cannot reach bastion (10.0.0.254). Is WireGuard connected?"
  echo "Run: sudo wg-quick up ../01-bastion/generated/wg-client.conf"
  rm -f "$CONFIG"
  exit 1
fi
echo "  VPN OK"

# Step 3: Create cluster
echo "=== [3/3] Creating K3s cluster ==="
DEBUG=true hetzner-k3s create --config "$CONFIG"

echo ""
echo "========================================="
echo "  Cluster ready!"
echo "========================================="
echo ""
echo "KUBECONFIG=~/.kube/$CLUSTER_NAME kubectl get nodes"
