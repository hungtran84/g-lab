# Changelog

All notable changes to KubeLab are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses semantic versions. Component repositories
(glab-operator, glab-api, glab-web) are tagged `vX.Y.Z`; this repository is
tagged `kubelab-vX.Y.Z`. Chart versions match the platform version.

## [0.1.0] - 2026-12-31

Kubernetes-only baseline. Chart `0.1.1` is the same baseline with images and
scenarios pinned by digest.

### Added

- 14 hands-on CKA/CKS labs written as YAML scenarios: crashloop debug, node
  drain and maintenance, resource quota fix, rolling update rollback, service
  DNS fix, storage with ConfigMap and emptyDir, taints and affinity,
  multi-node isolation and taint, NetworkPolicy zero trust, Pod Security
  hardening, RBAC cluster audit, RBAC least privilege, secrets file mount,
  supply chain image digest. Multi-node labs run on simulated nodes.
- Neutral web UI (catalog with exam and domain filters, instructions next to
  the terminal). The terminal prompt is `student@controlplane`.
- Google sign-in (SSO) through Auth.js; the web frontend issues an identity
  cookie that the api verifies.
- One isolated Kubernetes lab cluster per session, created by the Go operator
  from the `LabSession` CRD. TTL 2 hours.
- Per-lab quotas (ResourceQuota 2 CPU, 3Gi memory, 4Gi ephemeral storage,
  20 pods) and PriorityClass.
- Lab NetworkPolicy isolation with a toggle `networkPolicy.enabled`
  (default true) for clusters whose CNI does not enforce NetworkPolicy.
- Platform pods run non-root (UID/GID 65532) with restricted security
  contexts; the platform namespace enforces Pod Security restricted.
- Container images published to public GHCR:
  `ghcr.io/hungtran84/glab-web`, `glab-api`, `glab-operator`.
- Scenario catalog published as an OCI artifact
  `ghcr.io/hungtran84/kubelab-scenarios`. The api and operator pull the
  pinned version anonymously and cache it in an emptyDir. Sources: `oci`
  (default), `configmap` (air-gapped), `embedded`.
- Helm umbrella chart `kubelab` with values for gke-autopilot, k3s, eks and
  kind, published to `oci://ghcr.io/hungtran84/charts/kubelab`.
- lab1 (GKE) deployed by Argo CD from `charts/kubelab` with
  `values-gke-autopilot.yaml`.
- Operator cluster configuration from values: DNS resolver IPs, denied egress
  CIDRs, storage class, node selector, runtime class, images, registry mirror.

### Components

| Component | Version | Image digest |
|---|---|---|
| glab-operator | v0.1.0 (870f02b) | `ghcr.io/hungtran84/glab-operator:v0.1.0@sha256:3f5809d5731e31ca90027d16b9e04d3ba356ad203d965e47326c359327fc8b8e` |
| glab-api | v0.1.0 (328ac5c) | `ghcr.io/hungtran84/glab-api:v0.1.0@sha256:79e4c6dd55262cff64ff74b2be016e21d956bd5d97c1b705859d59775255a012` |
| glab-web | v0.1.0 (cf73095) | `ghcr.io/hungtran84/glab-web:v0.1.0@sha256:e085de1bde19e45adbfa0b53e3ecd055877fc23b24e3a380cf5a9dcffad5c4a2` |
| scenarios | v0.1.0 | `ghcr.io/hungtran84/kubelab-scenarios:v0.1.0@sha256:3e42056b22ecfbc748e4f01cef1586545558605ec578936fe55a5d09734ae318` |
| g-lab chart | kubelab-v0.1.0 (ef3719a), chart 0.1.0 and 0.1.1 | chart 0.1.0 uses `sha-*` tags, chart 0.1.1 pins the digests above |
| cloudflared | 2026.12.2 | `sha256:1984c699f48667554b8249e4f4953bf3d217ec20a9f6974a3770fb79712087e4` |

### Known limitations

- Multi-node labs use simulated nodes: `kubectl logs` and `kubectl exec`
  do not work on pods scheduled to those nodes.
- Single-node labs show the host cluster node names.
- The quick tunnel URL changes whenever the cloudflared pod is recreated;
  `global.publicURL` (AUTH_URL) must then be updated.
- GKE Autopilot can fail to add e2 nodes because of capacity stockouts.
- The scenario catalog is copied three times in the chart (`scenarios/`,
  `charts/api/scenarios/`, `charts/operator/scenarios/`) for the
  ConfigMap fallback.
- Scenario source `git` is reserved and not implemented.
