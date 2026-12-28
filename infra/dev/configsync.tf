# Stage 3: enable Config Sync on the glab-dev fleet membership.
# Config Sync reads gitops/bootstrap/dev on main and installs the minimal Argo CD
# plus the root-app Application. Argo CD then deploys Jenkins and AWX.

resource "google_project_service" "anthosconfigmanagement" {
  project            = var.project_id
  service            = "anthosconfigmanagement.googleapis.com"
  disable_on_destroy = false
}

resource "google_gke_hub_feature" "configmanagement" {
  name     = "configmanagement"
  location = "global"
  project  = var.project_id

  depends_on = [google_project_service.anthosconfigmanagement]
}

resource "google_gke_hub_feature_membership" "configmanagement" {
  location   = "global"
  project    = var.project_id
  feature    = google_gke_hub_feature.configmanagement.name
  membership = var.cluster_name

  # The cluster registers its fleet membership in the same region as the cluster.
  membership_location = var.region

  configmanagement {
    config_sync {
      enabled       = true
      source_format = "unstructured"
      prevent_drift = true

      git {
        sync_repo   = "https://github.com/hungtran84/g-lab.git"
        sync_branch = "main"
        policy_dir  = "gitops/bootstrap/dev"
        secret_type = "none"
      }
    }
  }

  depends_on = [module.gke]
}
