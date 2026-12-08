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
  # Configured through the IDSEC_* environment variables. See the README of the module.
}

# Bring SCA shared resources that already exist (for example created by the Standard onboarding)
# under this module, without recreating or renaming anything.
#
# adopt_existing tells the module that the resources exist and what they are called.
# The one-time import blocks in imports.tf then take them over on the next apply.
# Keep this block after the import: the module keeps resolving the resource names from it.
module "cce_gcp_shared" {
  source          = "cyberark/cce-commons/gcp"
  version         = "0.1.1"
  project_id      = var.project_id
  organization_id = var.organization_id

  sca = {
    enable = true
  }

  adopt_existing = {
    enabled = true

    # The 8-hex suffix of the existing resources (sca-account-<suffix>, sca-wif-pool-<suffix>, ...).
    # Omit it if you set every name in names.sca.
    overrides = {
      sca_suffix = var.sca_suffix
    }

    # Only for names that do not follow the module naming convention, for example:
    # names = {
    #   sca = {
    #     service_account_id = "my-sca-sa"
    #     pool_id            = "my-sca-pool"
    #     provider_id        = "my-sca-provider"
    #     role_id            = "my_sca_role"
    #     identity_username  = "SCA_ISOLATED_SYSTEM_USER_FOR_GCP_0BC99323"
    #   }
    # }
  }
}

# Pass the adopted resources to the scope module as usual (see examples/sca_organization_onboarding).
