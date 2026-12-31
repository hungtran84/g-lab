# Multi-cluster KubeLab

KubeLab runs the same platform on any Kubernetes cluster: GKE Autopilot today,
and also k3s (the original target, with Cilium and Ceph), EKS, or others. Each
cluster is reached at its own hostname `lab<N>.hungtran.dev` through a
Cloudflare named tunnel that runs inside the cluster. `lab1` is the current
GKE cluster.

The UI stays neutral on every cluster: users only see KubeLab, and nothing in
the pages or the terminal reveals the cluster provider or the lab runtime.

## Layout

```
gitops/
  base/
    glab-api/            BFF: proxies / to glab-web, serves /api and /ws
    glab-operator/       operator, CRD, RBAC, cluster-config ConfigMap
    glab-web/            frontend, plus cloudflared-quick.yaml (quick tunnel)
    named-tunnel/        cloudflared named tunnel (2 replicas, token from Secret)
  overlays/
    gke-autopilot/       lab1, the current cluster
      glab-api/ glab-operator/ glab-web/
    k3s/                 example, not deployed (lab2 in the examples)
    eks/                 example, not deployed (lab3 in the examples)
  apps/dev/<component>/  compatibility path: points at overlays/gke-autopilot
  bootstrap/dev/         Argo CD install, and GKE-only ComputeClass and CapacityQuota
argocd-apps/dev/         Argo CD Applications (each has resources-finalizer.argocd.argoproj.io)
```

The Argo CD Applications still read `gitops/apps/dev/<component>`, which now
includes the `gke-autopilot` overlay. That overlay renders the same resources
as before the restructure, plus the new `cluster-config` ConfigMap. Another
cluster points its Applications at `gitops/overlays/<provider>/<component>`.

| Concern | Where it is set | gke-autopilot (lab1) | k3s | eks |
|---|---|---|---|---|
| Public URL / `AUTH_URL` | `overlays/<provider>/glab-web` patch | current quick tunnel URL | `https://lab2.hungtran.dev` | `https://lab3.hungtran.dev` |
| Tunnel | `glab-web` overlay | quick tunnel (named tunnel off until its token exists) | named tunnel | named tunnel |
| Image registry | `images:` in the overlay | Artifact Registry | mirror or pull secret | mirror or pull secret |
| Node sizing | bootstrap, provider only | default ComputeClass, CapacityQuota 6 nodes | node pool of the cluster | node group |
| Lab network policy, placement, images | `cluster-config` ConfigMap | defaults | k3s CIDRs, `local-path` | VPC CIDRs, `gp3` |

GKE-only objects (the default ComputeClass and the CapacityQuota) stay in
`gitops/bootstrap/dev` and are applied only on GKE. Other clusters do not
install them.

## Cluster configuration for the operator

The operator reads the ConfigMap `cluster-config` in its own namespace once at
startup. Every key is optional. An environment variable with the same name on
the operator Deployment overrides the ConfigMap, and a missing key keeps the
built-in default, which matches the original GKE behaviour. After editing the
ConfigMap, restart the operator: `kubectl -n glab-platform rollout restart deploy/glab-operator`.

| Key | Default | Meaning |
|---|---|---|
| `PLATFORM_NAMESPACE` | `glab-platform` | Namespace allowed to reach the lab API server (port 8443) |
| `DNS_SERVER_IPS` | empty | Empty allows DNS egress to any resolver. A comma list restricts DNS egress to those IPs, for example a NodeLocal DNS address |
| `DENIED_EGRESS_CIDRS` | `10.10.0.0/20,10.20.0.0/16,169.254.169.254/32` | Excluded from HTTPS egress: node and pod ranges, cloud metadata |
| `STORAGE_CLASS` | empty | Reserved. Lab control planes use emptyDir, so no PVC is created per lab |
| `NODE_SELECTOR` | empty | `key=value,...` applied to lab control-plane and shell pods |
| `RUNTIME_CLASS` | empty | `runtimeClassName` for lab control-plane and shell pods, for example a sandbox runtime |
| `VCLUSTER_IMAGE`, `K8S_DISTRO_IMAGE`, `LAB_SHELL_IMAGE` | pinned images | Lab runtime images, for example from an internal mirror |
| `IMAGE_REGISTRY` | empty | Mirror that replaces docker.io for scenario workload images |

