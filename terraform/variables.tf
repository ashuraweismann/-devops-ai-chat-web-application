variable "resource_group_name" {
  description = "Azure Resource Group name"
  type        = string
  default     = "rg-devops-ai-chat"
}

variable "location" {
  description = "Azure region (e.g., southeastasia, eastus, centralindia)"
  type        = string
  default     = "southeastasia"
}

variable "prefix" {
  description = "Resource name prefix"
  type        = string
  default     = "devops-ai-chat"
}

variable "vm_size" {
  description = "Azure VM size (Standard_B2s = 2 vCPU / 4 GB RAM)"
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  description = "SSH admin username on the Ubuntu VM"
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key" {
  description = "SSH public key for VM access (passed via TF_VAR_ssh_public_key)"
  type        = string
}
