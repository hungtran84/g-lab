# Regional GKE Autopilot cluster with private nodes. Config Sync and Argo CD are
# added in the next stage.
module "gke" {
  source  = "terraform-google-modules/kubernetes-engine/google//modules/beta-autopilot-private-cluster"
  version = "47.2.0"
  # checkov:skip=CKV_TF_1:Official Google modules are pinned by registry version, which is the supported release mechanism for the Terraform Registry.
  # checkov:skip=CKV_GCP_69:GKE Autopilot always runs the GKE metadata server (Workload Identity) and manages node configuration, so node_config cannot be set.
  # checkov:skip=CKV_GCP_12:GKE Autopilot uses Dataplane V2, which enforces Kubernetes NetworkPolicy, and the legacy network_policy block does not apply to it.
  # checkov:skip=CKV_GCP_61:Intranode visibility and VPC Flow Logs are left off in this free-trial lab to avoid extra network telemetry and Vended Network Logs charges.

  project_id = var.project_id
  name       = var.cluster_name
  regional   = true
  region     = var.region

  network           = module.vpc.network_name
  subnetwork        = var.subnet_name
  ip_range_pods     = var.pods_range_name
  ip_range_services = var.services_range_name

  # Private nodes reach the internet through Cloud NAT. The control-plane endpoint stays
  # public so kubectl and later GitOps tooling can reach it without a bastion.
  enable_private_nodes    = true
  enable_private_endpoint = false
  master_ipv4_cidr_block  = var.master_cidr

  release_channel = "REGULAR"

  # Use the custom ComputeClass named "default" (gitops/bootstrap/dev/computeclass-default.yaml)
  # for every Pod that does not select a ComputeClass: e2-standard-2 nodes with 40 GiB boot disks.
  default_compute_class_enabled = true

  cluster_resource_labels = {
    environment = "dev"
    managed_by  = "terraform"
  }

  # Register the cluster with this project's fleet, which Config Sync needs in the next stage.
  fleet_project = var.project_id

  # Lab clusters are disposable, including when the free-trial account is rotated.
  deletion_protection = false

  depends_on = [module.nat, module.vpc]
}
