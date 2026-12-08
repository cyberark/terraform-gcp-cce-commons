# ============================================================================
# ROOT MODULE - Variables
# ============================================================================

variable "project_id" {
  description = "Google Cloud deployment project ID. The service accounts and Workload Identity pools for every enabled service are created in this project."
  type        = string

  validation {
    condition     = can(regex("^([a-z0-9.-]+:)?[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "project_id must be a Google Cloud project ID (6-30 characters: lowercase letters, digits and hyphens, starting with a letter), not a project number."
  }
}

variable "organization_id" {
  description = "Google Cloud organization ID (numeric, for example 123456789012). The custom roles are created at the organization level."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.organization_id))
    error_message = "organization_id must be a numeric Google Cloud organization ID (not a project ID)."
  }
}

variable "sca" {
  description = "SCA shared resources configuration. When enable is true, this module creates the SCA custom role, service account, WIF pool and OIDC provider. The scope module (for example terraform-gcp-cce-organization) binds the role and registers SCA with CCE."
  type = object({
    enable = optional(bool, false)
  })
  nullable = false
  default  = { enable = false }
}

variable "adopt_existing" {
  description = <<-EOT
    Adopt SCA shared resources that already exist (for example created by the Standard onboarding or by an earlier
    deployment), so the module reuses their names instead of generating new ones. The module does not import
    anything itself: copy the import blocks from examples/import into your root configuration, run apply once,
    then delete them. Applies only when sca.enable is true.
    Names come from, in order: names.sca (exact names, for resources that do not follow the module naming
    convention) and the naming convention applied to overrides.sca_suffix (the 8-hex suffix of the existing
    resources, for example 0bc99323 for sca-account-0bc99323). The plan fails and lists any name it cannot resolve.
    names.sca.identity_username is the isolated SCA username the resources were created with; when omitted it is
    derived from the tenant and organization IDs.
    Keep this block in place after adoption: resource names keep resolving from it.
  EOT
  type = object({
    enabled = optional(bool, false)
    overrides = optional(object({
      sca_suffix = optional(string)
    }), {})
    names = optional(object({
      sca = optional(object({
        service_account_id = optional(string)
        pool_id            = optional(string)
        provider_id        = optional(string)
        role_id            = optional(string)
        identity_username  = optional(string)
      }), {})
    }), {})
  })
  nullable = false
  default  = {}

  validation {
    condition     = var.adopt_existing.overrides.sca_suffix == null || can(regex("^[0-9a-f]{8}$", var.adopt_existing.overrides.sca_suffix))
    error_message = "adopt_existing.overrides.sca_suffix must be the 8-character lowercase hex suffix of the existing SCA resources."
  }
}
