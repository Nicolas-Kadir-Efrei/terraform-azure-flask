output "resource_group_name" {
  value = azurerm_resource_group.rg.name
}

output "vm_public_ip" {
  value = azurerm_public_ip.public_ip.ip_address
}

output "app_url" {
  value = "http://${azurerm_public_ip.public_ip.ip_address}:${var.app_port}"
}

output "storage_account_name" {
  value = azurerm_storage_account.storage.name
}

output "storage_container_name" {
  value = azurerm_storage_container.container.name
}