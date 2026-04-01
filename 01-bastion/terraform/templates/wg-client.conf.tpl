[Interface]
PrivateKey = ${client_private_key}
Address = 10.8.0.2/24

[Peer]
PublicKey = ${server_public_key}
Endpoint = ${bastion_public_ip}:51820
AllowedIPs = 10.0.0.0/16, 10.8.0.0/24
PersistentKeepalive = 25
