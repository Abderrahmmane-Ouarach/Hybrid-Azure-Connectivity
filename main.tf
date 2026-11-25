# ---------- Hub Azure ----------
resource "azurerm_resource_group" "hub" {
  name     = "rg-hybrid-hub"
  location = var.location_hub
}

resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  address_space       = ["10.10.0.0/16"]
}

resource "azurerm_subnet" "hub_workload" {
  name                 = "snet-workload"
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.10.1.0/24"]
}

resource "azurerm_subnet" "hub_gateway" {
  name                 = "GatewaySubnet" 
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.10.255.0/27"]
}

# ---------- "On-prem" simulé ----------
resource "azurerm_resource_group" "onprem" {
  name     = "rg-hybrid-onprem"
  location = var.location_onprem
}

resource "azurerm_virtual_network" "onprem" {
  name                = "vnet-onprem"
  location            = azurerm_resource_group.onprem.location
  resource_group_name = azurerm_resource_group.onprem.name
  address_space       = ["192.168.0.0/16"]
}

resource "azurerm_subnet" "onprem_lan" {
  name                 = "snet-lan"
  resource_group_name  = azurerm_resource_group.onprem.name
  virtual_network_name = azurerm_virtual_network.onprem.name
  address_prefixes     = ["192.168.1.0/24"]
}

resource "azurerm_subnet" "onprem_gateway" {
  name                 = "GatewaySubnet"
  resource_group_name  = azurerm_resource_group.onprem.name
  virtual_network_name = azurerm_virtual_network.onprem.name
  address_prefixes     = ["192.168.255.0/27"]
}
