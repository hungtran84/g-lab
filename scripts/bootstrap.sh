#!/usr/bin/env bash
# Idempotent bootstrap for a fresh GCP free-trial account.
# Creates the ops/dev/prod projects, the Terraform state bucket, and GitHub OIDC,
# then stores the account-specific values on GitHub: project IDs and the state
# bucket as repository variables, and the OIDC provider and service account as
# Actions secrets.
#
# Set SKIP_GH=1 to skip the gh commands and write the five values to
# ${OUTPUT_ENV_FILE:-/tmp/glab-bootstrap.env} (mode 600) instead, so a machine
# with gh authenticated can sync them later.
set -euo pipefail

GEN="${GEN:-}"
BILLING_ID="${BILLING_ID:-}"
REPO="${REPO:-hungtran84/g-lab}"
REGION="${REGION:-asia-southeast1}"

if [[ -z "${GEN}" || -z "${BILLING_ID}" ]]; then
  echo "Usage: GEN=<suffix> BILLING_ID=<billing-account-id> [REPO=owner/repo] [REGION=asia-southeast1] $0" >&2
  exit 1
fi

if [[ ! "${GEN}" =~ ^[a-z0-9]([a-z0-9-]{0,16}[a-z0-9])?$ ]]; then
  echo "GEN must be 1-18 characters of lowercase letters, digits, or hyphens, and must start and end with a letter or digit." >&2
  exit 1
fi

SKIP_GH="${SKIP_GH:-0}"
OUTPUT_ENV_FILE="${OUTPUT_ENV_FILE:-/tmp/glab-bootstrap.env}"

required_cmds=(gcloud)
if [[ "${SKIP_GH}" != "1" ]]; then
  required_cmds+=(gh)
fi

for cmd in "${required_cmds[@]}"; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "Required command not found: ${cmd}" >&2
    exit 1
  fi
done

OPS_PROJECT="glab-ops-${GEN}"
DEV_PROJECT="glab-dev-${GEN}"
PROD_PROJECT="glab-prod-${GEN}"
STATE_BUCKET="glab-tfstate-${GEN}"
POOL_ID="github"
PROVIDER_ID="github"
SA_ID="terraform-ci"
SA_EMAIL="${SA_ID}@${OPS_PROJECT}.iam.gserviceaccount.com"

# Newly created projects and service accounts can briefly return PERMISSION_DENIED
# while IAM propagates, so retry a command a few times before giving up.
retry() {
  local attempt
  for attempt in 1 2 3 4 5 6; do
    if "$@"; then
      return 0
    fi
    echo "Command failed (attempt ${attempt}/6), retrying in 10s: $*" >&2
    sleep 10
  done
  echo "Command still failing after 6 attempts: $*" >&2
  return 1
}

ensure_project() {
  local project_id="$1"
  if gcloud projects describe "${project_id}" >/dev/null 2>&1; then
    echo "Project ${project_id} already exists."
  else
    echo "Creating project ${project_id}."
    gcloud projects create "${project_id}" --name="${project_id}"
  fi

  # Free-trial billing accounts reject even a no-op re-link once the linked-project
  # quota is reached, so only link when the project is not already linked.
  local linked
  linked="$(gcloud billing projects describe "${project_id}" --format="value(billingAccountName)")"
  if [[ "${linked}" == "billingAccounts/${BILLING_ID}" ]]; then
    echo "Billing account already linked to ${project_id}."
  else
    echo "Linking billing account to ${project_id}."
    if ! gcloud billing projects link "${project_id}" --billing-account="${BILLING_ID}" >/dev/null; then
      echo "Could not link billing to ${project_id}. If this is a free-trial billing quota error, unlink billing from an unused project (for example the default 'My First Project') and re-run." >&2
      exit 1
    fi
  fi
}

echo "==> Projects"
ensure_project "${OPS_PROJECT}"
ensure_project "${DEV_PROJECT}"
ensure_project "${PROD_PROJECT}"

echo "==> APIs"
gcloud services enable \
  storage.googleapis.com \
  iam.googleapis.com \
  iamcredentials.googleapis.com \
  cloudresourcemanager.googleapis.com \
  serviceusage.googleapis.com \
  sts.googleapis.com \
  --project="${OPS_PROJECT}"

for project_id in "${DEV_PROJECT}" "${PROD_PROJECT}"; do
  gcloud services enable \
    compute.googleapis.com \
    artifactregistry.googleapis.com \
    container.googleapis.com \
    gkehub.googleapis.com \
    anthosconfigmanagement.googleapis.com \
    iam.googleapis.com \
    cloudresourcemanager.googleapis.com \
    serviceusage.googleapis.com \
    --project="${project_id}"
done

echo "==> Terraform state bucket"
if gcloud storage buckets describe "gs://${STATE_BUCKET}" >/dev/null 2>&1; then
  echo "Bucket gs://${STATE_BUCKET} already exists."
else
  gcloud storage buckets create "gs://${STATE_BUCKET}" \
    --project="${OPS_PROJECT}" \
    --location="${REGION}" \
    --uniform-bucket-level-access \
    --public-access-prevention
fi
gcloud storage buckets update "gs://${STATE_BUCKET}" --versioning >/dev/null

echo "==> Workload Identity Federation"
if gcloud iam workload-identity-pools describe "${POOL_ID}" \
  --project="${OPS_PROJECT}" --location="global" >/dev/null 2>&1; then
  echo "Workload identity pool ${POOL_ID} already exists."
else
  gcloud iam workload-identity-pools create "${POOL_ID}" \
    --project="${OPS_PROJECT}" \
    --location="global" \
    --display-name="GitHub Actions"
fi

