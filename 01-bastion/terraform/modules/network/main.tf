resource "hcloud_network" "cluster" {
  name     = var.cluster_name
  ip_range = var.network_cidr
}

resource "hcloud_network_subnet" "cluster" {
  network_id   = hcloud_network.cluster.id
  type         = "server"
  network_zone = "eu-central"
  ip_range     = var.network_cidr
}

resource "hcloud_network_route" "nat" {
  network_id  = hcloud_network.cluster.id
  destination = "0.0.0.0/0"
  gateway     = var.bastion_private_ip

  depends_on = [hcloud_network_subnet.cluster]
}
