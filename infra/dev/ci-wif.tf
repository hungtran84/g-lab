# Workload Identity Federation and least-privilege Artifact Registry IAM for
# application repositories (glab-web, glab-api, glab-operator) and GKE node image pulls.

resource "google_project_service" "app_ci_apis" {
  for_each = toset([
    "iamcredentials.googleapis.com",
    "sts.googleapis.com",
  ])

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_iam_workload_identity_pool" "github_apps" {
  project                   = var.project_id
  workload_identity_pool_id = "github-apps"
  display_name              = "GitHub Actions (App CI)"
  description               = "OIDC pool for glab-web, glab-api, and glab-operator GitHub Actions workflows"

  depends_on = [google_project_service.app_ci_apis]
}

resource "google_iam_workload_identity_pool_provider" "github_apps" {
  # checkov:skip=CKV_GCP_125:attribute_condition restricts assertion.repository_owner to hungtran84 and assertion.repository to the explicit allowlist (glab-web, glab-api), and SA IAM binds principalSet per repository.
  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github_apps.workload_identity_pool_id
  workload_identity_pool_provider_id = "github"
  display_name                       = "GitHub OIDC"
  description                        = "GitHub Actions OIDC provider scoped to glab application repositories"

  attribute_mapping = {
    "google.subject"             = "assertion.sub"
    "attribute.repository"       = "assertion.repository"
    "attribute.repository_owner" = "assertion.repository_owner"
    "attribute.ref"              = "assertion.ref"
  }

  attribute_condition = "assertion.repository_owner == 'hungtran84' && assertion.repository in ['hungtran84/glab-web', 'hungtran84/glab-api', 'hungtran84/glab-operator']"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account" "app_image_pusher" {
  project      = var.project_id
  account_id   = "app-image-pusher"
  display_name = "App CI Image Pusher"
  description  = "Least-privilege service account used by glab-web, glab-api, and glab-operator CI to push images to Artifact Registry"
}

resource "google_artifact_registry_repository_iam_member" "app_image_pusher_writer" {
  project    = var.project_id
  location   = google_artifact_registry_repository.main.location
  repository = google_artifact_registry_repository.main.name
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${google_service_account.app_image_pusher.email}"
}

resource "google_artifact_registry_repository_iam_member" "gke_nodes_reader" {
  project    = var.project_id
  location   = google_artifact_registry_repository.main.location
  repository = google_artifact_registry_repository.main.name
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${module.gke.service_account}"
}

resource "google_service_account_iam_member" "app_ci_wif_user" {
  for_each = toset(var.app_ci_repositories)

  service_account_id = google_service_account.app_image_pusher.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github_apps.name}/attribute.repository/${each.value}"
}
