output "project_id" {
  description = "GCP project that owns this environment."
  value       = var.project_id
}

output "network_name" {
  description = "VPC network name."
  value       = module.vpc.network_name
}

output "subnet_name" {
  description = "Subnet name reserved for GKE."
  value       = var.subnet_name
}

output "registry_url" {
  description = "Artifact Registry path for OCI Docker images and Helm charts."
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.main.repository_id}"
}

output "cluster_name" {
  description = "GKE Autopilot cluster name."
  value       = module.gke.name
}

output "cluster_location" {
  description = "GKE Autopilot cluster location."
  value       = module.gke.location
}

output "cluster_endpoint" {
  description = "Public control-plane endpoint."
  value       = module.gke.endpoint
  sensitive   = true
}

output "get_credentials_command" {
  description = "Command to fetch cluster credentials."
  value       = "gcloud container clusters get-credentials ${module.gke.name} --region ${var.region} --project ${var.project_id}"
}

output "app_ci_wif_provider" {
  description = "Full Workload Identity Provider resource name for app CI (glab-web, glab-api)."
  value       = google_iam_workload_identity_pool_provider.github_apps.name
}

output "app_ci_service_account" {
  description = "Least-privilege service account email for pushing app images to Artifact Registry."
  value       = google_service_account.app_image_pusher.email
}
