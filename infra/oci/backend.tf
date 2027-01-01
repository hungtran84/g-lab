# State lives in OCI Object Storage (native "oci" backend, Terraform >= 1.12).
# The bucket and namespace are intentionally omitted so no account-specific names are stored in Git.
# Pass them at init time:
#   terraform init -backend-config="bucket=<TF_STATE_BUCKET_OCI>" -backend-config="namespace=<OCI_NAMESPACE>"
# Authentication uses the OCI CLI config (~/.oci/config, profile DEFAULT), same as the provider.
terraform {
  backend "oci" {
    key                 = "infra/oci/terraform.tfstate"
    auth                = "APIKey"
    config_file_profile = "DEFAULT"
  }
}
