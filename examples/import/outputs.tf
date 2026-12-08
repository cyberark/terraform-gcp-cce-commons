output "sca_shared_resources" {
  description = "SCA shared resources (pass to the scope module as sca.shared_resources)"
  value       = module.cce_gcp_shared.sca
}
