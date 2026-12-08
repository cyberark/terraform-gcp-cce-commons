# ============================================================================
# SCA SHARED RESOURCES MODULE - Resources
# Custom role, service account and Workload Identity Federation for SCA.
# The org-level binding of the role to the service account is done by the
# scope module (terraform-gcp-cce-organization/modules/sca).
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
    random = {
      source  = "hashicorp/random"
      version = ">= 3.0"
    }
  }
}

resource "random_id" "sca_suffix" {
  byte_length = 4
}

locals {
  # Version of the SCA service resources this module creates. Must match the SCA version registered by
  # terraform-gcp-cce-organization, which verifies it through the `version` field of the sca output.
  service_version = "0.0.1"

  # Adopting existing resources (var.existing): names come from, in order, the exact names supplied by
  # the caller and the naming convention applied to the suffix of the existing resources. The generated
  # suffix is not used for adopted resources.
  adopted = var.existing != null
  suffix  = local.adopted ? var.existing.suffix : random_id.sca_suffix.hex
  label   = coalesce(local.suffix, "adopted")

  # GCP ID limits: SA 6-30, pool/provider 4-32, role max 64 (here 20, 21, 21 and 24 with the 8-hex suffix)
  resolved_sa_id       = try(coalesce(try(var.existing.service_account_id, null), local.suffix == null ? null : "sca-account-${local.suffix}"), null)
  resolved_pool_id     = try(coalesce(try(var.existing.pool_id, null), local.suffix == null ? null : "sca-wif-pool-${local.suffix}"), null)
  resolved_provider_id = try(coalesce(try(var.existing.provider_id, null), local.suffix == null ? null : "sca-identity-${local.suffix}"), null)

  # Custom role ids only allow [a-zA-Z0-9_] (GCP role_id must match [a-zA-Z0-9_]+)
  resolved_role_id = try(coalesce(try(var.existing.role_id, null), local.suffix == null ? null : "sca_custom_role_${local.suffix}"), null)

  # The resources need non-null IDs to be planned; an unresolved name is reported by the precondition below
  sa_id       = coalesce(local.resolved_sa_id, "unresolved")
  pool_id     = coalesce(local.resolved_pool_id, "unresolved")
  provider_id = coalesce(local.resolved_provider_id, "unresolved")
  role_id     = coalesce(local.resolved_role_id, "unresolved")

  # Names an adopted deployment could not resolve (no suffix and no exact name)
  unresolved = [
    for name, value in {
      service_account_id = local.resolved_sa_id
      pool_id            = local.resolved_pool_id
      provider_id        = local.resolved_provider_id
      role_id            = local.resolved_role_id
    } : name if local.adopted && value == null
  ]

  # Must be uppercase: the Idira tenant issues the system user's name in the JWT `sub` claim
  # in uppercase, and GCP matches the WIF principal subject case-sensitively.
  # e.g. SCA_ISOLATED_SYSTEM_USER_FOR_GCP_0BC99323
  # An adopted deployment may keep the username it was onboarded with (var.existing.identity_username).
  identity_username = try(coalesce(try(var.existing.identity_username, null), local.derived_identity_username), null)

  derived_identity_username = "SCA_ISOLATED_SYSTEM_USER_FOR_GCP_${upper(substr(var.sca_service.TenantId, -4, 4))}${substr(var.organization_id, -4, 4)}"

  # Permission set mirrors the Standard SCA onboarding (SCA.sh manual onboarding).
  # The setIamPolicy permissions let SCA grant and revoke just-in-time access on the
  # organization, folders and projects, which is effectively organization-wide IAM admin.
  sca_permissions = [
    "iam.roles.get",
    "iam.roles.list",
    "resourcemanager.projects.getIamPolicy",
    "resourcemanager.projects.setIamPolicy",
    "resourcemanager.projects.list",
    "resourcemanager.folders.getIamPolicy",
    "resourcemanager.folders.get",
    "resourcemanager.folders.list",
    "resourcemanager.hierarchyNodes.listTagBindings",
    "resourcemanager.projects.get",
    "resourcemanager.tagKeys.get",
    "resourcemanager.tagKeys.list",
    "resourcemanager.tagValues.list",
    "resourcemanager.organizations.getIamPolicy",
    "resourcemanager.organizations.setIamPolicy",
    "resourcemanager.organizations.get",
    "resourcemanager.folders.setIamPolicy",
  ]
}

