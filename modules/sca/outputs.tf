# ============================================================================
# SCA SHARED RESOURCES MODULE - Outputs
# ============================================================================

output "sca" {
  description = "SCA shared resources consumed by the scope modules (e.g. terraform-gcp-cce-organization) as sca.shared_resources"
  value = {
    version                       = local.service_version
    project_id                    = var.project_id
    project_number                = data.google_project.project.number
    organization_id               = var.organization_id
    custom_role_id                = google_organization_iam_custom_role.sca_role.id
    workload_identity_pool_id     = google_iam_workload_identity_pool.sca_pool.workload_identity_pool_id
    workload_identity_provider_id = google_iam_workload_identity_pool_provider.sca_provider.workload_identity_pool_provider_id
    target_service_account_email  = google_service_account.sca_sa.email
    identity_trusted_username     = local.identity_username
  }
}

output "import_ids" {
  description = "Import IDs of the existing SCA resources, keyed \"this\"; empty when the resources are not adopted. Consumed by the import blocks in examples/import."
  value = {
    for key in local.adopted ? ["this"] : [] : key => {
      cloudresourcemanager_api = "${var.project_id}/cloudresourcemanager.googleapis.com"
      iam_api                  = "${var.project_id}/iam.googleapis.com"
      iamcredentials_api       = "${var.project_id}/iamcredentials.googleapis.com"
      sts_api                  = "${var.project_id}/sts.googleapis.com"
      role                     = "organizations/${var.organization_id}/roles/${local.role_id}"
      service_account          = "projects/${var.project_id}/serviceAccounts/${local.sa_id}@${var.project_id}.iam.gserviceaccount.com"
      pool                     = "projects/${var.project_id}/locations/global/workloadIdentityPools/${local.pool_id}"
      provider                 = "projects/${var.project_id}/locations/global/workloadIdentityPools/${local.pool_id}/providers/${local.provider_id}"
      token_creator            = "projects/${var.project_id}/serviceAccounts/${local.sa_id}@${var.project_id}.iam.gserviceaccount.com roles/iam.serviceAccountTokenCreator"
      workload_identity_user   = "projects/${var.project_id}/serviceAccounts/${local.sa_id}@${var.project_id}.iam.gserviceaccount.com roles/iam.workloadIdentityUser"
    }
  }
}
