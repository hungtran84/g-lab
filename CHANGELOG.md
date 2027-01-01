# Changelog

All notable changes to KubeLab are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses semantic versions. Component repositories
(glab-operator, glab-api, glab-web) are tagged `vX.Y.Z`; this repository is
tagged `kubelab-vX.Y.Z`. Chart versions match the platform version.

## [kubelab-0.12.2] - 2027-01-01

### Fixed
- **devops-bot (0.1.2)**: bumped image to ghcr.io/hungtran84/glab-devops-bot:v0.1.2@sha256:b9daf2dc9950b632d700046ec564968f05813d67390ba6b8bd1b5821898c8e24 fixing mcp-grafana v2.10 datasource UID resolution (list_datasources dict response and type parameter), handling empty Prometheus series gracefully, adding dedicated count_active_labs cross-check tool, and adding structured Slack/tool-call INFO logging.

## [kubelab-0.12.1] - 2027-01-01

### Fixed
- **devops-bot (0.1.1)**: bumped image to ghcr.io/hungtran84/glab-devops-bot:v0.1.1@sha256:0bd670f7d341193ab4ec6d55473e105ab65b2173a7ccc7a094daa517e21a4651 fixing Cloudflare Workers AI multi-turn tool calling (content: null sanitization) and updating the agent system prompt to consult rag_retrieve for runbook/debugging questions.

## [kubelab-0.12.0] - 2027-01-01

### Added
- **DevOps Slack bot subchart (devops-bot 0.1.0)** in the kubelab umbrella chart (image ghcr.io/hungtran84/glab-devops-bot:v0.1.0@sha256:eb5b266f26164d15809cfa85e906161f471e022adbd4b02e1f92d0b50046c928, multi-arch amd64/arm64).
  - Runs on ComputeClass platform, non-root UID 65532, PSS restricted, readOnlyRootFilesystem: true.
  - Least-privilege read-only ClusterRole (glab-devops-bot-readonly, no Secret access) for pods, events, nodes, namespaces, deployments, LabSession CRs, and Argo CD Application CRs.
  - Optional gated write Role disabled by default (devops-bot.writeActionsEnabled: false).
- **Terraform (infra/dev/cloudsql.tf)**: added least-privilege GSA kubelab-devops-bot@glab-dev-2712.iam.gserviceaccount.com with roles/cloudsql.client, roles/cloudsql.instanceUser, Workload Identity binding to glab-platform/glab-devops-bot, and Cloud SQL IAM user kubelab-devops-bot@glab-dev-2712.iam (SELECT-only grants on users, lab_runs, credit_ledger).
- **NetworkPolicy**: allowed egress on TCP 8000 to namespace observability (mcp-grafana) and extended kubelab-api-database-egress to include glab-devops-bot.

## [Unreleased]

### Changed
- Grafana (obs-grafana): enabled Cloudflare Access JWT SSO ([auth.jwt] on Cf-Access-Jwt-Assertion) verified against hungtran-dev.cloudflareaccess.com JWKS, issuer, and Grafana (lab1) AUD; strictly maps only hungtran177@gmail.com to GrafanaAdmin (role_attribute_strict=true), disables public sign-up and anonymous access, and keeps the built-in admin Secret as break-glass while preserving mcp-grafana Service Account token auth.

## [kubelab-v0.11.0] - 2026-12-31

### Added
- Minimal self-hosted OLGTM observability stack in namespace observability via Argo CD (OTel Collector, Prometheus, Loki SingleBinary on GCS, Tempo SingleBinary on GCS, Grafana with provisioned datasources and 2 starter dashboards, and mcp-grafana Viewer MCP server).
- Terraform (infra/dev/observability.tf): GCS buckets glab-dev-2712-loki and glab-dev-2712-tempo (asia-southeast1, 14-day delete lifecycle), GSAs kubelab-loki and kubelab-tempo, scoped bucket IAM and Workload Identity bindings.
- Chart option global.observability.otlpEndpoint (default empty; no change to default renders) and observability namespace egress rules when enabled.
- Updated pinned multi-arch images: glab-api v0.8.0, glab-operator v0.4.0, glab-web v0.8.0.

