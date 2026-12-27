# Architecture

Each environment lives in its own GCP project and its own Terraform state. The operations project holds only shared bootstrap resources: the state bucket and the GitHub Workload Identity Federation pool.

```mermaid
flowchart LR
  subgraph ops["glab-ops-GEN"]
    bucket["GCS state bucket"]
    wif["GitHub OIDC provider"]
    sa["terraform-ci service account"]
  end

  subgraph dev["glab-dev-GEN"]
    devVpc["VPC + Cloud NAT"]
    devGke["GKE Autopilot"]
    devCs["Config Sync"]
  end

  subgraph prod["glab-prod-GEN"]
    prodVpc["VPC + Cloud NAT"]
    prodGke["GKE Autopilot"]
    prodCs["Config Sync"]
  end

  sa --> dev
  sa --> prod
  bucket --- dev
  bucket --- prod
  wif --> sa
  devVpc --> devGke --> devCs
  prodVpc --> prodGke --> prodCs
```

## Why two environment projects

Development and production are separate projects under one billing account. Cost is the same as sharing a project, because the GKE free tier and free-trial credit are billed at the billing-account level. Separation keeps IAM, fleet membership, logs, and quotas independent, and it makes either environment easy to delete.

The operations project is separate so the state bucket and the CI identity survive a rebuild of either environment. They do not survive deletion of the whole GCP account. [Account rotation](account-rotation.md) covers that case.

## Terraform

The repository uses plain Terraform. There is no Terragrunt layer and no local module directory. Each environment calls official Google modules directly:

| File | Module or resource |
| --- | --- |
| `vpc.tf` | `terraform-google-modules/network/google` |
| `nat.tf` | `terraform-google-modules/cloud-router/google` |
| `gke.tf` | `terraform-google-modules/kubernetes-engine/google//modules/beta-autopilot-private-cluster` |
| `addons.tf` | `google_gke_hub_feature` and `google_gke_hub_feature_membership` for Config Sync, plus `RootSync` objects |

The `acm` submodule is not used. It was removed from the Kubernetes Engine module in v36, so the current Fleet resources enable Config Sync.

## Network and cluster

- Custom VPC, one regional subnet, Private Google Access enabled.
- Secondary ranges for Pods and Services.
- Cloud NAT, because Autopilot nodes are private and still need egress to pull images.
- Regional GKE Autopilot, private nodes, public control-plane endpoint. The public endpoint lets GitHub-hosted runners apply `RootSync` objects. The control plane `/28` is set per environment.
- Deletion protection is off so a lab cluster can be destroyed.

## State

`backend.tf` stores only the state prefix:

- `infra/dev/backend.tf`: `prefix = "env/dev"`
- `infra/prod/backend.tf`: `prefix = "env/prod"`

The bucket name is passed at init time with `-backend-config="bucket=..."`. The project ID is passed with `TF_VAR_project_id`. Neither value is committed.

## Addon toggles

`terraform.tfvars` is the only place that enables platform components:

```hcl
addons = {
  argocd  = true
  awx     = true
  jenkins = false
}
```

Development enables Argo CD and AWX. Production enables Argo CD only. Terraform creates one Config Sync `RootSync` for each enabled component. When `argocd` is true, it also creates a `RootSync` for `gitops/bootstrap/<env>`.
