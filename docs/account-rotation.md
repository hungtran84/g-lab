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
5. Creates `terraform-ci@glab-ops-<GEN>.iam.gserviceaccount.com`, allows GitHub Actions from this repository to impersonate it, grants object admin plus legacy bucket reader (for `storage.buckets.get`, which the Terraform GCS backend needs) on the state bucket, and grants owner on the development and production projects.
6. Stores the account-specific values on the GitHub repository:
    - Repository **variables**: `TF_STATE_BUCKET`, `DEV_PROJECT_ID`, and `PROD_PROJECT_ID`.
    - Actions **secrets**: `GCP_WIF_PROVIDER` (the OIDC Workload Identity provider) and `GCP_SA_EMAIL` (the deploy service account).

No service-account key is created. GitHub Actions authenticates with OIDC, and the OIDC provider and service account values are kept in GitHub Actions secrets.

### Bootstrap without `gh` on the same machine

If the machine running bootstrap does not have `gh` authenticated as the repository owner, set `SKIP_GH=1`. The script skips every `gh` command and writes the five `key=value` lines to `OUTPUT_ENV_FILE` (default `/tmp/glab-bootstrap.env`, mode 600):

```bash
SKIP_GH=1 make bootstrap GEN=2612 BILLING_ID=<billing-account-id>
```

Copy that file to a machine where `gh` is authenticated, then sync the values:

```bash
set -a; . /tmp/glab-bootstrap.env; set +a
gh variable set TF_STATE_BUCKET --repo hungtran84/g-lab --body "$TF_STATE_BUCKET"
gh variable set DEV_PROJECT_ID  --repo hungtran84/g-lab --body "$DEV_PROJECT_ID"
gh variable set PROD_PROJECT_ID --repo hungtran84/g-lab --body "$PROD_PROJECT_ID"
gh secret set GCP_WIF_PROVIDER  --repo hungtran84/g-lab --body "$GCP_WIF_PROVIDER"
gh secret set GCP_SA_EMAIL      --repo hungtran84/g-lab --body "$GCP_SA_EMAIL"
```

Delete the file after the values are synced.

### Free-trial billing quota

A free-trial billing account can only be linked to a small number of projects (3 on the account used for `GEN=2712`). The default `My First Project` created at signup already uses one slot, so linking `glab-prod-<GEN>` can fail with `Cloud billing quota exceeded`. Unlink billing from that unused default project and re-run bootstrap:

```bash
gcloud billing projects unlink <default-project-id>
make bootstrap GEN=<GEN> BILLING_ID=<billing-account-id>
```

The script only links billing when a project is not already linked to the billing account, because the free-trial quota also rejects a no-op re-link. IAM bindings are retried for up to a minute to absorb propagation delays right after projects and service accounts are created.

## Deploy after bootstrap

Run the **Terraform** workflow manually with `env=all` and `action=apply`. Terraform recreates the VPC, firewall rules, Cloud NAT, and Artifact Registry from the committed configuration, plus the GKE Autopilot cluster in `dev`. The next stage adds Config Sync, which restores the platform components and applications from Git.

## Local commands

GitHub Actions is the normal path. The Makefile can run the same commands locally after bootstrap:

```bash
export TF_STATE_BUCKET=glab-tfstate-<GEN>
make plan ENV=dev PROJECT_ID=glab-dev-<GEN> TF_STATE_BUCKET="$TF_STATE_BUCKET"
make apply ENV=dev PROJECT_ID=glab-dev-<GEN> TF_STATE_BUCKET="$TF_STATE_BUCKET"
make destroy ENV=dev PROJECT_ID=glab-dev-<GEN> TF_STATE_BUCKET="$TF_STATE_BUCKET"
```
