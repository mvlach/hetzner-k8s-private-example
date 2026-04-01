# SSH key - look up user's key if it already exists in Hetzner
data "hcloud_ssh_keys" "all" {}

locals {
  user_pub_key     = trimspace(file(pathexpand(var.ssh_public_key_path)))
  user_pub_key_b64 = split(" ", local.user_pub_key)[1]
  existing_user_key = [
    for k in data.hcloud_ssh_keys.all.ssh_keys : k
    if contains(split(" ", trimspace(k.public_key)), local.user_pub_key_b64)
  ]
  existing_bastion_key = [
    for k in data.hcloud_ssh_keys.all.ssh_keys : k
    if k.name == "${var.cluster_name}-bastion"
  ]
}

resource "hcloud_ssh_key" "user" {
  count      = length(local.existing_user_key) > 0 ? 0 : 1
  name       = var.cluster_name
  public_key = local.user_pub_key
}

# SSH key - bastion's own key (for provisioning cluster nodes later)
resource "tls_private_key" "bastion" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "hcloud_ssh_key" "bastion" {
  count      = length(local.existing_bastion_key) > 0 ? 0 : 1
  name       = "${var.cluster_name}-bastion"
  public_key = tls_private_key.bastion.public_key_openssh
}

locals {
  user_ssh_key_id = length(local.existing_user_key) > 0 ? local.existing_user_key[0].id : hcloud_ssh_key.user[0].id
}

# Bastion server
resource "hcloud_server" "bastion" {
  name         = "${var.cluster_name}-bastion"
  server_type  = var.server_type
  image        = "ubuntu-24.04"
  location     = var.location
  ssh_keys     = [local.user_ssh_key_id]
  firewall_ids = [var.firewall_id]

  user_data = templatefile("${path.module}/cloud-init.yaml", {
    network_cidr          = var.network_cidr
    bastion_private_key   = tls_private_key.bastion.private_key_openssh
    bastion_public_key    = tls_private_key.bastion.public_key_openssh
    wg_server_private_key = var.wg_server_private_key
    wg_client_public_key  = var.wg_client_public_key
  })
}

# Attach bastion to private network
resource "hcloud_server_network" "bastion" {
  server_id  = hcloud_server.bastion.id
  network_id = var.network_id
  ip         = var.private_ip

  depends_on = [var.subnet_id]
}
