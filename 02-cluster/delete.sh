#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
[ -f "$ROOT_DIR/.env" ] && source "$ROOT_DIR/.env"

export HCLOUD_TOKEN="${HCLOUD_TOKEN:-$TF_VAR_hcloud_token}"
: "${HCLOUD_TOKEN:?Set TF_VAR_hcloud_token in .env or environment}"
: "${CLUSTER_NAME:?Set CLUSTER_NAME in .env or environment}"

echo "This will DELETE all cluster nodes."
read -p "Are you sure? (yes/no): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
  echo "Aborted."
  exit 0
fi

echo "=== Deleting cluster nodes ==="
for server in $(hcloud server list -o noheader -o columns=name | grep "^${CLUSTER_NAME}-" | grep -v bastion); do
  echo "  Deleting $server..."
  hcloud server delete "$server"
done

rm -f ~/.kube/"$CLUSTER_NAME"

echo "Done."
hcloud server list
