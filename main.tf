# =============================================================================
# TechUStart - Servidor de desarrollo en Azure (VM Linux + Apache + app To-Do)
# =============================================================================

# -----------------------------------------------------------------------------
# 1. Configuración de Terraform: bloqueo de versiones
#    "~> 4.0" acepta 4.x pero nunca 5.0, así una versión nueva del proveedor
#    publicada en internet no rompe el script.
# -----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

# -----------------------------------------------------------------------------
# 2. Proveedor de Azure (el bloque features {} es obligatorio)
#    La suscripción se toma de la variable de entorno ARM_SUBSCRIPTION_ID.
# -----------------------------------------------------------------------------
provider "azurerm" {
  features {}
}

# -----------------------------------------------------------------------------
# 3. Grupo de recursos: contenedor lógico de todo lo que se crea aquí
# -----------------------------------------------------------------------------
resource "azurerm_resource_group" "rg" {
  name     = "rg-techustart-dev"
  location = var.azure_region

  tags = {
    proyecto = "TechUStart"
    entorno  = "desarrollo"
  }
}

# -----------------------------------------------------------------------------
# 4. Red básica: red virtual, subred e IP pública
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-techustart-dev"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_subnet" "subnet" {
  name                 = "snet-web"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "pip" {
  name                = "pip-techustart-dev"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# -----------------------------------------------------------------------------
# 5. Grupo de seguridad de red: solo se abre el puerto 80 (HTTP) entrante
# -----------------------------------------------------------------------------
resource "azurerm_network_security_group" "nsg" {
  name                = "nsg-techustart-web"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "Permitir-HTTP-80"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# -----------------------------------------------------------------------------
# 6. Interfaz de red: une la VM a la subred y a la IP pública
# -----------------------------------------------------------------------------
resource "azurerm_network_interface" "nic" {
  name                = "nic-techustart-vm"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "ipconfig-principal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id
  }
}

# Aplica las reglas del NSG a la tarjeta de red de la VM.
resource "azurerm_network_interface_security_group_association" "nic_nsg" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# -----------------------------------------------------------------------------
# 7. Máquina virtual Linux (Ubuntu Server de Canonical)
# -----------------------------------------------------------------------------

# Credenciales SSH básicas: Terraform genera el par de claves.
resource "tls_private_key" "ssh" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "vm-techustart-dev"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  size                  = var.tamano_vm
  admin_username        = "azureuser"
  network_interface_ids = [azurerm_network_interface.nic.id]

  disable_password_authentication = true

  admin_ssh_key {
    username   = "azureuser"
    public_key = tls_private_key.ssh.public_key_openssh
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # Automatización: script Bash en Base64 que instala Apache y publica la app.
  custom_data = base64encode(templatefile("${path.module}/scripts/init.sh.tftpl", {
    index_html = file("${path.module}/app/index.html")
  }))

  depends_on = [azurerm_network_interface_security_group_association.nic_nsg]
}

# -----------------------------------------------------------------------------
# 8. Salidas
# -----------------------------------------------------------------------------
output "ip_publica_vm" {
  description = "Dirección IP pública asignada a la VM."
  value       = azurerm_public_ip.pip.ip_address
}

output "url_app" {
  description = "URL de la app To-Do servida por Apache."
  value       = "http://${azurerm_public_ip.pip.ip_address}"
}

output "clave_ssh_privada" {
  description = "Clave privada SSH generada (ver con: terraform output -raw clave_ssh_privada)."
  value       = tls_private_key.ssh.private_key_openssh
  sensitive   = true
}
