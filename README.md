# Hetzner K3s Cluster

Private K3s cluster on Hetzner Cloud with WireGuard VPN access. All cluster nodes run on a private network without public IPs.

## Architecture

```
Mac (10.8.0.2) ←WireGuard→ Bastion (public IP, 10.0.0.254) ←private net→ Cluster nodes
                                 NAT gateway                              (no public IP)
```

## Prerequisites

- `terraform`, `hcloud`, `hetzner-k3s` (>= 2.4.x), `wg` (wireguard-tools)
- SSH key at `~/.ssh/id_rsa`
- Hetzner Cloud API token

## Configuration

Copy `.env.example` to `.env` and fill in your values:

```bash
cp .env.example .env
vim .env
```

## Usage

```bash
# 1. Create bastion + VPN
cd 01-bastion && bash setup.sh

# 2. Create K3s cluster
cd 02-cluster && bash setup.sh

# 3. Use cluster
KUBECONFIG=~/.kube/$CLUSTER_NAME kubectl get nodes
```

## Teardown

```bash
# Delete cluster nodes
cd 02-cluster && bash delete.sh

# Delete bastion + network
cd 01-bastion && bash teardown.sh
```

## VPN

```bash
# Connect
sudo wg-quick up 01-bastion/generated/wg-client.conf

# Disconnect
sudo wg-quick down 01-bastion/generated/wg-client.conf
```

## Structure

```
.env                  # Token + cluster name (gitignored)
01-bastion/           # Network, bastion, WireGuard VPN, NAT gateway
02-cluster/           # K3s cluster via hetzner-k3s
```

## Credits

Cluster provisioning powered by [hetzner-k3s](https://github.com/vitobotta/hetzner-k3s) by [Vito Botta](https://github.com/vitobotta).
