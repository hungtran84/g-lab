variable "project_id" {
  description = "GCP project ID for this environment. Supplied via TF_VAR_project_id, never committed."
  type        = string
}

variable "region" {
  description = "GCP region for the subnet, Cloud NAT, and regional GKE Autopilot cluster."
  type        = string
  default     = "asia-southeast1"
}

variable "cluster_name" {
  description = "Name of the GKE Autopilot cluster. Also used as the fleet membership ID."
  type        = string
}

variable "network_name" {
  description = "Name of the custom VPC."
  type        = string
}

variable "subnet_name" {
  description = "Name of the GKE subnet."
  type        = string
}

variable "subnet_cidr" {
  description = "Primary CIDR of the GKE subnet (nodes)."
  type        = string
}

variable "pods_range_name" {
  description = "Name of the secondary range used by Pods."
  type        = string
}

variable "pods_cidr" {
  description = "Secondary CIDR used by Pods."
  type        = string
}

variable "services_range_name" {
  description = "Name of the secondary range used by Services."
  type        = string
}

variable "services_cidr" {
  description = "Secondary CIDR used by Services."
  type        = string
}

variable "master_cidr" {
  description = "Private /28 CIDR for the GKE control plane peering."
  type        = string
}

variable "gitops_repo_url" {
  description = "Public Git repository that Config Sync reads."
  type        = string
  default     = "https://github.com/hungtran84/g-lab.git"
}

variable "gitops_revision" {
  description = "Git branch that Config Sync tracks."
  type        = string
  default     = "main"
}

variable "addons" {
  description = "Toggle map for platform components installed by Config Sync. Supported keys: argocd, awx, jenkins."
  type        = map(bool)
  default = {
    argocd  = true
    awx     = false
    jenkins = false
  }

  validation {
    condition     = alltrue([for name in keys(var.addons) : contains(["argocd", "awx", "jenkins"], name)])
    error_message = "addons keys must be one of: argocd, awx, jenkins."
  }
}
