# Custom VPC networks have no firewall rules by default, so define them explicitly.
# Only internal traffic and Google Cloud health checks are allowed in. Everything
# else is dropped by the implied deny-all ingress rule.
resource "google_compute_firewall" "allow_internal" {
  project     = var.project_id
  name        = "glab-prod-allow-internal"
  network     = module.vpc.network_self_link
  description = "Allow traffic between nodes, Pods, and Services inside the VPC."
  direction   = "INGRESS"

  source_ranges = [var.subnet_cidr, var.pods_cidr, var.services_cidr]

  allow {
    protocol = "tcp"
  }
  allow {
    protocol = "udp"
  }
  allow {
    protocol = "icmp"
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_firewall" "allow_health_checks" {
  project     = var.project_id
  name        = "glab-prod-allow-health-checks"
  network     = module.vpc.network_self_link
  description = "Allow Google Cloud load balancer and health check probes."
  direction   = "INGRESS"

  source_ranges = ["35.191.0.0/16", "130.211.0.0/22"]

  allow {
    protocol = "tcp"
  }
}
