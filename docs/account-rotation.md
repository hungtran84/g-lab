# Account rotation and bootstrap

The lab is stateless. Cluster configuration, GitOps manifests, and application definitions live in Git. GCP project IDs and the state bucket name do not, because those names are global and belong to one free-trial account.

## What changes when the account changes

Only the generation suffix changes. `GEN` is appended to every globally unique name:

| Resource | Name |
| --- | --- |
| Operations project | `glab-ops-<GEN>` |
| Development project | `glab-dev-<GEN>` |
| Production project | `glab-prod-<GEN>` |
| State bucket | `glab-tfstate-<GEN>` |

Pick a new suffix, for example the month and day, when the previous account expires.

## Bootstrap

```bash
gcloud auth login
gh auth status
make bootstrap GEN=2612 BILLING_ID=<billing-account-id>
```

`scripts/bootstrap.sh` is idempotent. It:

1. Creates `glab-ops-<GEN>`, `glab-dev-<GEN>`, and `glab-prod-<GEN>` if they do not exist, and links the billing account.
2. Enables the required APIs on the operations project and on both environment projects.
3. Creates `gs://glab-tfstate-<GEN>` in the operations project with uniform bucket-level access and object versioning.
4. Creates a Workload Identity pool and a GitHub OIDC provider restricted to this repository.
5. Creates `terraform-ci@glab-ops-<GEN>.iam.gserviceaccount.com`, allows GitHub Actions from this repository to impersonate it, grants object admin on the state bucket, and grants owner on the development and production projects.
6. Sets five GitHub repository variables: `TF_STATE_BUCKET`, `DEV_PROJECT_ID`, `PROD_PROJECT_ID`, `GCP_WIF_PROVIDER`, and `GCP_SA_EMAIL`.

No service-account key is created. GitHub Actions authenticates with OIDC.

## Deploy after bootstrap

Run the **Terraform** workflow manually with `env=all` and `action=apply`. Terraform recreates the VPC, Cloud NAT, GKE Autopilot cluster, and Config Sync from the committed configuration. Config Sync and Argo CD then restore the platform components and applications from Git.

## Local commands

GitHub Actions is the normal path. The Makefile can run the same commands locally after bootstrap:

```bash
export TF_STATE_BUCKET=glab-tfstate-<GEN>
make plan ENV=dev PROJECT_ID=glab-dev-<GEN> TF_STATE_BUCKET="$TF_STATE_BUCKET"
make apply ENV=dev PROJECT_ID=glab-dev-<GEN> TF_STATE_BUCKET="$TF_STATE_BUCKET"
make destroy ENV=dev PROJECT_ID=glab-dev-<GEN> TF_STATE_BUCKET="$TF_STATE_BUCKET"
```
