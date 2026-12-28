# g-lab

Trunk-based Terraform and GitOps lab for Google Cloud.

The infrastructure is rolled out in stages. Stage 1 created the foundation in separate `dev` and `prod` projects: a custom VPC with Cloud NAT and internal firewall rules, plus an Artifact Registry Docker repository that stores both OCI container images and OCI Helm charts, similar to Amazon ECR. Stage 2 adds a regional GKE Autopilot cluster with private nodes to the `dev` environment only. `prod` stays at the stage 1 foundation, so the billing account uses only the one GKE cluster whose management fee is free. Config Sync and Argo CD follow in the next stage. The `gitops/` and `argocd-apps/` directories are already in the repository for that stage.

## Quick start

Authenticate `gcloud` to the GCP account and `gh` to the repository owner, then bootstrap:

```bash
make bootstrap GEN=2612 BILLING_ID=<billing-account-id>
```

Bootstrap stores `TF_STATE_BUCKET`, `DEV_PROJECT_ID`, and `PROD_PROJECT_ID` as GitHub repository variables, and the OIDC values `GCP_WIF_PROVIDER` and `GCP_SA_EMAIL` as GitHub Actions secrets. If `gh` is not authenticated on the bootstrap machine, run `SKIP_GH=1 make bootstrap ...` to write those five values to `/tmp/glab-bootstrap.env` and sync them later. See [Account rotation and bootstrap](docs/account-rotation.md).

Open a pull request that changes `infra/dev` or `infra/prod` to see the Checkov security scan and the Terraform plan in the pull request. Merge to `main` to apply it automatically.

## Repository layout

| Path | Purpose |
| --- | --- |
| `infra/dev`, `infra/prod` | Flat Terraform for each environment, with its own state prefix |
| `gitops/components` | Config Sync Kustomize bases for Argo CD, AWX, and Jenkins |
| `gitops/bootstrap` | Argo CD root Application for each environment |
| `argocd-apps/dev`, `argocd-apps/prod` | Flat Argo CD application manifests |
| `scripts/bootstrap.sh` | Idempotent account bootstrap |
| `docs` | MkDocs Material documentation |

## Documentation

The published site is built from `docs/`. Start with [docs/index.md](docs/index.md).

- [Architecture](docs/architecture.md)
- [Account rotation and bootstrap](docs/account-rotation.md)
- [GitOps and Argo CD](docs/gitops.md)
- [CI/CD pipeline](docs/cicd.md)

## Local helpers

```bash
make fmt
make validate
make docs
make plan ENV=dev PROJECT_ID=<project-id> TF_STATE_BUCKET=<bucket>
```
