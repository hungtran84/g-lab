# Database for glab-api

## What glab-api stores today

glab-api does not use SQLite or any SQL database. Lab sessions are stored as
`LabSession` custom resources (`labsessions.lab.glab.io`) in the platform
namespace, and the operator reconciles them. There is no database file, PVC or
database Pod. Sign-in uses signed cookies, so there is no user table either.

glab-api v0.4.0 adds an optional database connection layer so a SQL database can
be used later (for example users, progress or audit history) without changing
how it is deployed. Until application features use it, enabling a database only
opens the connection, runs migrations and reports the result in `/healthz`.

## API configuration

| Variable | Default | Meaning |
|---|---|---|
| `DB_DRIVER` | `none` | `none`, `sqlite` or `postgres` |
| `DATABASE_URL` | empty | sqlite: file path (default `/tmp/kubelab.db`). postgres: URL such as `postgres://user:pass@host:5432/db?sslmode=require` |
| `DB_SIMPLE_PROTOCOL` | `false` | postgres: use the simple query protocol, which avoids prepared statements. Enable it for transaction poolers such as PgBouncer or the Neon pooled endpoint |
| `DB_MAX_OPEN_CONNS` | `10` | postgres pool size |
| `DB_MAX_IDLE_CONNS` | `2` | postgres idle connections |

- `sslmode` in `DATABASE_URL` is passed to pgx unchanged (`require`, `verify-full`, ...).
- At startup the API connects, then applies migrations. Migrations are recorded
  in `schema_migrations`, are idempotent, and on Postgres run in one transaction
  guarded by `pg_advisory_xact_lock`, which is safe with transaction poolers and
  several replicas. The first migration creates `platform_metadata`.
- If the database is configured but unreachable, the API exits at startup.
- `GET /healthz` returns `dbDriver` (`none`, `sqlite` or `postgres`) and
  `dbStatus` (`disabled`, `ok` or `error`). It never returns credentials, and
  stays HTTP 200 when the database is down so the Pod is not restarted.

## Chart configuration

`global.database.mode`:

| Mode | Result |
|---|---|
| `sqlite` (default) | No database environment variables. Same behaviour as before. lab1 uses this mode. |
| `external` | `DB_DRIVER=postgres`, `DATABASE_URL` from an existing Secret |
| `bundled` | Postgres inside the platform namespace |

### External: Neon

1. In the Neon console create a project and copy the connection string. Use the
   pooled endpoint (host contains `-pooler`) for the API.
2. Create the Secret without putting the URL in Git or shell history:

   ```bash
   kubectl -n glab-platform create secret generic kubelab-database \
     --from-file=DATABASE_URL=/path/to/neon-url.txt
   ```

   The URL must include `sslmode=require`.
3. Set in the values file used by the cluster:

   ```yaml
   global:
     database:
       mode: external
       external:
         existingSecret:
           name: kubelab-database
           key: DATABASE_URL
         simpleProtocol: true   # pooled endpoint
   ```

4. Sync, then check the API log for `database ready`, or port-forward the API
   and read `/healthz`:

   ```bash
   kubectl -n glab-platform logs deploy/glab-api | grep database
   kubectl -n glab-platform port-forward svc/glab-api 18080:8080
   curl -s localhost:18080/healthz
   ```

Neon Free is enough for this use. NetworkPolicy: in external mode the chart
allows the API to reach TCP 5432 on public addresses, excluding private ranges
and 169.254.169.254.

### External: Supabase

Use the connection string from Project Settings, Database. The direct host is
IPv6-only on the free plan; the Supavisor pooler endpoint is IPv4. For the
transaction pooler (port 6543) set `simpleProtocol: true`. Keep
`sslmode=require`. Store it in the same Secret as for Neon.

### External: Cloud SQL for PostgreSQL

Cloud SQL has no always-free tier. The smallest instance is billed per hour
plus storage, so it costs money even when idle.

Two options:

- Private IP: put the private IP URL in the Secret and add the instance CIDR to
  `global.database.external.extraEgressCIDRs`, because private ranges are
  excluded from the default 5432 rule.
- Cloud SQL Auth Proxy sidecar with Workload Identity:

  ```yaml
  global:
    database:
      mode: external
      external:
        existingSecret:
          name: kubelab-database
          key: DATABASE_URL   # postgres://user:pass@127.0.0.1:5432/db?sslmode=disable
        cloudsqlProxy:
          enabled: true
          instanceConnectionName: PROJECT:REGION:INSTANCE
          serviceAccountAnnotations:
            iam.gke.io/gcp-service-account: kubelab-sql@PROJECT.iam.gserviceaccount.com
  ```

  The Google service account needs `roles/cloudsql.client` and a Workload
  Identity binding to `glab-platform/glab-api`. The proxy runs as a native
  sidecar (init container with `restartPolicy: Always`), non-root.

### Bundled

```yaml
global:
  database:
    mode: bundled
    bundled:
      type: postgres        # or cnpg
      size: 2Gi
      storageClass: ""      # empty = cluster default
```

Before syncing, create the password Secret:

```bash
kubectl -n glab-platform create secret generic kubelab-db --from-literal=password=CHANGE_ME
```

Use a URL-safe password (letters and digits), because it is placed in
`DATABASE_URL`.

- `type: postgres`: one StatefulSet replica, non-root (UID 999), read-only root
  filesystem, PVC with configurable size and storage class. No backups or
  failover.
- `type: cnpg`: renders a CloudNativePG `Cluster` with one instance. The
  CloudNativePG operator must be installed; otherwise the chart fails with a
  clear message. The API reads `DATABASE_URL` from the `uri` key of Secret
  `<name>-app` created by CloudNativePG.

Bundled databases use a PVC, so they need a storage class. They are separate
from lab storage: lab environments still use emptyDir.

### Cloud SQL Go Connector with Workload Identity IAM (recommended on GKE)

No sidecar container and no database password Secret are required. Provision the
Cloud SQL instance, Private Services Access, Google Service Account, and IAM DB
user with Terraform (`infra/dev/cloudsql.tf`), then grant database ownership once
to the IAM user (`ALTER DATABASE kubelab OWNER TO "<gsa-without-.gserviceaccount.com>"`).

```yaml
global:
  database:
    mode: external
    external:
      extraEgressCIDRs:
        - 10.40.0.3/32
      cloudsql:
        enabled: true
        instance: "PROJECT:REGION:INSTANCE"
        iamAuth: true
        privateIP: true
        user: "kubelab-api@PROJECT.iam"
        name: "kubelab"
api:
  serviceAccount:
    annotations:
      iam.gke.io/gcp-service-account: kubelab-api@PROJECT.iam.gserviceaccount.com
```

When `global.networkPolicy.enabled=true`, the chart allows `glab-api` egress to
the configured `extraEgressCIDRs` on TCP 3307 (Cloud SQL mTLS) and to the GKE
Workload Identity metadata server (`169.254.169.254:80` / TCP `988`).
