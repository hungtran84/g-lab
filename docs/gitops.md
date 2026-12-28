# GitOps and Argo CD

Stage 3 is dev only. `prod` has no cluster, so nothing in this page is applied there.

```mermaid
flowchart TD
  tf["Terraform infra/dev/configsync.tf"] --> cs["Config Sync on glab-dev"]
  cs --> boot["gitops/bootstrap/dev"]
  boot --> argocd["Minimal Argo CD"]
  boot --> root["root-app"]
  root --> apps["argocd-apps/dev"]
  apps --> jenkins["Jenkins"]
  apps --> awxop["AWX Operator"]
  apps --> awx["AWX glab-awx"]
```

## Config Sync

`infra/dev/configsync.tf` enables the fleet feature `configmanagement` and configures the `glab-dev` membership:

- Repository: `https://github.com/hungtran84/g-lab.git`, branch `main`
- `policy_dir`: `gitops/bootstrap/dev`
- `source_format`: `unstructured`
- `secret_type`: `none`, because the repository is public
- `prevent_drift`: `true`

The directory is plain YAML, so Config Sync does not need to render Kustomize. It contains:

- `namespace.yaml`: the `argocd` namespace
- `argocd-install.yaml`: Argo CD v3.6.7 without Dex, notifications, and the ApplicationSet controller
- `appproject.yaml`: the `lab-dev` AppProject
- `root-app.yaml`: the root Application that watches `argocd-apps/dev`

The empty upstream `argocd-secret` is omitted. Argo CD creates that Secret itself, including the initial admin password. If Config Sync managed it, drift prevention would fight those writes.

## Minimal Argo CD

Only four pods run: `argocd-server`, `argocd-repo-server`, `argocd-application-controller`, and `argocd-redis`.

Every container and init container sets explicit requests, because Autopilot assigns 0.5 vCPU and 2 GiB to a container that declares none:

| Container | CPU request | Memory request |
| --- | --- | --- |
| `argocd-server` | 100m | 256Mi |
| `argocd-repo-server` and its `copyutil` init container | 100m and 50m | 256Mi and 128Mi |
| `argocd-application-controller` | 150m | 384Mi |
| `argocd-redis` and its `secret-init` init container | 50m | 128Mi |

`argocd-cmd-params-cm` sets `server.insecure: "true"` so the UI works through `kubectl port-forward` over HTTP. `argocd-rbac-cm` sets `policy.default: role:readonly`. The built-in `admin` user is unchanged.

`lab-dev` allows the repository and the Jenkins and AWX Operator chart repositories, and allows destinations in `argocd`, `jenkins`, and `awx`.

## Jenkins and AWX

`root-app` syncs `argocd-apps/dev` with prune and self-heal. Argo CD directory sync is not recursive, so the AWX custom resource in `argocd-apps/dev/awx` is applied only by the `awx` Application.

| Application | Source | Namespace |
| --- | --- | --- |
| `jenkins` | Helm chart `jenkins` 5.16.3 from `https://charts.jenkins.io` | `jenkins` |
| `awx-operator` | Helm chart `awx-operator` 3.2.1 from `https://ansible-community.github.io/awx-operator-helm/` | `awx` |
| `awx` | `argocd-apps/dev/awx/glab-awx.yaml` | `awx` |

Jenkins uses release name `jenkins`, so the controller StatefulSet is named `jenkins`. The controller requests 100m CPU and 512Mi memory, the home PVC is 8Gi on `standard-rwo`, and `controller.sidecars.configAutoReload.enabled` is `false`. Kubernetes agents are enabled and disappear after each build.

AWX is named `glab-awx`. `projects_persistence` is `false`, execution environments are ephemeral, and Postgres uses an 8Gi volume. Web, task, execution environment, Redis, rsyslog, init, and Postgres containers all set small requests.

## Sleep and wake

KEDA is not used. Jenkins build agents and AWX execution environments already stop when idle. To stop the always-on controllers while keeping their disks:

```bash
make kubeconfig PROJECT_ID=<dev-project-id>
make sleep
make wake
```

`make sleep` scales StatefulSet `jenkins` to 0 and patches `glab-awx` with `web_replicas: 0` and `task_replicas: 0`. `make wake` sets those values back to 1. The AWX Postgres pod stays running so the database volume is kept.

The Jenkins Application ignores `/spec/replicas` on StatefulSet `jenkins`. The AWX Application ignores `/spec/replicas`, `/spec/web_replicas`, and `/spec/task_replicas` on `AWX/glab-awx`. Both set `RespectIgnoreDifferences=true`, so self-heal does not undo sleep or wake.

## Access the UIs

The cluster is not public. Use port-forward after `make kubeconfig`.

Argo CD, then open `http://localhost:8080`. The user is `admin`. Read the initial password with `kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d`.

```bash
kubectl -n argocd port-forward svc/argocd-server 8080:80
```

Jenkins, then open `http://localhost:8081`. The user is `admin`. Read the password with `kubectl -n jenkins get secret jenkins -o jsonpath='{.data.jenkins-admin-password}' | base64 -d`.

```bash
kubectl -n jenkins port-forward svc/jenkins 8081:8080
```

AWX, then open `http://localhost:8082`. The user is `admin`. Read the password with `kubectl -n awx get secret glab-awx-admin-password -o jsonpath='{.data.password}' | base64 -d`.

```bash
kubectl -n awx port-forward svc/glab-awx-service 8082:80
```
