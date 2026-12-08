# ============================================================================
# ROOT MODULE - Resources
# ============================================================================

terraform {
  required_version = ">= 1.8.5"
  required_providers {
    idsec = {
      source  = "cyberark/idsec"
      version = "~> 0.16.0"
    }
  }
}

locals {
  at_least_1_service_enabled = var.sca.enable
}

# Fetch the per-service WIF identity parameters and the tenant ID from the Idira tenant.
# Only read when a service is enabled.
data "idsec_cce_gcp_identity_params" "get_wif_data" {
  count = local.at_least_1_service_enabled ? 1 : 0

  lifecycle {
    postcondition {
      condition     = !var.sca.enable || contains(keys(self.identity_params), "sca")
      error_message = "The Idira tenant returned no SCA identity parameters (identity_params[\"sca\"]). Make sure SCA is activated for GCP on the tenant."
    }
  }
}

locals {
  sca_wif_data = var.sca.enable ? data.idsec_cce_gcp_identity_params.get_wif_data[0].identity_params["sca"] : null
  tenant_id    = local.at_least_1_service_enabled ? data.idsec_cce_gcp_identity_params.get_wif_data[0].tenant_id : null
}

module "sca" {
  source          = "./modules/sca"
  count           = var.sca.enable ? 1 : 0
  project_id      = var.project_id
  organization_id = var.organization_id
  existing = var.adopt_existing.enabled ? {
    suffix             = var.adopt_existing.overrides.sca_suffix
    service_account_id = var.adopt_existing.names.sca.service_account_id
    pool_id            = var.adopt_existing.names.sca.pool_id
    provider_id        = var.adopt_existing.names.sca.provider_id
    role_id            = var.adopt_existing.names.sca.role_id
    identity_username  = var.adopt_existing.names.sca.identity_username
  } : null
  sca_service = {
    identity_app_issuer   = local.sca_wif_data["identity_app_issuer"]
    identity_app_audience = local.sca_wif_data["identity_app_audience"]
    TenantId              = local.tenant_id
  }
}
