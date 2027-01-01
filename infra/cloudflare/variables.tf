variable "cloudflare_account_id" {
  description = "Cloudflare account ID hosting KubeLab hub resources."
  type        = string
}

variable "cloudflare_zone_id" {
  description = "Cloudflare zone ID for hungtran.dev."
  type        = string
}

variable "hub_hostname" {
  description = "Public hostname for the Cloudflare-hosted KubeLab hub."
  type        = string
  default     = "lab2.hungtran.dev"
}

variable "hub_worker_name" {
  description = "Cloudflare Worker script name serving /api/v1/*, /ws/*, /hub/*, /healthz."
  type        = string
  default     = "glab-hub"
}

variable "web_worker_name" {
  description = "Cloudflare Worker script name serving the Next.js frontend."
  type        = string
  default     = "glab-web"
}

variable "enable_worker_routes" {
  description = "Attach Worker routes on hub_hostname after Worker scripts are deployed by CI."
  type        = bool
  default     = false
}
