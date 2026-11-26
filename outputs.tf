output "hub_gateway_public_ip" {
  value = azurerm_public_ip.hub_gw.ip_address
}

output "onprem_gateway_public_ip" {
  value = azurerm_public_ip.onprem_gw.ip_address
}

output "vm_hub_private_ip" {
  value = azurerm_network_interface.hub_vm.private_ip_address
}

output "vm_onprem_private_ip" {
  value = azurerm_network_interface.onprem_vm.private_ip_address
}

# Commande de test : ping de vm-hub vers vm-onprem à travers le tunnel
output "test_ping_command" {
  value = "az vm run-command invoke -g rg-hybrid-hub -n vm-hub --command-id RunShellScript --scripts 'ping -c 4 ${azurerm_network_interface.onprem_vm.private_ip_address}'"
}