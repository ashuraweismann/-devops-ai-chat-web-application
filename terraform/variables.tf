variable "resource_group_name" {
  description = "Name of the Azure Resource Group"
  type        = string
  default     = "rg-devops-ai-chat"
}

variable "location" {
  description = "Azure region to deploy resources in"
  type        = string
  default     = "indiasouthcentral"
}

variable "prefix" {
  description = "Prefix for all resource names"
  type        = string
  default     = "devops-ai-chat"
}

variable "vm_size" {
  description = "Size of the Azure Virtual Machine (Standard_B2s gives 2 vCPU and 4GB RAM)"
  type        = string
  default     = "Standard_B1s"
}

variable "admin_username" {
  description = "Admin username for the Ubuntu Virtual Machine"
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key" {
  description = "SSH Public Key content for VM authentication"
  type        = string
}
