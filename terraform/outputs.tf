output "resource_group_name" {
  description = "Name of the created Resource Group"
  value       = azurerm_resource_group.rg.name
}

output "vm_public_ip" {
  description = "Public IP address of the Azure Virtual Machine"
  value       = azurerm_public_ip.pip.ip_address
}

output "ssh_command" {
  description = "Command to SSH into the Azure Virtual Machine"
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.pip.ip_address}"
}

output "frontend_url" {
  description = "URL for the React Frontend"
  value       = "http://${azurerm_public_ip.pip.ip_address}:5175"
}

output "backend_api_url" {
  description = "URL for the Node.js Backend API"
  value       = "http://${azurerm_public_ip.pip.ip_address}:5001/api"
}
