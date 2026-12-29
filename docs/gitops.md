# GitOps and Argo CD

Stage 3 is dev only. `prod` has no cluster, so nothing in this page is applied there. The dev lab runs only Argo CD.

```mermaid
flowchart TD
  tf["Terraform infra/dev/configsync.tf"] --> cs["Config Sync on glab-dev"]
  cs --> boot["gitops/bootstrap/dev"]
  boot --> argocd["Minimal Argo CD"]
  boot --> root["root-app"]
  root --> apps["argocd-apps/dev"]
  apps --> placeholder["lab-dev-apps-placeholder ConfigMap"]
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

The empty upstream `argocd-secret` is kept and annotated with `client.lifecycle.config.k8s.io/mutation: ignore`. Config Sync creates the Secret when it is missing, which `argocd-server` requires at startup, and then ignores later changes that Argo CD writes into it, including the admin password hash and `server.secretkey`. `configmanagement.gke.io/managed: disabled` is not used, because that annotation stops Config Sync from creating the object.

## Minimal Argo CD

Only four pods run, each with one replica: `argocd-server`, `argocd-repo-server`, `argocd-application-controller`, and `argocd-redis`. Dex, the notifications controller, the ApplicationSet controller, and Redis HA are not installed.

Every container and init container sets explicit requests, because Autopilot assigns 0.5 vCPU and 2 GiB to a container that declares none. Requests are trimmed for a lab with almost no applications. Each container sets a memory limit with headroom above its request, and no CPU limit, so CPU can burst when a sync runs:

| Container | CPU request | Memory request | Memory limit |
| --- | --- | --- | --- |
| `argocd-server` | 50m | 128Mi | 256Mi |
| `argocd-repo-server` | 50m | 128Mi | 384Mi |
| `copyutil` init container of the repo server | 50m | 64Mi | 128Mi |
| `argocd-application-controller` | 50m | 256Mi | 512Mi |
| `argocd-redis` | 50m | 64Mi | 128Mi |
| `secret-init` init container of Redis | 50m | 64Mi | 128Mi |

The four pods request 200m CPU and 576Mi memory in total, down from 400m CPU and 1Gi. Every request is at least the Autopilot bursting minimum of 50m CPU and 52Mi memory, and every CPU to memory ratio is between 1:1 and 1:6.5.

`argocd-cmd-params-cm` sets `server.insecure: "true"` so the UI works through `kubectl port-forward` over HTTP. `argocd-rbac-cm` sets `policy.default: role:readonly`. The built-in `admin` user is unchanged.

`lab-dev` allows only the `https://github.com/hungtran84/g-lab.git` repository and destinations in the `argocd` namespace.

## Applications

`root-app` syncs `argocd-apps/dev` with prune and self-heal. The directory holds one ConfigMap, `lab-dev-apps-placeholder`, in the `argocd` namespace. Argo CD reports a `ComparisonError` when a directory source contains no Kubernetes manifests, so the ConfigMap keeps `root-app` Synced and Healthy while there are no lab applications. Replace it with Application manifests when the lab needs them. Argo CD directory sync is not recursive, so files in subdirectories are ignored.

## Removing Jenkins and AWX

Earlier versions of the lab deployed Jenkins and AWX from `argocd-apps/dev`. Those Applications were removed, and `root-app` pruned the Application objects. The Applications did not set the `resources-finalizer.argocd.argoproj.io` finalizer, so pruning them did not delete the resources they created. The workloads, Services, and 8Gi persistent volume claims in the `jenkins` and `awx` namespaces, plus the AWX operator CRDs, stayed in the cluster.

The cleanup was done through Git, without manual deletion:

1. The Jenkins, AWX Operator, and AWX Applications were added back with the `resources-finalizer.argocd.argoproj.io` finalizer, so they adopted the existing resources. A temporary `awx-crds` Application listed the four AWX CRDs, and `cleanup-namespaces.yaml` let `root-app` adopt the `jenkins` and `awx` namespaces, which were created with `CreateNamespace=true`.
2. The `awx` Application was removed first, so Argo CD deleted the `glab-awx` custom resource while the operator still ran.
3. The `jenkins`, `awx-operator`, and `awx-crds` Applications were removed, and Argo CD deleted the Jenkins resources, including the Jenkins claim, and the operator with its cluster RBAC. Argo CD does not delete CRDs, by design, so the four AWX CRDs stayed.
4. `cleanup-namespaces.yaml` was removed, so `root-app` pruned both namespaces and the retained AWX Postgres claim. The same commit declared the four AWX CRDs in `gitops/bootstrap/dev`, so Config Sync adopted them.
5. The CRD manifests were removed from `gitops/bootstrap/dev`, so Config Sync pruned the four AWX CRDs.

The dev lab now runs only Argo CD. `argocd-apps/dev` keeps the placeholder ConfigMap so `root-app` has a non-empty directory and stays Synced and Healthy. Every Application in this repository sets the `resources-finalizer.argocd.argoproj.io` finalizer.

## Access the UI

The cluster is not public. Use port-forward after getting credentials.

```bash
make kubeconfig PROJECT_ID=<dev-project-id>
make argocd
```

Then open `http://localhost:8080`. The user is `admin`. Read the initial password with `kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d`.
