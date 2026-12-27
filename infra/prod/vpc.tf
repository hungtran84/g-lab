module "vpc" {
  source  = "terraform-google-modules/network/google"
  version = "18.4.0"
  # checkov:skip=CKV_TF_1:Official Google modules are pinned by registry version, which is the supported release mechanism for the Terraform Registry.
  # checkov:skip=CKV2_GCP_18:The firewall rules for this VPC are declared in firewall.tf; Checkov does not link root-level firewall rules to a network created inside a module.
  # checkov:skip=CKV_GCP_26:VPC Flow Logs are intentionally disabled in this free-trial lab to avoid Vended Network Logs charges of $0.25/GiB.

  project_id   = var.project_id
  network_name = var.network_name
  routing_mode = "REGIONAL"

  subnets = [
    {
      subnet_name           = var.subnet_name
      subnet_ip             = var.subnet_cidr
      subnet_region         = var.region
      subnet_private_access = "true"
      description           = "GKE Autopilot subnet for prod"
    }
  ]

  # Secondary ranges are reserved now so the GKE cluster added later can use them.
  secondary_ranges = {
    (var.subnet_name) = [
      {
        range_name    = var.pods_range_name
        ip_cidr_range = var.pods_cidr
      },
      {
        range_name    = var.services_range_name
        ip_cidr_range = var.services_cidr
      }
    ]
  }
}
