# ============================================================================
# ONE-TIME IMPORT BLOCKS - copy this file next to your module call
# ============================================================================
#
# These blocks hand the existing SCA resources over to the module "cce_gcp_shared" in main.tf.
#
#   1. Copy this file as-is into the directory that calls the module. If your module
#      block is not named "cce_gcp_shared", replace every "cce_gcp_shared" below with its name.
#   2. Run `terraform plan`: every existing resource shows "will be imported" and nothing
#      is replaced. Then run `terraform apply`.
#   3. Delete this file. The resources are now in the Terraform state, so these blocks have
#      no further effect (Terraform treats an import of a resource already in state as a
#      no-op). Keep adopt_existing in the module call.
#
# You do not need to edit the IDs: the module computes them from adopt_existing and outputs
# them as import_ids. The blocks run only when adopt_existing.enabled is true and sca.enable
# is true; otherwise they do nothing, so you can keep them.
#
# To create a single resource instead of importing it (for example a service account that
# was deleted), delete its block below: the module then creates it under the adopted name.
#
# Requires Terraform >= 1.7 (for_each in import blocks); the module requires >= 1.8.5.
# ============================================================================

# ---- SCA ("sca" shared resources) --------------------------------------------

import {
  for_each = module.cce_gcp_shared.import_ids.sca
  to       = module.cce_gcp_shared.module.sca[0].google_project_service.cloudresourcemanager
  id       = each.value.cloudresourcemanager_api
}

import {
  for_each = module.cce_gcp_shared.import_ids.sca
  to       = module.cce_gcp_shared.module.sca[0].google_project_service.iam
  id       = each.value.iam_api
}

import {
  for_each = module.cce_gcp_shared.import_ids.sca
  to       = module.cce_gcp_shared.module.sca[0].google_project_service.iamcredentials
  id       = each.value.iamcredentials_api
}

import {
  for_each = module.cce_gcp_shared.import_ids.sca
  to       = module.cce_gcp_shared.module.sca[0].google_project_service.sts
  id       = each.value.sts_api
}

import {
  for_each = module.cce_gcp_shared.import_ids.sca
  to       = module.cce_gcp_shared.module.sca[0].google_organization_iam_custom_role.sca_role
  id       = each.value.role
}

import {
  for_each = module.cce_gcp_shared.import_ids.sca
  to       = module.cce_gcp_shared.module.sca[0].google_service_account.sca_sa
  id       = each.value.service_account
}

import {
  for_each = module.cce_gcp_shared.import_ids.sca
  to       = module.cce_gcp_shared.module.sca[0].google_iam_workload_identity_pool.sca_pool
  id       = each.value.pool
}

import {
  for_each = module.cce_gcp_shared.import_ids.sca
  to       = module.cce_gcp_shared.module.sca[0].google_iam_workload_identity_pool_provider.sca_provider
  id       = each.value.provider
}

import {
  for_each = module.cce_gcp_shared.import_ids.sca
  to       = module.cce_gcp_shared.module.sca[0].google_service_account_iam_binding.token_creator
  id       = each.value.token_creator
}

import {
  for_each = module.cce_gcp_shared.import_ids.sca
  to       = module.cce_gcp_shared.module.sca[0].google_service_account_iam_binding.workload_identity_user
  id       = each.value.workload_identity_user
}
