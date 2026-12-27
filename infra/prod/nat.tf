# Private nodes have no external IPs, so Cloud NAT provides egress for image pulls.
module "nat" {
  source  = "terraform-google-modules/cloud-router/google"
  version = "9.1.0"

  name       = "prod-nat-router"
  project_id = var.project_id
  region     = var.region
  network    = module.vpc.network_name

  nats = [
    {
      name                               = "prod-nat"
      nat_ip_allocate_option             = "AUTO_ONLY"
      source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
    }
  ]
}
