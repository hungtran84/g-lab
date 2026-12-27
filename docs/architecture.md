# Architecture

Each environment lives in its own GCP project and its own Terraform state. The operations project holds only shared bootstrap resources: the state bucket and the GitHub Workload Identity Federation pool.

Stage 1 creates the foundation shown below. GKE Autopilot and Config Sync are added in the next stage.

```mermaid
flowchart LR
  subgraph ops["glab-ops-GEN"]
    bucket["GCS state bucket"]
    wif["GitHub OIDC provider"]
    sa["terraform-ci service account"]
  end

  subgraph dev["glab-dev-GEN"]
    devVpc["VPC + firewall rules + Cloud NAT"]
    devReg["Artifact Registry (OCI Docker + Helm)"]
  end

  subgraph prod["glab-prod-GEN"]
    prodVpc["VPC + firewall rules + Cloud NAT"]
    prodReg["Artifact Registry (OCI Docker + Helm)"]
  end

  sa --> dev
  sa --> prod
  bucket --- dev
  bucket --- prod
  wif --> sa
  devVpc --- devReg
  prodVpc --- prodReg
```

## Why two environment projects

Development and production are separate projects under one billing account. Cost is the same as sharing a project, because the GKE free tier and free-trial credit are billed at the billing-account level. Separation keeps IAM, logs, and quotas independent, and it makes either environment easy to delete.

The operations project is separate so the state bucket and the CI identity survive a rebuild of either environment. They do not survive deletion of the whole GCP account. [Account rotation](account-rotation.md) covers that case.

## Terraform

The repository uses plain Terraform. There is no Terragrunt layer and no local module directory. Each environment calls official Google modules directly:

| File | Module or resource |
| --- | --- |
| `vpc.tf` | `terraform-google-modules/network/google` |
| `firewall.tf` | `google_compute_firewall` ingress rules |
| `nat.tf` | `terraform-google-modules/cloud-router/google` |
| `registry.tf` | `google_artifact_registry_repository` |

## Network

- Custom VPC, one regional subnet, Private Google Access enabled.
- Secondary ranges for Pods and Services, reserved now so the GKE cluster added later can use them.
- VPC Flow Logs are disabled to avoid Vended Network Logs charges ($0.25/GiB) in the free-trial lab. Checkov `CKV_GCP_26` is skipped for this reason.
- Ingress firewall rules allow traffic only from the subnet and secondary ranges, plus Google Cloud health check ranges. Custom VPC networks have no rules by default, so everything else is dropped by the implied deny rule.
- Cloud NAT, so workloads without external IPs still have egress, for example to pull images.

## Artifact Registry

`registry.tf` creates one repository per environment:

- `format = "DOCKER"`, which natively stores OCI container images and OCI Helm charts.
- `repository_id` defaults to `glab`, so the path is `<region>-docker.pkg.dev/<project>/glab`, exported as `registry_url`.
- Tags are mutable in development and immutable in production (`registry_immutable_tags`).
- Cleanup policies delete untagged images older than 7 days and always keep the 10 most recent versions of each package, which keeps free-trial storage small.
- Encryption uses Google-managed keys.

Push an image or chart after authenticating Docker or Helm:

```bash
gcloud auth configure-docker asia-southeast1-docker.pkg.dev
docker push asia-southeast1-docker.pkg.dev/<project>/glab/<image>:<tag>
helm push <chart>.tgz oci://asia-southeast1-docker.pkg.dev/<project>/glab
```

## State

`backend.tf` stores only the state prefix:

- `infra/dev/backend.tf`: `prefix = "env/dev"`
- `infra/prod/backend.tf`: `prefix = "env/prod"`

The bucket name is passed at init time with `-backend-config="bucket=..."`. The project ID is passed with `TF_VAR_project_id`. Neither value is committed.
