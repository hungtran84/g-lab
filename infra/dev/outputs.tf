output "project_id" {
  description = "GCP project that owns this environment."
  value       = var.project_id
}

output "network_name" {
  description = "VPC network name."
  value       = module.vpc.network_name
}

output "subnet_name" {
  description = "GKE subnet name."
  value       = var.subnet_name
}

output "cluster_name" {
  description = "GKE cluster name."
  value       = module.gke.name
}

output "cluster_location" {
  description = "GKE cluster location."
  value       = module.gke.location
}

output "cluster_endpoint" {
  description = "Public control-plane endpoint."
  value       = module.gke.endpoint
  sensitive   = true
}

output "enabled_addons" {
  description = "Platform components Config Sync is asked to install."
  value       = sort(tolist(local.enabled_components))
}

output "get_credentials_command" {
  description = "Command to fetch cluster credentials."
  value       = "gcloud container clusters get-credentials ${module.gke.name} --region ${var.region} --project ${var.project_id}"
}
