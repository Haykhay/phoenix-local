# The floci-az provider gate: the same root targets real Azure or local
# floci-az, switched by var.floci_az. Against floci-az the azurerm provider is
# pointed at the emulator via metadata_host and given dummy creds; registration
# and provider/resource-provider checks are skipped.
provider "azurerm" {
  features {}

  subscription_id = var.subscription_id
  tenant_id       = var.tenant_id

  # Local floci-az: dummy auth + point ARM at the emulator.
  client_id     = var.floci_az ? "22222222-2222-2222-2222-222222222222" : null
  client_secret = var.floci_az ? "floci-az-dummy-secret" : null
  # azurerm prepends https:// — metadata_host is bare host:port. floci-az serves
  # HTTP+HTTPS on the same port (protocol-sniffing), so TLS to it works.
  metadata_host                   = var.floci_az ? var.floci_az_metadata_host : null
  resource_provider_registrations = var.floci_az ? "none" : null
}
