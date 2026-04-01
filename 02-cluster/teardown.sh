#!/bin/bash
set -euo pipefail

: "${TF_VAR_hcloud_token:?Set TF_VAR_hcloud_token environment variable}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG="$SCRIPT_DIR/hetzner-k3s-config.yaml"
CLUSTER_NAME="individual-startup"

if [ ! -f "$CONFIG" ]; then
  echo "Generating config from template..."
  sed "s|__HCLOUD_TOKEN__|${TF_VAR_hcloud_token}|" "$SCRIPT_DIR/hetzner-k3s-config.yaml.tpl" > "$CONFIG"
  chmod 600 "$CONFIG"
fi

echo "This will DELETE the K3s cluster."
read -p "Are you sure? (yes/no): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
  echo "Aborted."
  exit 0
fi

echo "=== Deleting K3s cluster ==="
hetzner-k3s delete --config "$CONFIG"

rm -f "$CONFIG"
rm -f ~/.kube/"$CLUSTER_NAME"

echo "Done."
