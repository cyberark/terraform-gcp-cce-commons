# Import example: adopt existing SCA shared resources

Use this example when the SCA shared resources already exist in your Google Cloud deployment project (for example created by the standard onboarding or by an earlier deployment) and you want to manage them with this module from now on, **without recreating or renaming anything**.

The import is made up of two parts:

| File | What it is |
|------|-----------|
| `main.tf` | Contains the module call that includes `adopt_existing`, which tells the module that the resources exist and what they are called. Keep it permanently. |
| `imports.tf` | One-time `import` blocks that hand the existing resources over to the module. Delete it after the first successful `apply`. |

## Before you start

You need:

* **Terraform** >= 1.8.5
* **Google Cloud credentials** (`gcloud auth application-default login`)
* **Idira tenant credentials** for the Idsec Terraform Provider. Set them up as in the [sca_organization_onboarding](../sca_organization_onboarding/) example.
* **The suffix of the existing resources**: look it up in the deployment project (replace `my-deployment-project-id` with your own deployment project ID):

    ```bash
    gcloud iam service-accounts list --project my-deployment-project-id --filter="email~^sca-account-"
    gcloud iam workload-identity-pools list --project my-deployment-project-id --location global --filter="name~sca-wif-pool-"
    ```

    `sca-account-0bc99323` gives the suffix `0bc99323`.

## Import workflow

1. **Add the files to your configuration:**

    In the [terraform-gcp-cce-commons](https://github.com/cyberark/terraform-gcp-cce-commons) repo, go to the `examples/import` folder, and then:

    * Copy `imports.tf` to the root folder of your Terraform configuration.
    * From `main.tf`, add the `cce_gcp_shared` module block to your root module. If your root module already calls this module, add only the `sca` setting and the `adopt_existing` block to that call.
    * From `variables.tf`, add the variables to your root module.
    * Set your values: copy the variables from `terraform.tfvars.example` to your `terraform.tfvars` and set them to your own values. If you don't have a `terraform.tfvars` file, rename a copy of the example file to `terraform.tfvars`.

    **Note**: `imports.tf` refers to the module as `cce_gcp_shared`. If your module block has a different name, replace every `cce_gcp_shared` in `imports.tf` with that name.

2. **Plan and review:**

    ```bash
    terraform init
    terraform plan
    ```

    Every existing resource shows **`will be imported`**. Check that the summary has `0 to destroy` and that no Google Cloud resource is replaced. Before anything is imported, `terraform plan` also runs a set of checks. It checks that:

    - `adopt_existing.overrides.sca_suffix` is the 8-character lowercase hexadecimal suffix of the existing resources.
    - Every resource name can be resolved. See [Names that do not follow the module convention](#names-that-do-not-follow-the-module-convention).

    If a check fails, `terraform plan` stops and nothing is imported.

    Here is an example of a plan summary. The number of resources depends on the resources you adopt:

    ```
    Plan: 10 to import, 1 to add, 0 to change, 0 to destroy.
    ```

    - *to add*: `random_id` has no cloud counterpart and is always created; its value is not used for adopted resources.
    - *to change*: where an existing resource differs from the module (role permissions, titles, descriptions, display names), `plan` shows an in-place update to the module's values.

3. **Apply:**

    ```bash
    terraform apply
    ```

4. **Delete `imports.tf`.** The resources are in the Terraform state now, so the import blocks have no further effect. Run `terraform plan` once more: it should show `No changes`. Then delete the file.

5. **Keep `adopt_existing`** in the module call. The module keeps resolving the existing resource names from it; removing it makes the module generate new names and replace the resources.

## What is imported

The 10 resources the module creates for SCA: the four Google Cloud APIs enabled in the deployment project (`cloudresourcemanager`, `iam`, `iamcredentials`, `sts`), the organization custom role, the service account, the workload identity pool and provider, and the `serviceAccountTokenCreator` and `workloadIdentityUser` bindings on the service account.

The organization role binding belongs to the scope module. When this import is done, go to the [terraform-gcp-cce-organization import example](https://github.com/cyberark/terraform-gcp-cce-organization/tree/main/examples/import) and pass the `sca` output as `sca.shared_resources`. Continue with use case 1 if your organization is already connected to CCE, or use case 2 if it isn't.

## Import only part of the resources

To have the module create a single resource instead of importing it, for example a service account that was deleted, **delete its import block** from `imports.tf`. The module creates it under the adopted name. A resource that still exists in Google Cloud must keep its import block; otherwise creating it fails because the name is taken.

> **Do not delete the import block of a resource that exists in Google Cloud.** A resource that still exists must keep its import block; otherwise creating the resource fails because the name is taken.
>
> For example, if you delete the import block of the service account `sca-account-0bc99323` while it still exists in Google Cloud, Terraform tries to create the service account again and fails with `409 already exists`. This applies to the service account, pool, provider and role. A Google Cloud API is different: creating one that already exists succeeds and changes nothing.
>
> `terraform plan` also shows its two service account bindings as `destroy` and `create`, so a failed `terraform apply` can leave the service account without them. Check the plan before applying. If it shows `to create` for a resource that already exists in Google Cloud, stop and restore the import block.

## Names that do not follow the module convention

Names are resolved in this order:

1. `adopt_existing.names.sca`, if you set it.
2. The module naming convention. The module builds the names from the suffix you set in `adopt_existing.overrides.sca_suffix`. For example, the suffix `0bc99323` gives the service account `sca-account-0bc99323`, the pool `sca-wif-pool-0bc99323`, the provider `sca-identity-0bc99323` and the role `sca_custom_role_0bc99323`.

If your resources do not follow the convention, set their exact names in `names.sca`. If you do not, `terraform plan` fails and lists every name it cannot resolve (for example `role_id`):

```hcl
  adopt_existing = {
    enabled = true
    names = {
      sca = {
        service_account_id = "my-sca-sa"
        pool_id            = "my-sca-pool"
        provider_id        = "my-sca-provider"
        role_id            = "my_sca_role"
      }
    }
  }
```

`names.sca.identity_username` is the isolated SCA username the resources were created with. When omitted, the module derives it from the tenant and organization IDs (`SCA_ISOLATED_SYSTEM_USER_FOR_GCP_<TENANT><ORG>`); set it when an existing onboarding used a different value, so the provider condition and the service account bindings keep matching.

Only names are adopted as-is. Settings such as role titles, descriptions, permissions and display names are managed by the module: where an existing resource differs, `plan` shows an in-place update to the module's values.
