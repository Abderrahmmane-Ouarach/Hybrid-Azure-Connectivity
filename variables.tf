variable "subscription_id" {
  type = string
}

variable "hub_location" {
  type    = string
  default = "francecentral"
}

variable "onprem_location" {
  type    = string
  default = "northeurope"
}

# Plages IP : elles ne doivent JAMAIS se chevaucher
variable "hub_cidr" {
  type    = string
  default = "10.10.0.0/16"
}

variable "onprem_cidr" {
  type    = string
  default = "192.168.0.0/16"
}

# SKU de la passerelle : adapte-le à ce que ton portail propose (voir le prix avant)
variable "gateway_sku" {
  type    = string
  default = "VpnGw1AZ"
}

variable "shared_key" {
  type      = string
  sensitive = true
}

variable "vm_size" {
  type    = string
  default = "Standard_B1s"
}

variable "vm_admin_password" {
  type      = string
  sensitive = true
}