ATTRIBUTE_CONDITION="assertion.repository == '${REPO}'"
if gcloud iam workload-identity-pools providers describe "${PROVIDER_ID}" \
  --project="${OPS_PROJECT}" --location="global" \
  --workload-identity-pool="${POOL_ID}" >/dev/null 2>&1; then
  echo "OIDC provider ${PROVIDER_ID} already exists. Updating the repository restriction."
  gcloud iam workload-identity-pools providers update-oidc "${PROVIDER_ID}" \
    --project="${OPS_PROJECT}" \
    --location="global" \
    --workload-identity-pool="${POOL_ID}" \
    --attribute-condition="${ATTRIBUTE_CONDITION}"
else
  gcloud iam workload-identity-pools providers create-oidc "${PROVIDER_ID}" \
    --project="${OPS_PROJECT}" \
    --location="global" \
    --workload-identity-pool="${POOL_ID}" \
    --display-name="GitHub" \
    --issuer-uri="https://token.actions.githubusercontent.com" \
    --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.ref=assertion.ref" \
    --attribute-condition="${ATTRIBUTE_CONDITION}"
fi

echo "==> Deploy service account"
if gcloud iam service-accounts describe "${SA_EMAIL}" --project="${OPS_PROJECT}" >/dev/null 2>&1; then
  echo "Service account ${SA_EMAIL} already exists."
else
  gcloud iam service-accounts create "${SA_ID}" \
    --project="${OPS_PROJECT}" \
    --display-name="Terraform CI"
fi

OPS_PROJECT_NUMBER="$(gcloud projects describe "${OPS_PROJECT}" --format="value(projectNumber)")"
WIF_MEMBER="principalSet://iam.googleapis.com/projects/${OPS_PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL_ID}/attribute.repository/${REPO}"

retry gcloud iam service-accounts add-iam-policy-binding "${SA_EMAIL}" \
  --project="${OPS_PROJECT}" \
  --role="roles/iam.workloadIdentityUser" \
  --member="${WIF_MEMBER}" \
  --condition=None >/dev/null

retry gcloud storage buckets add-iam-policy-binding "gs://${STATE_BUCKET}" \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/storage.objectAdmin" >/dev/null

# The Terraform GCS backend also calls storage.buckets.get, which objectAdmin does not grant.
retry gcloud storage buckets add-iam-policy-binding "gs://${STATE_BUCKET}"   --member="serviceAccount:${SA_EMAIL}"   --role="roles/storage.legacyBucketReader" >/dev/null

for project_id in "${DEV_PROJECT}" "${PROD_PROJECT}"; do
  retry gcloud projects add-iam-policy-binding "${project_id}" \
    --member="serviceAccount:${SA_EMAIL}" \
    --role="roles/owner" \
    --condition=None >/dev/null
done

WIF_PROVIDER="projects/${OPS_PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL_ID}/providers/${PROVIDER_ID}"

if [[ "${SKIP_GH}" == "1" ]]; then
  echo "==> SKIP_GH=1: writing GitHub values to ${OUTPUT_ENV_FILE}"
  umask 077
  mkdir -p "$(dirname "${OUTPUT_ENV_FILE}")"
  cat > "${OUTPUT_ENV_FILE}" <<EOF
TF_STATE_BUCKET=${STATE_BUCKET}
DEV_PROJECT_ID=${DEV_PROJECT}
PROD_PROJECT_ID=${PROD_PROJECT}
GCP_WIF_PROVIDER=${WIF_PROVIDER}
GCP_SA_EMAIL=${SA_EMAIL}
EOF
  chmod 600 "${OUTPUT_ENV_FILE}"
  github_sync="Values written to ${OUTPUT_ENV_FILE}. Sync them from a machine with gh authenticated:
  set -a; . ${OUTPUT_ENV_FILE}; set +a
  gh variable set TF_STATE_BUCKET --repo ${REPO} --body \"\${TF_STATE_BUCKET}\"
  gh variable set DEV_PROJECT_ID  --repo ${REPO} --body \"\${DEV_PROJECT_ID}\"
  gh variable set PROD_PROJECT_ID --repo ${REPO} --body \"\${PROD_PROJECT_ID}\"
  gh secret set GCP_WIF_PROVIDER  --repo ${REPO} --body \"\${GCP_WIF_PROVIDER}\"
  gh secret set GCP_SA_EMAIL      --repo ${REPO} --body \"\${GCP_SA_EMAIL}\""
else
  echo "==> GitHub repository variables and Actions secrets on ${REPO}"
  gh variable set TF_STATE_BUCKET --repo "${REPO}" --body "${STATE_BUCKET}"
  gh variable set DEV_PROJECT_ID --repo "${REPO}" --body "${DEV_PROJECT}"
  gh variable set PROD_PROJECT_ID --repo "${REPO}" --body "${PROD_PROJECT}"
  gh secret set GCP_WIF_PROVIDER --repo "${REPO}" --body "${WIF_PROVIDER}"
  gh secret set GCP_SA_EMAIL --repo "${REPO}" --body "${SA_EMAIL}"
  github_sync="GitHub repository variables and Actions secrets updated on ${REPO}."
fi

cat <<EOF

Bootstrap complete.
  Ops project:     ${OPS_PROJECT}
  Dev project:     ${DEV_PROJECT}
  Prod project:    ${PROD_PROJECT}
  State bucket:    gs://${STATE_BUCKET}
  WIF provider:    ${WIF_PROVIDER}
  Deploy identity: ${SA_EMAIL}

${github_sync}

Next: run the Terraform workflow with workflow_dispatch (env=all, action=apply),
or open a pull request that touches infra/dev or infra/prod.
EOF
