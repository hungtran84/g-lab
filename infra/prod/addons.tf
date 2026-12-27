locals {
  enabled_components = toset([
    for name, enabled in var.addons : name if enabled
  ])

  # module.gke.fleet_membership looks like:
  # //gkehub.googleapis.com/projects/PROJECT/locations/LOCATION/memberships/NAME
  fleet_membership_parts    = split("/", module.gke.fleet_membership)
  fleet_membership_id       = element(local.fleet_membership_parts, length(local.fleet_membership_parts) - 1)
  fleet_membership_location = element(local.fleet_membership_parts, index(local.fleet_membership_parts, "locations") + 1)

  # The Argo CD app-of-apps root is synced only when Argo CD itself is enabled.
  bootstrap_roots = lookup(var.addons, "argocd", false) ? toset(["prod"]) : toset([])
}

# The acm submodule was removed from terraform-google-kubernetes-engine in v36.
# Config Sync is enabled with the current Fleet resources instead.
resource "google_gke_hub_feature" "configmanagement" {
  name     = "configmanagement"
  location = "global"
  project  = var.project_id
}

resource "google_gke_hub_feature_membership" "config_sync" {
  project             = var.project_id
  location            = "global"
  feature             = google_gke_hub_feature.configmanagement.name
  membership          = local.fleet_membership_id
  membership_location = local.fleet_membership_location

  configmanagement {
    config_sync {
      enabled       = true
      source_format = "unstructured"
    }
  }

  depends_on = [module.gke]
}

# Config Sync installs its CRDs asynchronously after the feature membership is created.
resource "time_sleep" "wait_for_config_sync" {
  depends_on      = [google_gke_hub_feature_membership.config_sync]
  create_duration = "180s"
}

resource "kubectl_manifest" "component" {
  for_each = local.enabled_components

  yaml_body = yamlencode({
    apiVersion = "configsync.gke.io/v1beta1"
    kind       = "RootSync"
    metadata = {
      name      = each.key
      namespace = "config-management-system"
      annotations = {
        "configsync.gke.io/deletion-propagation-policy" = "Foreground"
      }
    }
    spec = {
      sourceFormat = "unstructured"
      git = {
        repo   = var.gitops_repo_url
        branch = var.gitops_revision
        dir    = "gitops/components/${each.key}"
        auth   = "none"
      }
    }
  })

  depends_on = [time_sleep.wait_for_config_sync]
}

resource "kubectl_manifest" "argocd_bootstrap" {
  for_each = local.bootstrap_roots

  yaml_body = yamlencode({
    apiVersion = "configsync.gke.io/v1beta1"
    kind       = "RootSync"
    metadata = {
      name      = "argocd-bootstrap"
      namespace = "config-management-system"
      annotations = {
        "configsync.gke.io/deletion-propagation-policy" = "Foreground"
      }
    }
    spec = {
      sourceFormat = "unstructured"
      git = {
        repo   = var.gitops_repo_url
        branch = var.gitops_revision
        dir    = "gitops/bootstrap/${each.key}"
        auth   = "none"
      }
    }
  })

  depends_on = [kubectl_manifest.component]
}
