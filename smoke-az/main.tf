# Smoke test for the floci-az standard: stand up the Azure control-plane
# resources that decide whether floci-az can run the Phoenix Azure arc —
# a Management Group (the landing-zone hierarchy, Azure's OU equivalent) and a
# Resource Group (the basic ARM write path). Applied against floci-az; proves
# the emulator + the provider gate work before wiring the real Azure roots.

# The tenant root management group (real Azure pre-creates it; floci-az doesn't,
# so the smoke seeds it, then parents the hierarchy under it explicitly).
resource "azurerm_management_group" "root" {
  name         = var.tenant_id
  display_name = "Tenant Root Group"
}

resource "azurerm_management_group" "platform" {
  display_name               = "phoenix-platform"
  parent_management_group_id = azurerm_management_group.root.id
}

resource "azurerm_management_group" "workloads" {
  display_name               = "phoenix-workloads"
  parent_management_group_id = azurerm_management_group.platform.id
}

resource "azurerm_resource_group" "smoke" {
  name     = "phoenix-smoke-rg"
  location = var.location
}

output "platform_mg_id" {
  value = azurerm_management_group.platform.id
}

output "workloads_mg_id" {
  value = azurerm_management_group.workloads.id
}

output "resource_group" {
  value = azurerm_resource_group.smoke.name
}