## [0.10.0] - 2026-12-31

### Added

- web v0.7.0 (`103cec8`, digest `sha256:a69415c94b103e2743b454a20e9b3e017823ae48d07af3b4dba6999fa1a6e8a1`): fixes immediate `CoinBadge` loading after Dev login (zero 401 console errors), single-line `Start Lab` buttons with slug ellipsis, compact 390px mobile header, dimmed disabled `Start Lab` styling, insufficient-coin warning with disabled Confirm button, `Linux` and `Database` catalog filter pills, and `**bold**` markdown rendering in lab instructions.
- scenarios v0.3.0 (`ghcr.io/hungtran84/kubelab-scenarios@sha256:b2e44c27e7dd6d0d5b982d53af21087f4171fb58a01a42c23d49a11117ff4191`): fresh immutable OCI release for the 17 cost-enabled scenarios (replacing overwritten `v0.2.0` tag).

### Changed

- `charts/kubelab/values-gke-autopilot.yaml` (lab1): enabled credits and user profiles on Cloud SQL (`kubelab-pg` via Workload Identity IAM) with `global.credits.adminEmails: "hungtran177@gmail.com"`, pinned `scenarios-v0.3.0` digest, and rolled out `glab-api v0.7.0` + `glab-web v0.7.0`. Dev login remains disabled.
- Rollback: revert the `0.10.0` commit on `g-lab` `main` (or set `global.database.mode: sqlite` in `values-gke-autopilot.yaml` to disable DB/credits).

## [0.9.0] - 2026-12-31

### Added

- api v0.7.0 (`1ba2a77`, digest `sha256:34acfe8a68f0a6c8e08748b588fba988ef8058733d27a25d073713614ef597b9`): user profiles, append-only coin (credit) ledger, persistent lab run history (`users`, `credit_ledger`, `lab_runs`, plus design-ready `packages`/`orders` tables), idempotent 50-coin signup bonus, atomic lab start deduction with HTTP 402 on insufficient balance, full idempotent refund on creation failure or `Interrupted`/`Failed` sessions, background session reconciler, and new endpoints (`/api/v1/me`, `/api/v1/me/ledger`, `/api/v1/me/labs`, `/api/v1/admin/users/{id}/credits`). Disabled automatically when `DB_DRIVER=none`.
- web v0.6.0 (`d97fc8c`, digest `sha256:a3ad68b5d550eb0b2e129bcdbe7461fdccedd69c4ca3d0a5ff50bbde6b618ac3`): header coin balance badge, scenario cost badges, inline Start Lab confirmation with HTTP 402 handling, and `/profile` page with lab history and coin history.
- scenarios v0.2.0 (`ghcr.io/hungtran84/kubelab-scenarios@sha256:636895be6742a467ead7186096fc88e767499c755664dbc9963b9a8e0395285a`): added `cost` to all 17 scenarios (Linux/Database 5, 1-node K8s 10, 2-node K8s 12, 3-node K8s 15).
- Chart `kubelab` 0.9.0: optional `global.credits.*` values (`signupBonus`, `devSignupBonus`, `defaultLabCost`, `adminEmails`), omitted from rendered env when empty so default chart rendering is unchanged.

## [0.8.0] - 2026-12-31

### Added

