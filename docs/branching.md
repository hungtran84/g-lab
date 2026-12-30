# Branching & Release Model

All repositories in the g-lab platform (`hungtran84/g-lab`, `hungtran84/glab-web`, `hungtran84/glab-api`) use **trunk-based development**.

## Branches

- `main`: protected trunk branch, always deployable.
  - Merges to `main` in `glab-web` and `glab-api` build and push `sha-<short>` and `main` container images to Google Artifact Registry via GitHub OIDC Workload Identity Federation.
  - Merges to `main` in `g-lab` are reconciled automatically by Config Sync and Argo CD onto `glab-dev`.
- Short-lived working branches: `feat/*`, `fix/*`, `chore/*`.

## Pull Requests & Commits

- Squash merge only, linear history enforced, branches auto-deleted on merge.
- Conventional Commits enforced on PR titles (`feat:`, `fix:`, `chore:`, `docs:`, `ci:`, `refactor:`).
- Required status checks on `glab-web` and `glab-api`: `lint-and-test`, `docker`.

## Releases & CD

- Application repos use `release-please` to manage semver tags (`vX.Y.Z`) and `CHANGELOG.md`; pushing a tag publishes the `vX.Y.Z` image tag.
- CD uses GitOps image-tag bumps into `gitops/apps/dev/<app>/kustomization.yaml` (rather than Argo CD Image Updater) to avoid extra controller memory/CPU overhead on the tight Free Trial GKE Autopilot cluster while keeping full Git auditability.
