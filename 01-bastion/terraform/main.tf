provider "hcloud" {
  token = var.hcloud_token
}

module "network" {
  source             = "./modules/network"
  cluster_name       = var.cluster_name
  network_cidr       = var.network_cidr
  bastion_private_ip = var.bastion_private_ip
}

module "firewall" {
  source       = "./modules/firewall"
  cluster_name = var.cluster_name
}

module "bastion" {
  source                = "./modules/bastion"
  cluster_name          = var.cluster_name
  location              = var.location
  server_type           = var.bastion_type
  network_id            = module.network.network_id
  subnet_id             = module.network.subnet_id
  private_ip            = var.bastion_private_ip
  network_cidr          = var.network_cidr
  ssh_public_key_path   = var.ssh_public_key_path
  firewall_id           = module.firewall.bastion_firewall_id
  wg_server_private_key = var.wg_server_private_key
  wg_client_public_key  = var.wg_client_public_key
}

# Generate WireGuard client config
resource "local_file" "wg_client_config" {
  content = templatefile("${path.module}/templates/wg-client.conf.tpl", {
    client_private_key = var.wg_client_private_key
    server_public_key  = var.wg_server_public_key
    bastion_public_ip  = module.bastion.bastion_public_ip
  })
  filename        = "${path.module}/../generated/wg-client.conf"
  file_permission = "0600"
}