- Terraform (`infra/dev/cloudsql.tf`): Cloud SQL for PostgreSQL 17 (`kubelab-pg`, `ENTERPRISE`, `db-f1-micro`, 10 GB SSD, zonal, private IP only, automated backups, deletion protection, `cloudsql.iam_authentication=on`) via official `terraform-google-modules/sql-db/google//modules/postgresql` (v28.4.0), Private Services Access (`10.40.0.0/20`), database `kubelab`, GSA `kubelab-api`, Workload Identity binding for `glab-platform/glab-api`, and IAM DB user `kubelab-api@glab-dev-2712.iam`.
- Chart `kubelab` 0.8.0: optional `global.database.external.cloudsql.*` (default `enabled: false`) and `api.serviceAccount.annotations` (default empty map) for native Cloud SQL Go Connector with Workload Identity IAM auth (no password Secret or sidecar). Updates `kubelab-api-database-egress` NetworkPolicy to allow TCP 3307 and GKE metadata server access only when Cloud SQL is enabled.
- api v0.6.0 (`dffc90e`, digest `sha256:44f8cc4f1632352b77a5dba010616b2f364ffaa9698951642efeea83ecbf49f1`): optional Cloud SQL Go Connector (`CLOUDSQL_INSTANCE`, `CLOUDSQL_IAM_AUTH`, `CLOUDSQL_PRIVATE_IP`, `DB_USER`, `DB_NAME`).
- `docs/database.md`: documented Cloud SQL Go Connector + Workload Identity IAM setup.

### Changed

- `charts/kubelab/values-gke-autopilot.yaml` (lab1): switched `global.database.mode` from `sqlite` to `external` using Cloud SQL Go Connector + Workload Identity IAM on `kubelab-pg` (`10.40.0.3`). Rollback: set `global.database.mode: sqlite`.

## [0.7.0] - 2026-12-31

### Added

- `global.auth.devLogin` (default `false`) in `charts/kubelab/values.yaml`. When `true`, sets `AUTH_DEV_LOGIN=true` on `glab-web`. Default rendering when `false` adds no environment variables.
- web v0.5.0 (`3fc39c3`, digest `sha256:54550d88abd8ae0e7ed05f4dcba706dcc64f3443372eb9598ae045bfad242f40`): opt-in local dev login (Credentials provider `dev`, email + optional name, no password) enabled only when `AUTH_DEV_LOGIN=true` and `AUTH_URL` host is `localhost` or `127.0.0.1`. Logs a warning and stays disabled on non-localhost URLs.

## [0.6.0] - 2026-12-31

### Added

- ComputeClass platform for the platform Pods and ComputeClass lab for lab workloads, both in gitops/bootstrap/dev and managed by Config Sync.
  - platform: n4a (Arm) on-demand, then e2-standard-2 on-demand in zones b and c, then e2-standard-2 on-demand in any zone, then n2d-standard-2 on-demand, then n2d-standard-2 Spot and e2-standard-2 Spot. x86 priorities pin a 40 GiB pd-balanced boot disk. The n4a priority leaves the boot disk unset because GKE rejects hyperdisk-balanced on a custom ComputeClass; Arm nodes use hyperdisk-balanced by default.
  - lab: Spot only, n2d-standard-2, then t2d-standard-2, then e2-standard-2, each with a 40 GiB pd-balanced boot disk, whenUnsatisfiable DoNotScaleUp.
- global.labComputeClass (default empty). On lab1 it is lab. The operator receives it as LAB_COMPUTE_CLASS.
- operator v0.3.0 (080a530, digest sha256:cb4f8a56ea0154516a6b27b00f035add92e3089c6a0ee50902d07530ccccf77d): labels lab namespaces cloud.google.com/default-compute-class=<labComputeClass> and selects that class on Pods it creates. A Ready session whose recorded Pods disappear becomes Interrupted with the message "Your lab environment was interrupted. Please start it again."
- api v0.5.0 (e21e7cc, digest sha256:8639dbd12517c5404745de1d9c8947a1a190d7fce31fd262558b65cdafa99e88): Interrupted sessions do not count toward capacity, and starting a lab deletes the caller's Interrupted sessions.
- web v0.4.0 (b6fdc08, digest sha256:4c5a741aa682b54ea47800ca23e1706ebc88b7f7f0231c5f93f89c78537b4581): shows the Interrupted status and lets the user start the lab again.

### Changed

- lab1 global.platformComputeClass changes from autopilot-arm to platform.
- The cluster default ComputeClass default is unchanged.
- CapacityQuota max-6-nodes still counts every node, including platform and lab.

