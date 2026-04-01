#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
[ -f "$ROOT_DIR/.env" ] && source "$ROOT_DIR/.env"

: "${TF_VAR_hcloud_token:?Set TF_VAR_hcloud_token in .env or environment}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
GENERATED="$SCRIPT_DIR/generated"
SSH_OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10"

mkdir -p "$GENERATED"

# Step 1: Generate WireGuard keys
echo "=== [1/4] WireGuard keys ==="
if [ ! -f "$GENERATED/wg_server_private.key" ]; then
  wg genkey | tee "$GENERATED/wg_server_private.key" | wg pubkey > "$GENERATED/wg_server_public.key"
  wg genkey | tee "$GENERATED/wg_client_private.key" | wg pubkey > "$GENERATED/wg_client_public.key"
  echo "  Keys generated"
else
  echo "  Keys already exist"
fi

export TF_VAR_wg_server_private_key=$(cat "$GENERATED/wg_server_private.key")
export TF_VAR_wg_server_public_key=$(cat "$GENERATED/wg_server_public.key")
export TF_VAR_wg_client_private_key=$(cat "$GENERATED/wg_client_private.key")
export TF_VAR_wg_client_public_key=$(cat "$GENERATED/wg_client_public.key")

# Step 2: Terraform
echo "=== [2/4] Terraform ==="
cd "$SCRIPT_DIR/terraform"
terraform init -input=false
terraform apply -auto-approve

BASTION_IP=$(terraform output -raw bastion_public_ip)
cd "$SCRIPT_DIR"

# Step 3: Wait for cloud-init to finish (status may be "done" or "error")
echo "=== [3/4] Waiting for bastion cloud-init ==="
for i in $(seq 1 60); do
  STATUS=$(ssh $SSH_OPTS root@"$BASTION_IP" "cloud-init status 2>/dev/null" 2>/dev/null || echo "")
  if echo "$STATUS" | grep -qE "status: (done|error)"; then
    echo "  Cloud-init finished ($STATUS)"
    # Verify WireGuard is actually running
    if ssh $SSH_OPTS root@"$BASTION_IP" "wg show wg0" 2>/dev/null | grep -q "listening port"; then
      echo "  WireGuard is running"
      break
    else
      echo "  WARNING: WireGuard not running, check cloud-init logs"
      exit 1
    fi
  fi
  if [ "$i" -eq 60 ]; then
    echo "ERROR: cloud-init not finished after 5 minutes"
    exit 1
  fi
  echo "  waiting... ($i/60)"
  sleep 5
done

# Step 4: Configure SSH for private network
echo "=== [4/5] Configuring SSH for private network ==="
if ! grep -q "Host 10.0.0.*" ~/.ssh/config 2>/dev/null; then
  cat >> ~/.ssh/config << 'EOF'

# Hetzner private network - auto-added by 01-bastion/setup.sh
Host 10.0.0.*
  StrictHostKeyChecking no
  UserKnownHostsFile /dev/null
  LogLevel ERROR
EOF
  echo "  Added SSH config for 10.0.0.* (no host key checking)"
else
  echo "  SSH config for 10.0.0.* already exists"
fi

# Step 5: Connect WireGuard
echo "=== [5/5] Connecting WireGuard ==="
sudo wg-quick up "$GENERATED/wg-client.conf"

echo "  Testing connectivity..."
if ping -c 2 -W 3 10.0.0.254 > /dev/null 2>&1; then
  echo "  OK - bastion reachable via WireGuard"
else
  echo "  WARN - ping failed, but WireGuard may still work"
fi

echo ""
echo "========================================="
echo "  Bastion ready!"
echo "========================================="
echo ""
echo "Bastion public IP: $BASTION_IP"
echo "Bastion private IP: 10.0.0.254"
echo "Your VPN IP: 10.0.0.253"
echo ""
echo "SSH:  ssh root@$BASTION_IP"
echo "VPN:  sudo wg-quick up $GENERATED/wg-client.conf"
echo "      sudo wg-quick down $GENERATED/wg-client.conf"
