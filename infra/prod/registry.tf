# One Docker-format repository stores both OCI container images and OCI Helm charts,
# similar to an Amazon ECR repository.
resource "google_artifact_registry_repository" "main" {
  # checkov:skip=CKV_GCP_84:Google-managed encryption is used. Customer-managed keys need Cloud KMS, which adds cost and key management that this free-trial lab does not need.
  project       = var.project_id
  location      = var.region
  repository_id = var.registry_id
  format        = "DOCKER"
  description   = "OCI Docker images and OCI Helm charts for prod"

  docker_config {
    immutable_tags = var.registry_immutable_tags
  }

  # Keep storage small on the free-trial account: drop untagged images after 7 days,
  # and always keep the 10 most recent versions of each package.
  cleanup_policy_dry_run = false

  cleanup_policies {
    id     = "delete-untagged-after-7-days"
    action = "DELETE"
    condition {
      tag_state  = "UNTAGGED"
      older_than = "604800s"
    }
  }

  cleanup_policies {
    id     = "keep-10-most-recent"
    action = "KEEP"
    most_recent_versions {
      keep_count = 10
    }
  }
}
