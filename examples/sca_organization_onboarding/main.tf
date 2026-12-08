# ============================================================================
# EXAMPLE sca_organization_onboarding - Resources
# ============================================================================

terraform {
  required_version = ">= 1.8.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = ">= 5.0"
    }
    idsec = {
      source  = "cyberark/idsec"
      version = "~> 0.16.0"
    }
  }
}

provider "google" {
  project = var.project_id
}

provider "google-beta" {
  project = var.project_id
}

provider "idsec" {
  # Configured through the IDSEC_* environment variables. See README.md.
}

# Commons: create the SCA shared resources (custom role, service account, WIF pool and provider)
module "cce_gcp_shared" {
  source          = "cyberark/cce-commons/gcp"
  version         = "0.1.1"
  project_id      = var.project_id
  organization_id = var.organization_id

  sca = {
    enable = var.sca.enable
  }
}

# Organization: bind the SCA custom role at organization scope and register SCA with CCE
module "cce_gcp_organization" {
  source          = "cyberark/cce-organization/gcp"
  version         = "0.1.1"
  project_id      = var.project_id
  organization_id = var.organization_id
  sca = {
    enable           = var.sca.enable
    shared_resources = module.cce_gcp_shared.sca
  }
}
