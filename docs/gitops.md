# GitOps and Argo CD

Platform installation and application delivery are separate layers.

```mermaid
flowchart TD
  tf["Terraform addons.tf"] --> cs["Config Sync on GKE"]
  cs --> comp["RootSync: gitops/components/addon"]
  cs --> boot["RootSync: gitops/bootstrap/env"]
  comp --> argocd["Argo CD"]
  boot --> root["root-app Application"]
  root --> apps["argocd-apps/env"]
  apps --> podinfo["podinfo"]
```

## Config Sync

Terraform enables Config Sync through the fleet feature `configmanagement`. It does not point Config Sync at a single root directory. Instead, `addons.tf` creates a `RootSync` for each enabled entry in `addons`:

| Addon | Directory |
| --- | --- |
| `argocd` | `gitops/components/argocd` |
| `awx` | `gitops/components/awx` |
| `jenkins` | `gitops/components/jenkins` |

When `argocd` is true, Terraform also syncs `gitops/bootstrap/<env>`. That directory contains the Argo CD `root-app` Application.

The repository is public, so each `RootSync` uses `auth: none`.

Config Sync renders a directory with Kustomize when it contains `kustomization.yaml`. Each component directory is a Kustomize base:

- `argocd` installs the upstream Argo CD manifest into the `argocd` namespace.
- `awx` installs the AWX Operator and a small `AWX` instance.
- `jenkins` installs the Jenkins Operator and a small `Jenkins` instance.

## Argo CD app-of-apps

`gitops/bootstrap/dev/root-app.yaml` and `gitops/bootstrap/prod/root-app.yaml` are Argo CD Applications. Each one points at this repository on `main`:

- dev: `argocd-apps/dev`
- prod: `argocd-apps/prod`

Both use automated sync with prune and self-heal.

## Application folders

The application folders are flat:

```text
argocd-apps/
├── dev/
│   └── podinfo.yaml
└── prod/
    └── podinfo.yaml
```

`podinfo` is a Helm chart from `https://stefanprodan.github.io/podinfo`. It is small enough for Autopilot and is enough to confirm that Argo CD can deploy after the cluster is created.

Add another application by committing another `Application` manifest to `argocd-apps/dev` or `argocd-apps/prod`. No Terraform change is required for application-only updates. Config Sync and Argo CD read `main` directly.
