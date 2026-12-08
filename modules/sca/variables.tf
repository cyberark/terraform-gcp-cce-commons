# ============================================================================
# SCA SHARED RESOURCES MODULE - Variables
# ============================================================================

variable "project_id" {
  description = "GCP deployment project ID. The SCA service account and Workload Identity pool are created in this project."
  type        = string
}

variable "organization_id" {
  description = "GCP Organization ID (numeric). The SCA custom role is created at the organization level."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.organization_id))
    error_message = "organization_id must be the numeric GCP organization ID."
  }
}

variable "sca_service" {
  description = "SCA WIF configuration. identity_app_issuer and identity_app_audience are fetched from idsec_cce_gcp_identity_params. TenantId is the Idira tenant ID, used to build the isolated WIF subject username."
  type = object({
    identity_app_issuer   = string
    identity_app_audience = string
    TenantId              = string
  })
  nullable = false

  # All fields are issued by the Idira tenant, never customer-supplied.
  validation {
    condition     = can(regex("^https://", var.sca_service.identity_app_issuer))
    error_message = "sca_service.identity_app_issuer must be an https:// OIDC issuer URL."
  }

  validation {
    condition     = length(var.sca_service.identity_app_audience) > 0
    error_message = "sca_service.identity_app_audience must be non-empty."
  }

  validation {
    condition     = can(regex("(?i)^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.sca_service.TenantId))
    error_message = "sca_service.TenantId must be a UUID - it's required to build the isolated WIF subject username."
  }
}

variable "existing" {
  description = "Already-deployed SCA resources to adopt. When set, these names are used instead of generated ones and the resources' import IDs are exposed in the import_ids output. suffix is the suffix of resources that follow the module naming convention; the other fields set exact names and take precedence. identity_username is the isolated username the resources were created with (derived when omitted)."
  type = object({
    suffix             = optional(string)
    service_account_id = optional(string)
    pool_id            = optional(string)
    provider_id        = optional(string)
    role_id            = optional(string)
    identity_username  = optional(string)
  })
  default = null
}
