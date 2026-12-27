module "gke" {
  source  = "terraform-google-modules/kubernetes-engine/google//modules/beta-autopilot-private-cluster"
  version = "47.2.0"

  project_id = var.project_id
  name       = var.cluster_name
  regional   = true
  region     = var.region

  network           = module.vpc.network_name
  subnetwork        = var.subnet_name
  ip_range_pods     = var.pods_range_name
  ip_range_services = var.services_range_name

  # Private nodes, public control-plane endpoint so GitHub-hosted runners can manage RootSync objects.
  enable_private_nodes    = true
  enable_private_endpoint = false
  master_ipv4_cidr_block  = var.master_cidr

  release_channel = "REGULAR"

  # Register the cluster with this project's fleet so Config Sync can be enabled.
  fleet_project = var.project_id

  # Lab clusters are disposable, including when the free-trial account is rotated.
  deletion_protection = false

  depends_on = [module.nat]
}
