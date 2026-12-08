variable "project_id" {
  description = "GCP hub project ID that holds the existing SCA resources"
  type        = string
}

variable "organization_id" {
  description = "GCP organization ID (numeric, for example 723733199607)"
  type        = string
}

variable "sca_suffix" {
  description = "8-hex suffix of the existing SCA resources (sca-account-<suffix>). Null when every name is set in adopt_existing.names.sca."
  type        = string
  default     = null
}
