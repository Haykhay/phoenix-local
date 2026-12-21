# Smoke test for the floci-az standard: prove the Azure ARM control plane works
# end to end through the azurerm provider gate — auth, TLS to the emulator, the
# metadata endpoint, and a create/read round-trip. A Resource Group is the
# simplest reliable ARM write; a subscription data source is the read path.
#
# Management-group vending (the landing-zone hierarchy) is deferred to AZ-1:
# azurerm always parents a new management group to the tenant root group, which
# real Azure pre-creates but floci-az does not yet seed — AZ-1 owns seeding that
# root (or using floci-az's mechanism) as part of the Azure landing zone.

data "azurerm_subscription" "current" {}

resource "azurerm_resource_group" "smoke" {
  name     = "phoenix-smoke-rg"
  location = var.location
}

output "subscription_id" {
  value = data.azurerm_subscription.current.subscription_id
}

output "resource_group" {
  value = azurerm_resource_group.smoke.name
}

output "resource_group_id" {
  value = azurerm_resource_group.smoke.id
}
