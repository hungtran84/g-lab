# CI/CD pipeline

The workflow is trunk-based. `main` is the only long-lived branch. A merge to `main` deploys every environment whose Terraform directory changed.

```mermaid
sequenceDiagram
  participant Dev as Developer
  participant PR as Pull request
  participant Main as main
  participant CI as GitHub Actions
  participant GCP as GCP

  Dev->>PR: Change infra/dev or infra/prod
  PR->>CI: pull_request
  CI->>CI: Detect changed environments
  CI->>CI: Checkov security scan
  CI->>GCP: terraform plan
  CI->>PR: Sticky plan comment with check status
  PR->>Main: Merge
  Main->>CI: push
  CI->>CI: Checkov security scan
  CI->>GCP: terraform apply
```

## Change detection

`.github/workflows/terraform.yml` runs on pull requests to `main`, pushes to `main`, and manual dispatch.

On pull requests and pushes, `dorny/paths-filter` checks:

- `infra/dev/**`
- `infra/prod/**`
- `.github/workflows/terraform.yml`, which selects both environments

The matching environments become the job matrix. If none of these paths changed, the Terraform job is skipped. A change under `gitops/` or `argocd-apps/` does not run Terraform, because Config Sync and Argo CD reconcile those directories themselves.

Manual dispatch builds the matrix from the `env` input: `dev`, `prod`, or `all`.

## Authentication

The workflow uses GitHub OIDC. It does not store a Google Cloud key. `google-github-actions/auth` exchanges the workflow token for the `terraform-ci` service account created by bootstrap.

The OIDC configuration is read from GitHub Actions secrets:

- `secrets.GCP_WIF_PROVIDER`: the Workload Identity provider
- `secrets.GCP_SA_EMAIL`: the `terraform-ci` service account

The environment selects the project from repository variables:

- `dev` uses `vars.DEV_PROJECT_ID`
- `prod` uses `vars.PROD_PROJECT_ID`

The state bucket comes from `vars.TF_STATE_BUCKET`.

Each environment has its own concurrency group, `terraform-<env>`, so two runs cannot write the same state at the same time.

## Security scanning

Before `terraform plan` or `terraform apply`, Checkov scans `infra/<env>` with the Terraform framework, including the downloaded official modules. The scan does not use soft fail, so any finding fails the job and blocks the merge.

Intentional exceptions are recorded next to the resource with a `# checkov:skip=<CHECK_ID>:<reason>` comment:

- `CKV_TF_1`: official Google modules are pinned by registry version instead of a Git commit hash.
- `CKV_GCP_84`: Artifact Registry uses Google-managed encryption instead of customer-managed keys.
- `CKV2_GCP_18`: firewall rules are declared in `firewall.tf`, but Checkov does not link them to a network created inside a module.
- `CKV_GCP_26`: VPC Flow Logs are intentionally disabled to avoid Vended Network Logs charges ($0.25/GiB).
- `CKV_GCP_69`: GKE Autopilot always runs the GKE metadata server and manages node configuration.
- `CKV_GCP_12`: GKE Autopilot uses Dataplane V2, which enforces Kubernetes NetworkPolicy.
- `CKV_GCP_61`: Intranode visibility is left off to avoid extra network telemetry charges.

## Pull request plans

For each selected environment, the workflow runs `terraform fmt -check`, `terraform init`, `terraform validate`, the Checkov scan, and `terraform plan`. It then creates or updates one comment per environment, identified by `<!-- terraform-plan:dev -->` or `<!-- terraform-plan:prod -->`. The comment header shows the result of fmt, validate, Checkov, and plan. The plan is inside a collapsed `details` block. Later pushes to the same pull request update that comment instead of adding another one. Plans longer than 60,000 characters are truncated so the comment stays within GitHub's limit.

## Merge and manual runs

A push to `main` scans each changed environment with Checkov and then applies it with `terraform apply -auto-approve`.

Manual dispatch can run `plan`, `apply`, or `destroy` for `dev`, `prod`, or `all`. Use apply after bootstrapping a new account. Use destroy to remove an environment before the trial ends.

## Documentation

`.github/workflows/docs.yml` builds this site with `mkdocs build --strict` and publishes it to GitHub Pages when `docs/` or `mkdocs.yml` changes on `main`. It can also be started manually.
