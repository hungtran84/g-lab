# g-lab

Trunk-based Terraform and GitOps lab for Google Cloud.

The infrastructure is rolled out in stages. Stage 1 created the foundation in separate `dev` and `prod` projects: a custom VPC with Cloud NAT and internal firewall rules, plus an Artifact Registry Docker repository that stores both OCI container images and OCI Helm charts, similar to Amazon ECR. Stage 2 adds a regional GKE Autopilot cluster with private nodes to the `dev` environment only. `prod` stays at the stage 1 foundation, so the billing account uses only the one GKE cluster whose management fee is free. Stage 3 enables Config Sync on the `dev` cluster. Config Sync installs a minimal Argo CD, which is the only workload the dev lab runs. `prod` still has no cluster.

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
| `gitops/bootstrap/dev` | Config Sync directory for `dev`: minimal Argo CD, the `lab-dev` project, and `root-app` |
| `gitops/components/argocd` | Upstream Argo CD manifests kept for reference; Config Sync does not sync this directory |
| `argocd-apps/dev` | Applications for the dev cluster, synced by `root-app`. It holds only a placeholder ConfigMap while the lab runs just Argo CD |
| `argocd-apps/prod` | Placeholder Applications for a future prod cluster |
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
make kubeconfig PROJECT_ID=<dev-project-id>
make argocd
make plan ENV=dev PROJECT_ID=<project-id> TF_STATE_BUCKET=<bucket>
```

## Auth secrets (Google SSO)

Sign-in uses Auth.js in `glab-web` with the Google provider. `glab-web` and `glab-api` share one random `AUTH_SECRET`: `glab-web` signs the short identity cookie `glab_identity` (HS256) and `glab-api` verifies it on `/api/v1/*` and `/ws/*`.

The values are stored in GCP Secret Manager in project `glab-dev-2712` and copied into one Kubernetes Secret, `glab-auth`, in namespace `glab-platform`. The Secret is created with `kubectl` and is deliberately not stored in Git:

| Secret Manager secret | Kubernetes key in `glab-auth` |
| --- | --- |
| `glab-auth-secret` | `AUTH_SECRET` |
| `glab-google-oauth-client-id` | `AUTH_GOOGLE_ID` |
| `glab-google-oauth-client-secret` | `AUTH_GOOGLE_SECRET` |

GitHub SSO is postponed. To add it later, store `AUTH_GITHUB_ID` and `AUTH_GITHUB_SECRET` the same way and add them as env vars on `glab-web`; the GitHub provider is enabled automatically when both are set.

Recreate the Kubernetes Secret from Secret Manager (for example after a cluster rebuild):

```bash
P=glab-dev-2712
kubectl --context=glab-dev -n glab-platform create secret generic glab-auth \
  --from-literal=AUTH_SECRET="$(gcloud secrets versions access latest --secret glab-auth-secret --project $P)" \
  --from-literal=AUTH_GOOGLE_ID="$(gcloud secrets versions access latest --secret glab-google-oauth-client-id --project $P)" \
  --from-literal=AUTH_GOOGLE_SECRET="$(gcloud secrets versions access latest --secret glab-google-oauth-client-secret --project $P)" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl --context=glab-dev -n glab-platform rollout restart deploy/glab-web deploy/glab-api
```

`AUTH_URL` on `glab-web` and the Google OAuth client's redirect URI (`<AUTH_URL>/api/auth/callback/google`) must match the current public URL. The quick tunnel URL changes whenever the `cloudflared` pod restarts, so update both when that happens.

Lab capacity for the demo is capped by `MAX_ACTIVE_LABS` (2) and `MAX_ACTIVE_LABS_PER_USER` (1) on `glab-api`. Labs are created only when a signed-in user starts one; there is no warm pool.
