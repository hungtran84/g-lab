variable "project_id" {
  description = "GCP project ID for this environment. Supplied via TF_VAR_project_id, never committed."
  type        = string
}

variable "region" {
  description = "GCP region for the subnet, Cloud NAT, and Artifact Registry repository."
  type        = string
  default     = "asia-southeast1"
}

variable "network_name" {
  description = "Name of the custom VPC."
  type        = string
}

variable "subnet_name" {
  description = "Name of the subnet reserved for GKE."
  type        = string
}

variable "subnet_cidr" {
  description = "Primary CIDR of the subnet (nodes)."
  type        = string
}

variable "pods_range_name" {
  description = "Name of the secondary range reserved for Pods."
  type        = string
}

variable "pods_cidr" {
  description = "Secondary CIDR reserved for Pods."
  type        = string
}

variable "services_range_name" {
  description = "Name of the secondary range reserved for Services."
  type        = string
}

variable "services_cidr" {
  description = "Secondary CIDR reserved for Services."
  type        = string
}

variable "registry_id" {
  description = "Artifact Registry repository ID for OCI Docker images and Helm charts."
  type        = string
  default     = "glab"
}

variable "registry_immutable_tags" {
  description = "Reject pushes that would overwrite an existing image tag in the registry."
  type        = bool
  default     = false
}

variable "cluster_name" {
  description = "Name of the GKE Autopilot cluster. Also used as the fleet membership ID."
  type        = string
}

variable "master_cidr" {
  description = "Private /28 CIDR for the GKE control plane peering."
  type        = string
}

variable "app_ci_repositories" {
  description = "GitHub repositories (owner/repo) allowed to push container images via Workload Identity Federation."
  type        = list(string)
  default = [
    "hungtran84/glab-web",
    "hungtran84/glab-api",
    "hungtran84/glab-operator",
  ]
}
