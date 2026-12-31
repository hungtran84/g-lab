# Install KubeLab with Helm

The umbrella chart `charts/kubelab` installs the whole platform: web, api,
operator, the LabSession CRD, RBAC, the cluster-config ConfigMap, optional
Cloudflare tunnels and optional NetworkPolicies.

```
charts/kubelab/
  Chart.yaml              dependencies: web, api, operator, cloudflared
  values.yaml             defaults
  values-gke-autopilot.yaml   lab1, the current cluster
  values-k3s.yaml         k3s with Cilium
  values-eks.yaml         EKS
  values-kind.yaml        local kind, NetworkPolicy off
  crds/labsessions.lab.glab.io.yaml
  scenarios/              the 14 labs, used by the configmap fallback
  templates/              NOTES.txt, platform NetworkPolicy, scenarios ConfigMap, optional CRD
  charts/{web,api,operator,cloudflared}/
```

## New cluster

```bash
kubectl create namespace glab-platform
kubectl label namespace glab-platform \
  pod-security.kubernetes.io/enforce=restricted \
  pod-security.kubernetes.io/audit=restricted \
  pod-security.kubernetes.io/warn=restricted

# Sign-in secrets, created out of band. Never commit them.
kubectl -n glab-platform create secret generic glab-auth \
  --from-literal=AUTH_SECRET=... \
  --from-literal=AUTH_GOOGLE_ID=... \
  --from-literal=AUTH_GOOGLE_SECRET=...

# Only for the named tunnel:
kubectl -n glab-platform create secret generic cloudflared-token --from-literal=token=...

helm install kubelab oci://ghcr.io/hungtran84/charts/kubelab \
  --version 0.1.0 -n glab-platform -f values-k3s.yaml
```

From a Git checkout:

```bash
helm install kubelab charts/kubelab -n glab-platform -f charts/kubelab/values-k3s.yaml
```

The GKE-only default ComputeClass and CapacityQuota are not part of the chart.
They stay in `gitops/bootstrap/dev`.

## Main values

| Value | Meaning |
|---|---|
| `global.publicURL` | Public URL, set as `AUTH_URL` of the web frontend |
| `global.auth.existingSecret` | Secret with `AUTH_SECRET`, `AUTH_GOOGLE_ID`, `AUTH_GOOGLE_SECRET` |
| `global.scenarios.source` | `oci` (default), `configmap` (air-gapped), `embedded`; `git` is reserved |
| `global.scenarios.oci.ref` | Scenario artifact, default `ghcr.io/hungtran84/kubelab-scenarios:v0.1.0` |
| `global.networkPolicy.enabled` | Default true. Controls lab isolation policies and the platform egress policy |
| `global.clusterConfig.*` | DNS resolver IPs, denied egress CIDRs, storage class, node selector, runtime class, images, registry mirror |
| `cloudflared.quick.enabled` / `cloudflared.named.enabled` | Quick tunnel (random URL) and named tunnel (token Secret) |
| `crd.template` | Render the CRD from templates so `helm upgrade` can update it |

When `networkPolicy.enabled` is true, NOTES.txt warns that the CNI must
enforce NetworkPolicy. Flannel does not.

## Scenarios

Scenarios live in `scenarios/` of this repository. The workflow
`.github/workflows/scenarios.yml` validates them and pushes them with oras to
`ghcr.io/hungtran84/kubelab-scenarios:<version>`. It runs on a tag
`scenarios-v*` or manually. The api and operator pull the pinned tag
anonymously, cache it in an emptyDir and log the loaded digest. The api also
reports the source and version in `/healthz`.

## Images

web, api and operator images are built on pushes to main and pushed to
`ghcr.io/hungtran84/<name>:sha-<commit>`.

## Security

All platform pods run as UID/GID 65532, non-root, with RuntimeDefault seccomp,
no privilege escalation, all capabilities dropped and a read-only root
filesystem. Writable paths are emptyDir volumes. The platform namespace
enforces Pod Security restricted.
