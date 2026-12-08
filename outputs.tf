# ============================================================================
# ROOT MODULE - Outputs
# ============================================================================

output "sca" {
  value       = var.sca.enable ? module.sca[0].sca : null
  description = "SCA shared resources object (version, project_id, project_number, organization_id, custom_role_id, workload_identity_pool_id, workload_identity_provider_id, target_service_account_email, identity_trusted_username). null when SCA is disabled."
}

output "import_ids" {
  description = "Import IDs of the SCA resources being adopted (adopt_existing), consumed by the import blocks in examples/import. The sca map holds a single \"this\" entry with the import IDs, or is empty when SCA is not adopted, so its import blocks do nothing."
  value = {
    sca = var.sca.enable ? module.sca[0].import_ids : {}
  }
}