# ---------------------------------------------------------------------------
# Enable Project APIs
# ---------------------------------------------------------------------------
resource "google_project_service" "cloudresourcemanager" {
  project            = var.project_id
  service            = "cloudresourcemanager.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "iam" {
  project            = var.project_id
  service            = "iam.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "iamcredentials" {
  project            = var.project_id
  service            = "iamcredentials.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "sts" {
  project            = var.project_id
  service            = "sts.googleapis.com"
  disable_on_destroy = false
}

data "google_project" "project" {
  project_id = var.project_id

  depends_on = [google_project_service.cloudresourcemanager]

  lifecycle {
    precondition {
      condition     = length(local.unresolved) == 0
      error_message = "adopt_existing could not resolve these SCA names: ${join(", ", local.unresolved)}. Set adopt_existing.overrides.sca_suffix (names follow the module convention), or set them in adopt_existing.names.sca."
    }
  }
}

# ---------------------------------------------------------------------------
# 1. Custom IAM role at the organization level
# ---------------------------------------------------------------------------
resource "google_organization_iam_custom_role" "sca_role" {
  provider    = google-beta
  role_id     = local.role_id
  org_id      = var.organization_id
  title       = "SCA Custom Role ${local.label}"
  description = "Allows SCA to read the resource hierarchy and tags and to manage IAM policies on the organization, folders and projects"
  permissions = local.sca_permissions

  depends_on = [google_project_service.iam, google_project_service.cloudresourcemanager]
}

# ---------------------------------------------------------------------------
# 2. Service account in the deployment project
# ---------------------------------------------------------------------------
resource "google_service_account" "sca_sa" {
  account_id   = local.sa_id
  display_name = "SCA Service Account ${local.label}"
  project      = var.project_id

  depends_on = [google_project_service.iam]
}

# ---------------------------------------------------------------------------
# 3. Workload identity pool
# ---------------------------------------------------------------------------
resource "google_iam_workload_identity_pool" "sca_pool" {
  workload_identity_pool_id = local.pool_id
  display_name              = "SCA Identity pool ${local.label}"
  description               = "SCA Workload Identity Pool"
  project                   = var.project_id

  depends_on = [google_project_service.iam]
}

# ---------------------------------------------------------------------------
# 4. OIDC identity provider in the pool
# ---------------------------------------------------------------------------
resource "google_iam_workload_identity_pool_provider" "sca_provider" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.sca_pool.workload_identity_pool_id
  workload_identity_pool_provider_id = local.provider_id
  display_name                       = "SCA Identity ${local.label}"
  description                        = "SCA OIDC Identity Provider"
  project                            = var.project_id

  attribute_mapping = {
    "google.subject" = "assertion.sub"
  }

  # Defense in depth: the service account bindings below already require this exact subject
  attribute_condition = "assertion.sub == '${local.identity_username}'"

  oidc {
    issuer_uri        = var.sca_service.identity_app_issuer
    allowed_audiences = [var.sca_service.identity_app_audience]
  }
}

# ---------------------------------------------------------------------------
# 5. Grant serviceAccountTokenCreator to the specific federated identity subject
# ---------------------------------------------------------------------------
resource "google_service_account_iam_binding" "token_creator" {
  service_account_id = google_service_account.sca_sa.name
  role               = "roles/iam.serviceAccountTokenCreator"
  members = [
    "principal://iam.googleapis.com/projects/${data.google_project.project.number}/locations/global/workloadIdentityPools/${local.pool_id}/subject/${local.identity_username}"
  ]

  depends_on = [
    google_iam_workload_identity_pool.sca_pool,
    google_project_service.iamcredentials,
    google_project_service.sts,
  ]
}

# ---------------------------------------------------------------------------
# 6. Grant workloadIdentityUser to the specific federated identity subject
# ---------------------------------------------------------------------------
resource "google_service_account_iam_binding" "workload_identity_user" {
  service_account_id = google_service_account.sca_sa.name
  role               = "roles/iam.workloadIdentityUser"
  members = [
    "principal://iam.googleapis.com/projects/${data.google_project.project.number}/locations/global/workloadIdentityPools/${local.pool_id}/subject/${local.identity_username}"
  ]

  depends_on = [
    google_iam_workload_identity_pool.sca_pool,
    google_project_service.iamcredentials,
    google_project_service.sts,
  ]
}