## [0.4.0] - 2026-12-31

### Added

- api v0.4.0 (`49f6465`, digest `sha256:8bfa48724ad7242c86047156e2228b5ce895d2c27bdbf2f60905a757c887575a`):
  optional database connection selected by `DB_DRIVER=none|sqlite|postgres`
  (default `none`) and `DATABASE_URL`. Postgres uses pgx; `sslmode` in the URL is
  respected, and `DB_SIMPLE_PROTOCOL=true` switches to the simple query protocol
  so the API works through transaction poolers such as PgBouncer and the Neon
  pooled endpoint. Pool limits: 10 open, 2 idle, 30 minute max lifetime,
  5 minute max idle time. SQLite uses the pure-Go `modernc.org/sqlite` driver.
- Migrations run automatically at startup for both drivers, are idempotent and
  recorded in `schema_migrations`. On Postgres they run in one transaction with
  `pg_advisory_xact_lock`. The first migration creates `platform_metadata`.
- `GET /healthz` reports `dbDriver` (`none`, `sqlite` or `postgres`) and `dbStatus`
  (`disabled`, `ok` or `error`), without credentials.
- Chart `global.database.mode`:
  - `sqlite` (default): no database environment variables, same behaviour as before.
  - `external`: `DATABASE_URL` from an existing Secret (`existingSecret.name`,
    `existingSecret.key`), `simpleProtocol`, optional Cloud SQL Auth Proxy native
    sidecar (`cloudsqlProxy.enabled`, `instanceConnectionName`, `privateIP`) with
    Workload Identity annotations on the `glab-api` ServiceAccount. The sidecar is
    non-root.
  - `bundled`: single-replica Postgres StatefulSet, non-root (UID 999), PVC with
    configurable `storageClass` and `size`, password from an existing Secret. With
    `bundled.type: cnpg` the chart renders a CloudNativePG `Cluster` when the
    CloudNativePG CRD is installed.
  - With NetworkPolicy enabled and mode `external`, a policy allows the API Pod
    to reach TCP 5432 (and TCP 3307 when the Cloud SQL proxy is enabled) on
    public addresses, excluding 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 and
    169.254.169.254. `external.extraEgressCIDRs` allows specific private database
    addresses. Lab namespaces are unchanged.
- api Pods get a `checksum/database` annotation so database setting changes roll them.
- New documentation: `docs/database.md`.

### Notes

- glab-api did not use SQLite before this release: lab sessions are stored as
  `LabSession` custom resources. The new database layer is not used by any
  feature yet.
- lab1 keeps `global.database.mode: sqlite`, so its behaviour is unchanged.

### Unchanged

- web v0.3.0, operator v0.2.2 and scenarios v0.2.0.

### Upgrade and rollback

Upgrade with chart 0.4.0. Roll back to chart 0.3.0, or to the pure Kubernetes
baseline with chart 0.1.1 or Argo CD `targetRevision: kubelab-v0.1.0`.

## [0.3.0] - 2026-12-31

### Added

- Cloudflare Turnstile bot protection on lab creation, configurable with
  `global.turnstile` (`enabled`, `siteKey`, `secretRef`, `hostnames`, `action`).
  Disabled by default, so other clusters keep working without it.
- Web v0.3.0 (`51aed0b`, digest `sha256:3f131a5c8103ef15bb016284bcf08dfc293e6c69764ae37c278f742ac204eacd`):
  when enabled, the lab workspace shows a Turnstile widget under the Start Lab
  controls and sends the token as `turnstileToken` with `POST /api/v1/labs`.
  The widget is reset after every attempt because tokens are single-use.
  The site key and the toggle are read at runtime, so one image works with or
  without Turnstile.
