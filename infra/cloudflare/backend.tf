# Pass the state bucket at init time:
#   terraform init -backend-config="bucket=<TF_STATE_BUCKET>"
terraform {
  backend "gcs" {
    prefix = "cloudflare/hub"
  }
}
