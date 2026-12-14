variable "azure_region" {
  description = "Región de Azure donde se crean los recursos."
  type        = string
  default     = "eastus"
}

variable "tamano_vm" {
  description = "Tamaño de la máquina virtual (Standard_B1s es económico / capa gratuita)."
  type        = string
  default     = "Standard_B1s"
}
