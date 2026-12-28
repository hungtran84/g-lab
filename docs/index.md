# g-lab

g-lab is a small, trunk-based Google Cloud lab. The infrastructure is rolled out in stages through pull requests. Stage 1 created the network foundation and an Artifact Registry repository in each environment. Stage 2 adds a regional GKE Autopilot cluster with private nodes in `dev` only. `prod` stays at stage 1. Stage 3 enables Config Sync on `dev`. Config Sync installs a minimal Argo CD, and Argo CD deploys small Jenkins and AWX instances.

## What stage 1 creates

- Separate GCP projects for operations, development, and production: `glab-ops-<GEN>`, `glab-dev-<GEN>`, and `glab-prod-<GEN>`.
- A custom VPC, a regional subnet with secondary ranges reserved for Pods and Services, internal firewall rules, and Cloud NAT in each environment project.
- An Artifact Registry repository in Docker format, which stores both OCI container images and OCI Helm charts, similar to Amazon ECR.

## What stage 2 adds

- A regional GKE Autopilot cluster (`glab-dev`) in `dev`, in `asia-southeast1`, with private nodes that use Cloud NAT for egress and a public control-plane endpoint.
- A fleet membership for the cluster, which Config Sync uses in the next stage.
- Cluster outputs: `cluster_name`, `cluster_location`, `cluster_endpoint`, and `get_credentials_command`.

## What stage 3 adds

- Config Sync on the `glab-dev` fleet membership, syncing `gitops/bootstrap/dev` from `main`.
- A minimal Argo CD in the `argocd` namespace with four pods: server, repo server, application controller, and Redis.
- Jenkins from the official Helm chart and AWX from the AWX Operator Helm chart, both kept small for Autopilot.
- `make sleep` and `make wake` to scale the Jenkins controller and the AWX web and task pods to zero and back.

## Layout

```text
.
├── infra/
│   ├── dev/          # VPC, firewall rules, NAT, Artifact Registry, GKE Autopilot for dev
│   └── prod/         # VPC, firewall rules, NAT, Artifact Registry for prod
├── gitops/
│   ├── bootstrap/dev # Config Sync directory: minimal Argo CD and root-app
│   └── components/   # earlier component manifests, not synced
├── argocd-apps/
│   ├── dev/          # Jenkins and AWX Applications for the dev cluster
│   └── prod/         # placeholder Applications for a future prod cluster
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
4. Open a pull request that changes `infra/dev` or `infra/prod`.

Day-to-day changes go through pull requests. A pull request that touches `infra/dev` or `infra/prod` runs a Checkov security scan and gets a Terraform plan comment for that environment. Merging to `main` applies the environments that changed.

## Documentation

- [Architecture](architecture.md)
- [Account rotation and bootstrap](account-rotation.md)
- [GitOps and Argo CD](gitops.md)
- [CI/CD pipeline](cicd.md)
