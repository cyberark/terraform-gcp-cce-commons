# ============================================================================
# EXAMPLE sca_organization_onboarding - Variables
# ============================================================================

variable "project_id" {
  description = "GCP deployment project ID. The SCA service account and Workload Identity pool are created in this project."
  type        = string
}

variable "organization_id" {
  description = "GCP organization ID (numeric, for example 123456789012)"
  type        = string
}

# This example enables SCA by default; the module's own default is false.
variable "sca" {
  description = "SCA configuration. Set enable = false to offboard SCA."
  type = object({
    enable = optional(bool, true)
  })
  nullable = false
  default  = { enable = true }
}