- api v0.3.0 (`4d6b08c`, digest `sha256:c94fd449338943a00498dcf47ae12f6b618c9394dd08722dc5148f9dd3a2d8b1`):
  when `TURNSTILE_ENABLED=true`, `POST /api/v1/labs` verifies the token with
  Cloudflare Siteverify before any session is created. It sends the widget
  secret, the token and the visitor IP from `CF-Connecting-IP`, and requires
  `success`, action `start_lab` and a hostname in `TURNSTILE_HOSTNAMES`.
  A missing token, a failed or unreachable Siteverify, or missing configuration
  returns HTTP 403 `turnstile_failed` ("Bot verification failed. Please reload
  the page and try again."). Unauthenticated requests still get 401 first.
  Capacity limits are unchanged.
- lab1 (`values-gke-autopilot.yaml`) enables Turnstile with widget
  `kubelab-lab-create` (managed mode, domains lab1.hungtran.dev, localhost,
  127.0.0.1). The secret is read from Secret `kubelab-turnstile`, created out of
  band and never stored in Git.
- api and web pods get a `checksum/turnstile` annotation so changing the
  Turnstile settings rolls them.

### Unchanged

- operator v0.2.2 and scenarios v0.2.0.

### Upgrade and rollback

Upgrade with chart 0.3.0. To run without bot protection, set
`global.turnstile.enabled: false`. Roll back to chart 0.2.2, or to the pure
Kubernetes baseline with chart 0.1.1 or Argo CD `targetRevision: kubelab-v0.1.0`.
When rolling back, lab creation no longer requires a Turnstile token.

## [0.2.2] - 2026-12-31

### Changed

- Web v0.2.0 (`2f34edc`, digest `sha256:d22daac634af963da6c388ff20d7df13f0f500fe40376c48d2b2572260d440da`): neutral waiting text for every lab type.
  While a lab is being prepared, the terminal and the status line show
  "Preparing your lab environment..." instead of "Provisioning dedicated
  Kubernetes cluster (lab-xxxx)... this takes ~25-45s.", then rotate ten
  light, generic messages every 3.5 seconds until the lab is Ready.
  When the lab is Ready the terminal prints "Lab ready." and
  "Connecting to your lab terminal..." without the session id. The
  connected hint matches the lab type (kubectl for Kubernetes, psql for
  database, ls for Linux). The badge shows "Terminal: waiting" instead of
  "WS: disconnected" while provisioning. The initial terminal line and the
  catalog intro no longer say every lab is a Kubernetes cluster.
- Operator v0.2.2 (`7f133fb`, digest `sha256:cd8eb076ff6d34a44f1e251bdd738ea789c7fa851d9391a1acb31e4c46463567`): the initial
  status message is "Preparing your lab environment" instead of
  "Provisioning lab cluster".
- api v0.2.0 and scenarios v0.2.0 are unchanged.

### Upgrade and rollback

Upgrade with chart 0.2.2. Roll back to 0.2.1 (chart 0.2.1) or to the
pure Kubernetes baseline with chart 0.1.1 or Argo CD
`targetRevision: kubelab-v0.1.0`.

## [0.2.1] - 2026-12-31

### Fixed

- Operator: environment objects that already exist are no longer created
  again. Concurrent reconciles could otherwise fail a new linux-container or
  database lab with a quota error ("exceeded quota: lab-quota") even though
  the pod was running. Operator image `sha-15d690f`,
  digest `sha256:f17a6078a21451754385ad44f8b604d629e5852dc958a76df13ce11ed82f6af0`.
  api, web and scenarios are unchanged from 0.2.0.

### Upgrade and rollback

Upgrade from 0.1.x or 0.2.0 with chart 0.2.1. Roll back with chart 0.1.1 or
Argo CD `targetRevision: kubelab-v0.1.0`.

## [0.2.0] - 2026-12-31

### Added

- Multi-environment labs. A scenario can declare `environments` with a type
  and optional name and image. A scenario without `environments` is one
  kubernetes environment, so all 14 existing labs work unchanged.
- `LabSession.spec.environments[]` can override the scenario environments.
  `status.environments[]` reports each environment, its pod, container and
  terminal command.
- Operator `Provisioner` interface (Provision, Ready, terminal target).
  Teardown stays the per-session namespace deletion, shared by all types.
- Environment types:
  - `kubernetes`: the existing lab cluster (unchanged path).
  - `linux-container`: Ubuntu 24.04 pod with bash, procps, editors and
    common tools, image `ghcr.io/hungtran84/kubelab-linux:v0.2.0`. Runs as
    UID 1000 by default; runs as root only when
    `environments.linuxContainer.runtimeClassName` names a sandbox runtime.
    Optional `setup.sh` runs once at start.
  - `database`: PostgreSQL 16 pod, non-root UID 999, emptyDir storage,
    `seed.sql` from the scenario, terminal opens `psql`.
  - `linux-vm`: KubeVirt stub. Sessions fail with
    "environment type linux-vm is not enabled".
- Generic checks: for non-kubernetes scenarios the api runs each check
  script (`verify.sh` or the scripts listed under `checks`) inside the
  target environment through exec.
- The terminal attaches to the first environment, or to the environment
  named by the `env` query parameter.
- Chart values `global.environments` enable or disable linux-container,
  database and linux-vm, and set their images and runtime class.
- Sample labs: `linux-file-permissions`, `linux-cpu-hog`,
  `postgres-role-grant`.
- Per-environment lab namespaces keep the same quota, NetworkPolicy
  isolation, TTL and idle timeout.

### Changed

- Chart, operator and api are 0.2.0. Web stays at v0.1.0.
- The LabSession CRD adds optional `spec.environments` and
  `status.environments`.

### Breaking changes

None. Existing scenarios and LabSession objects keep working.

### Upgrade from 0.1.x

```bash
helm upgrade kubelab oci://ghcr.io/hungtran84/charts/kubelab \
  --version 0.2.0 -n glab-platform -f values-gke-autopilot.yaml
kubectl apply -f charts/kubelab/crds/labsessions.lab.glab.io.yaml
```

With Argo CD, lab1 follows `main`; no Application change is needed.

### Rollback to 0.1.x

```bash
helm upgrade kubelab oci://ghcr.io/hungtran84/charts/kubelab \
  --version 0.1.1 -n glab-platform -f <values of 0.1.1>
# Argo CD:
kubectl -n argocd patch application kubelab --type=merge \
  -p '{"spec":{"source":{"targetRevision":"kubelab-v0.1.0"}}}'
```

Delete running linux or database labs before rolling back; 0.1.x treats
every session as a kubernetes lab.

### Components

| Component | Version | Digest |
|---|---|---|
| glab-operator | v0.2.0 (54db427) | `sha256:6294c53b3b61ceec7c1e772f64e4928874b0c7190c9dae5019c9523355101657` |
| glab-api | v0.2.0 (96ab3a0) | `sha256:e5515fefb90bb8b4af6f22fe13d5a5801d6837f625172b3cf7647c0f35b9acbd` |
| glab-web | v0.1.0 (cf73095) | `sha256:e085de1bde19e45adbfa0b53e3ecd055877fc23b24e3a380cf5a9dcffad5c4a2` |
| scenarios | v0.2.0 | `sha256:957fdf670bb865a7a1b47f86b31c02ea1505efebf5ff69df1e866d7bbc49ed91` |
| kubelab-linux | v0.2.0 | `sha256:ca00e7d0a3c9a5796c68b216e832ca046766ffbef56696cb4ce372722ec4b60e` |

### Known limitations

- A kubernetes environment cannot yet be combined with other environment
  types in one session.
- `linux-vm` is a stub; KubeVirt is not installed.
- linux-container runs without gVisor on lab1: GKE Sandbox needs dedicated
  sandbox nodes, so the pod runs as non-root instead.
- The web UI has no environment switcher; the terminal opens the first
  environment unless the `env` query parameter is used.
- Helm does not upgrade CRDs from `crds/`; apply the CRD manually when
  upgrading with Helm. Argo CD applies it.
- The limitations of 0.1.0 still apply.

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
