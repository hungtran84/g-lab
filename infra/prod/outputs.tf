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
