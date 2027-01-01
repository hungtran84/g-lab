output "d1_database_id" {
  description = "D1 database UUID for kubelab-hub."
  value       = cloudflare_d1_database.hub.id
}

output "d1_database_name" {
  description = "D1 database name."
  value       = cloudflare_d1_database.hub.name
}

output "hub_hostname" {
  description = "Public hostname for KubeLab hub."
  value       = var.hub_hostname
}

output "turnstile_sitekey" {
  description = "Turnstile sitekey for lab2."
  value       = cloudflare_turnstile_widget.lab2.sitekey
}
