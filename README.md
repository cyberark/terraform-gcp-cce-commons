# CCE Google Cloud commons module

This Terraform module creates the **shared Google Cloud resources** that Idira SaaS services need before a Google Cloud scope (organization, and in future, project) is onboarded to Connect Cloud Environments (CCE).

## Overview

The Commons module creates the identity objects and trust relationships once, in a deployment project. The scope modules (for example terraform-gcp-cce-organization) consume the Commons output, bind the custom role at their scope and register the scope with CCE.

The module currently supports the following service:

- **SCA (Secure Cloud Access)** - Provides just-in-time access to Google Cloud resources. See [Service: SCA](#service-sca)

If no service is enabled, the module creates no resources and does not read the Idira tenant.

## Architecture

```
terraform-gcp-cce-commons (root module)
└── modules/sca   — SCA custom role, service account and Workload Identity Federation
```

## Features

- **Same resources as Standard onboarding**: The service resources and permissions match the Standard (UI) Google Cloud organization onboarding; the service account IAM bindings are additionally scoped to the single isolated service subject.
- **No long-lived keys**: Idira services authenticate through Workload Identity Federation (OIDC) with short-lived tokens.
- **Unique per deployment**: All resource IDs use a random suffix, so repeated deployments in the same organization never collide.

## Prerequisites

1. **Idira Identity Security Platform Account**
   - CCE and the services you enable (for example SCA) activated for Google Cloud on the tenant
   - API credentials (username and password, or service user and token) and the tenant subdomain

2. **Google Cloud Requirements**
   - Application Default Credentials configured (`gcloud auth application-default login`)
   - A **deployment Google Cloud project ID** where the service accounts and WIF pools will be created
   - A **Google Cloud organization ID** (numeric — find it with `gcloud organizations list`)
   - The Google Cloud principal running Terraform must have the permissions listed in [Google Cloud required permissions](#google-cloud-required-permissions)
   - The Service Usage API enabled in the deployment project (see [Troubleshooting](#issue-service-usage-api-has-not-been-used-in-project))

3. **Terraform Requirements**
   - Terraform >= 1.8.5
   - Google Provider (`hashicorp/google`) >= 5.0
   - Google Beta Provider (`hashicorp/google-beta`) >= 5.0
   - Random Provider (`hashicorp/random`) >= 3.0
   - Idira idsec Provider (`cyberark/idsec`) `~> 0.16.0` (any 0.16.x release)

## Providers

Configure the `google` provider with Application Default Credentials. When you run Terraform with **user** credentials, organization-level API calls may need a quota project. If you see quota project errors, set one:

```hcl
provider "google" {
  project               = "<my-deployment-project-id>"
  billing_project       = "<my-deployment-project-id>"
  user_project_override = true
}
```

Configure the `idsec` provider through environment variables, with either a user or a service user:

```bash
export IDSEC_AUTH_METHOD="identity"
export IDSEC_SUBDOMAIN="your-tenant-subdomain"
export IDSEC_USERNAME="user@cyberark.cloud"
export IDSEC_SECRET='your-password'
```

```bash
export IDSEC_AUTH_METHOD="identity_service_user"
export IDSEC_SUBDOMAIN="your-tenant-subdomain"
export IDSEC_SERVICE_USER="service-user@cyberark.cloud"
export IDSEC_SERVICE_TOKEN='your-service-token'
```

See the [Idsec Terraform Provider documentation](https://registry.terraform.io/providers/cyberark/idsec/latest/docs) for all supported auth methods.

## Usage

```hcl
module "cce_gcp_shared" {
  source          = "cyberark/cce-commons/gcp"
  project_id      = "<my-deployment-project-id>"
  organization_id = "123456789012"

  sca = {
    enable = true
  }
}

module "cce_gcp_organization" {
  source          = "cyberark/cce-organization/gcp"
  project_id      = "<my-deployment-project-id>"
  organization_id = "123456789012"

  sca = {
    enable           = true
    shared_resources = module.cce_gcp_shared.sca
  }
}
```

The workload identity federation parameters (OIDC issuer, audience and tenant ID) are fetched automatically from the Idira tenant via the `idsec_cce_gcp_identity_params` data source.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `project_id` | Google Cloud deployment project ID where the service accounts and WIF pools will be created | `string` | n/a | yes |
| `organization_id` | Google Cloud organization ID (numeric). The custom roles are created at organization level. | `string` | n/a | yes |
| `sca` | SCA configuration. See [Service: SCA](#service-sca). Setting it to `null` is the same as omitting it. | `object({ enable = optional(bool, false) })` | `{ enable = false }` | no |
| `adopt_existing` | Adopt SCA shared resources that already exist. See [Adopting existing resources](#adopting-existing-resources). | `object({ enabled, overrides, names })` | `{}` | no |

## Output contract

There is one output per service, named after the service (for example `sca`). Every scope module relies on the same rule:

- When the service is **enabled**, the output is an object that always has the same fields. Pass it to the scope module as `<service>.shared_resources`.
- When the service is **disabled**, the output is `null`. The scope module's service must then also be disabled.

| Name | Description |
|------|-------------|
| `sca` | SCA shared resources object; `null` when SCA is disabled. See [SCA output fields](#sca-output-fields). |
| `import_ids` | Import IDs of the resources being adopted (`adopt_existing`), consumed by the import blocks in [examples/import](./examples/import/). Empty when nothing is adopted. |

## Examples

- **[sca_organization_onboarding](./examples/sca_organization_onboarding/)** — Commons + Organization, full SCA organization onboarding
- **[import](./examples/import/)** — Adopt SCA shared resources that already exist, without recreating or renaming them

## Adopting existing resources

If the SCA shared resources already exist (for example from the Standard onboarding), adopt them instead of creating new ones. The module does not import anything itself: it reuses the existing names, and you run one-time `import` blocks.

```hcl
module "cce_gcp_shared" {
  source          = "cyberark/cce-commons/gcp"
  project_id      = "my-hub-project-id"
  organization_id = "723733199607"

  sca = {
    enable = true
  }

  adopt_existing = {
    enabled   = true
    overrides = { sca_suffix = "0bc99323" } # sca-account-0bc99323, sca-wif-pool-0bc99323, ...
  }
}
```

1. Copy `imports.tf` from [examples/import](./examples/import/) next to the module call.
2. Run `terraform plan`: every existing resource shows `will be imported` and nothing is replaced. Then `terraform apply`.
3. Delete `imports.tf`, but keep `adopt_existing` in the module call.

| Field | Description |
|-------|-------------|
| `enabled` | Set to `true` to adopt. Default `false`. |
| `overrides.sca_suffix` | The 8-hex suffix of the existing resources, when they follow the module naming convention. |
| `names.sca` | Exact names for resources that do not follow the convention: `service_account_id`, `pool_id`, `provider_id`, `role_id`, and `identity_username` (the isolated SCA username they were created with; derived when omitted). Takes precedence over the suffix. |

The plan fails and lists every name it cannot resolve. See [examples/import](./examples/import/) for the full procedure, partial imports and names that do not follow the convention.

## Google Cloud required permissions

### Deployment project permissions

```
iam.serviceAccounts.create
iam.serviceAccounts.delete
iam.serviceAccounts.get
iam.serviceAccounts.update
iam.serviceAccounts.getIamPolicy
iam.serviceAccounts.setIamPolicy
iam.workloadIdentityPools.create
iam.workloadIdentityPools.delete
iam.workloadIdentityPools.get
iam.workloadIdentityPools.getAttestationRules
iam.workloadIdentityPools.update
iam.workloadIdentityPoolProviders.create
iam.workloadIdentityPoolProviders.delete
iam.workloadIdentityPoolProviders.get
iam.workloadIdentityPoolProviders.update
resourcemanager.projects.get
serviceusage.services.enable
serviceusage.services.get
```

`resourcemanager.projects.get` is needed to look up the deployment project number. The `update` permissions are needed when a later apply changes an existing resource.

### Organization-level permissions

```
iam.roles.create
iam.roles.delete
iam.roles.get
iam.roles.update
```

The project-level permissions are covered by `roles/owner` or by `roles/iam.workloadIdentityPoolAdmin`, `roles/iam.serviceAccountAdmin`, `roles/iam.securityAdmin`, `roles/serviceusage.serviceUsageAdmin` and `roles/browser`. The organization-level permissions are covered by `roles/iam.organizationRoleAdmin`.

## Troubleshooting

### Issue: `Service Usage API has not been used in project`

**Solution**: The module enables each service's APIs through the Service Usage API, but it can't enable the Service Usage API itself. Enable it once in the deployment project: `gcloud services enable serviceusage.googleapis.com --project <my-deployment-project-id>`. This applies to every service.

### Issue: `Error 409: Requested entity already exists` for a WIF pool or custom role

**Solution**: This happens when a resource is replaced but the `random_id` suffix stays the same, so Terraform tries to create a new resource with the ID of one that Google Cloud has soft-deleted (custom roles for up to 37 days, WIF pools for 30 days). Generate a new suffix by replacing the service's `random_id`, for example `terraform apply -replace='module.cce_gcp_shared.module.sca[0].random_id.sca_suffix'`. This recreates **all** of that service's shared resources under new names. The scope module then picks up the new `shared_resources` and must be applied in the same run (or re-applied) to update the CCE registration.

---

## Service: SCA

SCA (Secure Cloud Access) provides just-in-time access to Google Cloud resources. This module creates the SCA identity resources; the scope module binds the SCA role at its scope and registers SCA with CCE.

```hcl
sca = {
  enable = true # Defaults to false
}
```

### Resources created

- **Google Cloud APIs enabled** (in deployment project, never disabled on destroy): `cloudresourcemanager`, `iam`, `iamcredentials`, `sts`
- **Custom IAM role at org level**: `sca_custom_role_<suffix>`
- **Service account** (in deployment project): `sca-account-<suffix>`
- **Workload identity pool** (in deployment project): `sca-wif-pool-<suffix>`
- **OIDC WIF Provider**: `sca-identity-<suffix>` — trusts the SCA identity issuer of your Idira tenant, `google.subject = assertion.sub`, and an `attribute_condition` that accepts only the isolated SCA subject
- **`roles/iam.serviceAccountTokenCreator`** on the service account for `principal://…/workloadIdentityPools/sca-wif-pool-<suffix>/subject/SCA_ISOLATED_SYSTEM_USER_FOR_GCP_<TENANT><ORG>`
- **`roles/iam.workloadIdentityUser`** on the service account for the same subject

`<suffix>` is a random 8-character hex string generated per deployment. In the subject, `<TENANT>` is the last 4 characters of the Idira tenant ID in uppercase and `<ORG>` is the last 4 characters of the organization ID. The names follow the Standard (UI) SCA onboarding naming without the short onboarding ID.

The Commons module does **not** bind the custom role at any scope. The scope module binds it (for example, the Organization module creates the organization IAM member binding).

### Security considerations

- The SCA custom role includes `resourcemanager.organizations.setIamPolicy`, `resourcemanager.folders.setIamPolicy` and `resourcemanager.projects.setIamPolicy`, so SCA can grant and revoke just-in-time access anywhere in the organization. Once the scope module binds the role at organization level, this is effectively organization-wide IAM admin. The permissions match the Standard SCA onboarding.
- Only the single isolated SCA subject can use the service account: both the provider's `attribute_condition` and the service account bindings require it.

### SCA output fields

`project_id`, `project_number`, `organization_id`, `custom_role_id`, `workload_identity_pool_id`, `workload_identity_provider_id`, `target_service_account_email`, `identity_trusted_username` and `version`.

### SCA troubleshooting

#### Issue: `The Idira tenant returned no SCA identity parameters`

**Solution**: The Idira tenant has no SCA workload identity data for Google Cloud. Make sure SCA is activated for Google Cloud on the tenant.

## Licensing

This repository is subject to the following licenses:
- **Idira Privileged Access Manager**: Licensed under the [Palo Alto Networks EULA](https://www.paloaltonetworks.com/legal).
- **Terraform templates**: Licensed under the Apache License, Version 2.0 ([LICENSE](LICENSE.txt)).

## Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for more details.

## About Palo Alto Networks

Idira is a product of Palo Alto Networks, a global cybersecurity leader that provides powerful solutions for managing privileged access and securing cloud environments. Learn more about Idira at [www.paloaltonetworks.com/idira](https://www.paloaltonetworks.com/idira).
