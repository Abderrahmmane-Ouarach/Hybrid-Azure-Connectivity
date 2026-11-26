# =====================================================================
# 1. LE CŒUR : le tunnel VPN Site-to-Site
#    passerelle <-> Local Network Gateway <-> connexion (clé partagée)
# =====================================================================

# Chaque passerelle est une extrémité du tunnel
resource "azurerm_virtual_network_gateway" "hub" {
  name                = "gw-hub"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  type                = "Vpn"
  vpn_type            = "RouteBased"
  sku                 = var.gateway_sku
  generation          = "Generation1"
  active_active       = false
  enable_bgp          = false

  ip_configuration {
    name                          = "gwip"
    public_ip_address_id          = azurerm_public_ip.hub_gw.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.hub_gateway.id
  }
}

resource "azurerm_virtual_network_gateway" "onprem" {
  name                = "gw-onprem"
  location            = azurerm_resource_group.onprem.location
  resource_group_name = azurerm_resource_group.onprem.name
  type                = "Vpn"
  vpn_type            = "RouteBased"
  sku                 = var.gateway_sku
  generation          = "Generation1"
  active_active       = false
  enable_bgp          = false

  ip_configuration {
    name                          = "gwip"
    public_ip_address_id          = azurerm_public_ip.onprem_gw.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.onprem_gateway.id
  }
}

# Local Network Gateway = "fiche de description" de l'AUTRE site
# (son IP publique + ses plages d'adresses)
resource "azurerm_local_network_gateway" "onprem_seen_from_hub" {
  name                = "lng-onprem"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  gateway_address     = azurerm_public_ip.onprem_gw.ip_address
  address_space       = [var.onprem_cidr]
}

resource "azurerm_local_network_gateway" "hub_seen_from_onprem" {
  name                = "lng-hub"
  location            = azurerm_resource_group.onprem.location
  resource_group_name = azurerm_resource_group.onprem.name
  gateway_address     = azurerm_public_ip.hub_gw.ip_address
  address_space       = [var.hub_cidr]
}

# Connexions : relient une passerelle à un LNG, avec la MÊME clé des deux côtés
resource "azurerm_virtual_network_gateway_connection" "hub_to_onprem" {
  name                       = "cn-hub-to-onprem"
  location                   = azurerm_resource_group.hub.location
  resource_group_name        = azurerm_resource_group.hub.name
  type                       = "IPsec"
  virtual_network_gateway_id = azurerm_virtual_network_gateway.hub.id
  local_network_gateway_id   = azurerm_local_network_gateway.onprem_seen_from_hub.id
  shared_key                 = var.shared_key
}

resource "azurerm_virtual_network_gateway_connection" "onprem_to_hub" {
  name                       = "cn-onprem-to-hub"
  location                   = azurerm_resource_group.onprem.location
  resource_group_name        = azurerm_resource_group.onprem.name
  type                       = "IPsec"
  virtual_network_gateway_id = azurerm_virtual_network_gateway.onprem.id
  local_network_gateway_id   = azurerm_local_network_gateway.hub_seen_from_onprem.id
  shared_key                 = var.shared_key
}

# =====================================================================
# 2. LES DÉPENDANCES : groupes de ressources, réseaux, IP publiques
# =====================================================================

resource "azurerm_resource_group" "hub" {
  name     = "rg-hybrid-hub"
  location = var.hub_location
}

resource "azurerm_resource_group" "onprem" {
  name     = "rg-hybrid-onprem"
  location = var.onprem_location
}

resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  address_space       = [var.hub_cidr]
}

resource "azurerm_virtual_network" "onprem" {
  name                = "vnet-onprem"
  location            = azurerm_resource_group.onprem.location
  resource_group_name = azurerm_resource_group.onprem.name
  address_space       = [var.onprem_cidr]
}

# Le nom "GatewaySubnet" est obligatoire
resource "azurerm_subnet" "hub_gateway" {
  name                 = "GatewaySubnet"
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.10.255.0/27"]
}

resource "azurerm_subnet" "hub_workload" {
  name                 = "snet-workload"
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.10.1.0/24"]
}

resource "azurerm_subnet" "onprem_gateway" {
  name                 = "GatewaySubnet"
  resource_group_name  = azurerm_resource_group.onprem.name
  virtual_network_name = azurerm_virtual_network.onprem.name
  address_prefixes     = ["192.168.255.0/27"]
}

resource "azurerm_subnet" "onprem_lan" {
  name                 = "snet-lan"
  resource_group_name  = azurerm_resource_group.onprem.name
  virtual_network_name = azurerm_virtual_network.onprem.name
  address_prefixes     = ["192.168.1.0/24"]
}

# IP publiques statiques : l'adresse est connue dès la création,
# ce qui permet de remplir les LNG sans dépendance circulaire
resource "azurerm_public_ip" "hub_gw" {
  name                = "pip-gw-hub"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"]
}

resource "azurerm_public_ip" "onprem_gw" {
  name                = "pip-gw-onprem"
  location            = azurerm_resource_group.onprem.location
  resource_group_name = azurerm_resource_group.onprem.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"]
}

# =====================================================================
# 3. VMs DE TEST (sans IP publique : on les teste via le tunnel)
# =====================================================================

resource "azurerm_network_interface" "hub_vm" {
  name                = "nic-vm-hub"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.hub_workload.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface" "onprem_vm" {
  name                = "nic-vm-onprem"
  location            = azurerm_resource_group.onprem.location
  resource_group_name = azurerm_resource_group.onprem.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.onprem_lan.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_linux_virtual_machine" "hub" {
  name                            = "vm-hub"
  location                        = azurerm_resource_group.hub.location
  resource_group_name             = azurerm_resource_group.hub.name
  size                            = var.vm_size
  admin_username                  = "azureuser"
  admin_password                  = var.vm_admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.hub_vm.id]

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
}

resource "azurerm_linux_virtual_machine" "onprem" {
  name                            = "vm-onprem"
  location                        = azurerm_resource_group.onprem.location
  resource_group_name             = azurerm_resource_group.onprem.name
  size                            = var.vm_size
  admin_username                  = "azureuser"
  admin_password                  = var.vm_admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.onprem_vm.id]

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
}