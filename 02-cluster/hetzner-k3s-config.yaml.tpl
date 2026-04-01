hetzner_token: __HCLOUD_TOKEN__
cluster_name: __CLUSTER_NAME__
kubeconfig_path: "~/.kube/__CLUSTER_NAME__"
k3s_version: v1.32.0+k3s1
image: ubuntu-22.04
protect_against_deletion: false

networking:
  ssh:
    public_key_path: "~/.ssh/id_rsa.pub"
    private_key_path: "~/.ssh/id_rsa"
    use_private_ip: true
  allowed_networks:
    ssh: [0.0.0.0/0]
    api: [0.0.0.0/0]

  public_network:
    ipv4: false
    ipv6: false

  private_network:
    enabled: true
    subnet: 10.0.0.0/16
    existing_network_name: __CLUSTER_NAME__

create_load_balancer_for_the_kubernetes_api: false

additional_pre_k3s_commands:
  - ip route add default via 10.0.0.1 dev enp7s0 || true
  - printf "[Resolve]\nDNS=185.12.64.2 185.12.64.1" > /etc/systemd/resolved.conf
  - systemctl restart systemd-resolved

masters_pool:
  instance_type: cx23
  instance_count: 3
  locations: [fsn1, fsn1, fsn1]

worker_node_pools:
- name: big-nodes
  instance_type: cx43
  instance_count: 3
  location: fsn1