The code has no provider branches. Differences between clusters are only values.

NetworkPolicy enforcement depends on the CNI. Cilium (the k3s target), GKE
dataplane V2, and EKS with network policy enabled all enforce the standard
NetworkPolicy objects the operator creates. k3s with its default flannel does
not enforce them, so install Cilium on k3s.

## Named tunnel per cluster

`gitops/base/named-tunnel` runs `cloudflared` with 2 replicas. The connector
reads `TUNNEL_TOKEN` from the Secret `cloudflared-token` (key `token`). The
tunnel is remotely managed, so the route is set in Cloudflare: public hostname
`lab<N>.hungtran.dev` to `http://glab-api.glab-platform.svc:80`. `glab-api`
serves `/`, `/api` and `/ws` on one origin, so one route is enough. No
LoadBalancer, Ingress, or public IP is needed.

The overlay supports both tunnels. The quick tunnel stays on for lab1 until the
named tunnel token exists. To turn the named tunnel on, add
`../../../base/named-tunnel` to the `resources` of the `glab-web` overlay.
To turn the quick tunnel off, add the `$patch: delete` for Deployment
`cloudflared` shown in the k3s and eks overlays.

## Google sign-in on several hosts

Auth.js builds the callback from `AUTH_URL`, so each cluster sets its own
`AUTH_URL`. In the Google OAuth client, add one redirect URI per host and keep
the existing ones:

- `https://lab1.hungtran.dev/api/auth/callback/google`
- `https://lab2.hungtran.dev/api/auth/callback/google`
- and so on

The same Google client ID and secret can be reused on every cluster. Each
cluster needs its own `glab-auth` Secret with `AUTH_SECRET`,
`AUTH_GOOGLE_ID`, and `AUTH_GOOGLE_SECRET`. Cookies are host-only, so a
session on lab1 is separate from a session on lab2. While the Google consent
screen is in testing, the signed-in accounts must stay in the test user list.

## Onboarding a new cluster

1. Pick the next number, `lab<N>`, and the overlay that matches the provider (`k3s`, `eks`, or a copy of one).
2. Install a CNI that enforces NetworkPolicy (Cilium on k3s).
3. Install Argo CD, for example from `gitops/bootstrap/dev/argocd-install.yaml`. Skip the GKE ComputeClass and CapacityQuota unless the cluster is GKE Autopilot.
4. Make images pullable: mirror the platform images to a registry the cluster can read and set `images:` in the overlay, or create an image pull Secret and reference it from the ServiceAccounts.
5. Create namespace `glab-platform` with the restricted Pod Security labels from `argocd-apps/dev/namespace-glab-platform.yaml`, and create the Secret `glab-auth`.
6. In Cloudflare, create a named tunnel for `lab<N>`, add the public hostname `lab<N>.hungtran.dev` to `http://glab-api.glab-platform.svc:80`, and store the token:
   `kubectl -n glab-platform create secret generic cloudflared-token --from-literal=token=<TUNNEL_TOKEN>`
7. Set `AUTH_URL` to `https://lab<N>.hungtran.dev` in the overlay, and add `https://lab<N>.hungtran.dev/api/auth/callback/google` to the Google OAuth client.
8. Set the pod and Service CIDRs in `DENIED_EGRESS_CIDRS`, and optionally the DNS resolver IPs, node selector, runtime class, and registry mirror in `cluster-config`.
9. Create the AppProject and the three Applications pointing at `gitops/overlays/<provider>/<component>`. Keep `resources-finalizer.argocd.argoproj.io` on every Application.
10. Check: `https://lab<N>.hungtran.dev` returns 200, Google sign-in works, `/api/v1/scenarios` lists the catalog, and a lab starts and opens its terminal.
