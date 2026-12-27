# The bucket is intentionally omitted so no account-specific name is stored in Git.
# Pass it at init time: terraform init -backend-config="bucket=<TF_STATE_BUCKET>"
terraform {
  backend "gcs" {
    prefix = "env/prod"
  }
}
