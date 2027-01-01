resource "cloudflare_d1_database" "hub" {
  account_id            = var.cloudflare_account_id
  name                  = "kubelab-hub"
  primary_location_hint = "apac"
}

# Originless proxied AAAA record so Cloudflare Workers Routes handle traffic for lab2.hungtran.dev.
resource "cloudflare_dns_record" "lab2" {
  zone_id = var.cloudflare_zone_id
  name    = var.hub_hostname
  type    = "AAAA"
  content = "100::"
  proxied = true
  ttl     = 1
  comment = "KubeLab hub prototype on Cloudflare Workers (managed by Terraform)"
}

resource "cloudflare_turnstile_widget" "lab2" {
  account_id = var.cloudflare_account_id
  name       = "kubelab-lab2-create"
  domains    = [var.hub_hostname, "localhost", "127.0.0.1"]
  mode       = "managed"
  region     = "world"
}

locals {
  worker_routes = var.enable_worker_routes ? {
    web         = { pattern = "${var.hub_hostname}/*", script = var.web_worker_name }
    hub_api     = { pattern = "${var.hub_hostname}/api/v1/*", script = var.hub_worker_name }
    hub_ws      = { pattern = "${var.hub_hostname}/ws/*", script = var.hub_worker_name }
    hub_agent   = { pattern = "${var.hub_hostname}/hub/*", script = var.hub_worker_name }
    hub_healthz = { pattern = "${var.hub_hostname}/healthz", script = var.hub_worker_name }
  } : {}
}

resource "cloudflare_workers_route" "routes" {
  for_each = local.worker_routes

  zone_id = var.cloudflare_zone_id
  pattern = each.value.pattern
  script  = each.value.script
}
