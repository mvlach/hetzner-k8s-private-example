variable "cluster_name" {
  type = string
}

variable "location" {
  type = string
}

variable "server_type" {
  type = string
}

variable "network_id" {
  type = number
}

variable "subnet_id" {
  type = string
}

variable "private_ip" {
  type = string
}

variable "network_cidr" {
  type = string
}

variable "ssh_public_key_path" {
  type = string
}

variable "firewall_id" {
  type = number
}

variable "wg_server_private_key" {
  type      = string
  sensitive = true
}

variable "wg_client_public_key" {
  type = string
}
