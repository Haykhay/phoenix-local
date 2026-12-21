variable "floci_az" {
  description = "Target a local floci-az (metadata_host + dummy creds) instead of real Azure."
  type        = bool
  default     = true
}

variable "floci_az_metadata_host" {
  type    = string
  default = "localhost:4577"
}

variable "subscription_id" {
  type    = string
  default = "00000000-0000-0000-0000-000000000000"
}

variable "tenant_id" {
  type    = string
  default = "11111111-1111-1111-1111-111111111111"
}

variable "location" {
  type    = string
  default = "westeurope"
}
