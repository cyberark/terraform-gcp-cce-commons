# ============================================================================
# EXAMPLE sca_organization_onboarding - Outputs
# ============================================================================

output "sca_shared_resources" {
  value       = module.cce_gcp_shared.sca
  description = "SCA shared resources from this module (passed to the scope modules as sca.shared_resources)"
}

output "organization_onboarding_id" {
  value       = module.cce_gcp_organization.organization_onboarding_id
  description = "The ID of the organization onboarding resource"
}
