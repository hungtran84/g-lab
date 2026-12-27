# g-lab

g-lab is a small, trunk-based Google Cloud lab. Terraform creates one GKE Autopilot cluster per environment, Config Sync installs the platform components that environment enables, and Argo CD deploys the applications declared in this repository.

## What it creates

- Separate GCP projects for operations, development, and production: `glab-ops-<GEN>`, `glab-dev-<GEN>`, and `glab-prod-<GEN>`.
- A custom VPC, secondary ranges for Pods and Services, and Cloud NAT in each environment project.
- A regional private-node GKE Autopilot cluster in `asia-southeast1`.
- Config Sync, which installs Argo CD and optional components from `gitops/`.
- Argo CD applications from the flat folders `argocd-apps/dev` and `argocd-apps/prod`.

## Layout

```text
.
├── infra/
│   ├── dev/          # VPC, NAT, GKE, Config Sync for dev
│   └── prod/         # VPC, NAT, GKE, Config Sync for prod
├── gitops/
│   ├── components/   # argocd, awx, jenkins
│   └── bootstrap/    # Argo CD root Application per environment
├── argocd-apps/
│   ├── dev/          # Applications for the dev cluster
│   └── prod/         # Applications for the prod cluster
├── docs/             # MkDocs source
├── scripts/bootstrap.sh
└── Makefile
```

## Quick start

1. Authenticate to the GCP account that owns the billing account, and to GitHub as the repository owner.
2. Bootstrap the account:

   ```bash
   make bootstrap GEN=2612 BILLING_ID=<billing-account-id>
   ```

3. Bootstrap stores `TF_STATE_BUCKET`, `DEV_PROJECT_ID`, and `PROD_PROJECT_ID` as GitHub repository variables, and `GCP_WIF_PROVIDER` and `GCP_SA_EMAIL` as GitHub Actions secrets.
4. Deploy both environments from GitHub Actions: open **Actions**, select **Terraform**, choose **Run workflow**, set `env` to `all` and `action` to `apply`.

Day-to-day changes go through pull requests. A pull request that touches `infra/dev` or `infra/prod` gets a Terraform plan comment for that environment. Merging to `main` applies the environments that changed.

## Documentation

- [Architecture](architecture.md)
- [Account rotation and bootstrap](account-rotation.md)
- [GitOps and Argo CD](gitops.md)
- [CI/CD pipeline](cicd.md)
