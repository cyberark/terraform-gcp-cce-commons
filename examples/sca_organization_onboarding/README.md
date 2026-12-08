# Example: SCA organization connection (commons + organization)

This example creates the SCA shared resources with this module, then passes its `sca` output to [terraform-gcp-cce-organization](https://github.com/Everest/terraform-gcp-cce-organization), which binds the SCA role at organization scope and registers the organization with CCE.

## What this example creates

### In Google Cloud (this module)

* APIs enabled in the deployment project: `cloudresourcemanager`, `iam`, `iamcredentials`, `sts`
* Custom role at organization level: `sca_custom_role_<suffix>` (the same permissions as when you connect the organization for SCA in the Connect Cloud Environments UI)
* Service account in the deployment project: `sca-account-<suffix>`
* workload identity pool: `sca-wif-pool-<suffix>`
* OIDC workload identity pool provider: `sca-identity-<suffix>`, which trusts the SCA identity issuer of your Idira tenant
* `roles/iam.serviceAccountTokenCreator` and `roles/iam.workloadIdentityUser` on the service account, scoped to the single isolated SCA system user subject `SCA_ISOLATED_SYSTEM_USER_FOR_GCP_<TENANT><ORG>`. `<TENANT>` is the last 4 characters of the Idira tenant ID in uppercase and `<ORG>` is the last 4 characters of the organization ID

`<suffix>` is a random 8-character hexadecimal string generated at the first apply.

### In Google Cloud (Organization module)

* Organization IAM member binding: the SCA custom role granted to the SCA service account
* The CCE scan resources (custom role, service account and OIDC workload identity pool and provider)

### In Idira

* Google Cloud organization registration in CCE, using the `idsec_cce_gcp_organization` resource, with the `sca` service

## Prerequisites

* A Google Cloud organization and a deployment project inside it
* An Idira tenant where CCE and SCA are enabled, and credentials for the Idsec Terraform Provider
* Terraform >= 1.8.5
* Google Cloud Application Default Credentials (`gcloud auth application-default login`)
* The Google Cloud permissions listed in [Google Cloud required permissions](../../README.md#google-cloud-required-permissions), plus the organization-level permissions of the Organization module (`resourcemanager.organizations.getIamPolicy` and `setIamPolicy` to bind the role)

## Usage

1. Configure the Idsec Terraform Provider with your Idira tenant credentials. See the [Idsec Terraform Provider documentation](https://registry.terraform.io/providers/cyberark/idsec/latest/docs).

    ```bash
    export IDSEC_AUTH_METHOD="identity"
    export IDSEC_SUBDOMAIN="your-tenant-subdomain"
    export IDSEC_USERNAME="user@cyberark.cloud"
    export IDSEC_SECRET='your-password'
    ```

    Or, for a service user:

    ```bash
    export IDSEC_AUTH_METHOD="identity_service_user"
    export IDSEC_SUBDOMAIN="your-tenant-subdomain"
    export IDSEC_SERVICE_USER="service-user@cyberark.cloud"
    export IDSEC_SERVICE_TOKEN='your-service-token'
    ```

2. **Set your values:** In the `examples/sca_organization_onboarding` folder of the terraform-gcp-cce-commons module, copy the content of `terraform.tfvars.example` into the `terraform.tfvars` file of your configuration. If you don't have a `terraform.tfvars` file, copy `terraform.tfvars.example` to your configuration folder and rename it to `terraform.tfvars`. Then update `project_id` and `organization_id`.

    The example's `sca` variable enables SCA by default (`{ enable = true }`), unlike the module, whose default is `false`. Set `sca = { enable = false }` to offboard.

3. Run:

    ```bash
    terraform init
    terraform plan
    terraform apply
    ```

## Outputs

* `sca_shared_resources` — the Commons `sca` object (project_id, project_number, organization_id, custom_role_id, workload_identity_pool_id, workload_identity_provider_id, target_service_account_email, identity_trusted_username)
* `organization_onboarding_id` — the ID of the organization onboarding resource

## Offboard

To offboard SCA, set `sca = { enable = false }` in `terraform.tfvars` and run `terraform apply`. To remove everything this example created, including the CCE registration, run `terraform destroy`.
