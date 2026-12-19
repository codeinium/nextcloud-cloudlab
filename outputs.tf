output "vm_public_ip" {
  description = "Публичный IPv4-адрес виртуальной машины"
  value       = yandex_compute_instance.nextcloud.network_interface[0].nat_ip_address
}

output "nextcloud_domain" {
  description = "Домен Nextcloud"
  value       = local.domain
}
