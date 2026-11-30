output "vm_public_ip" {
  description = "Public IP address of the Azure VM"
  value       = azurerm_public_ip.public_ip.ip_address
}

output "app_url" {
  description = "Frontend URL"
  value       = "http://${azurerm_public_ip.public_ip.ip_address}:5173"
}
