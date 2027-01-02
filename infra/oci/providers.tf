provider "oci" {
  # Uses the OCI CLI config (~/.oci/config) by default; override with oci_config_profile.
  config_file_profile = var.oci_config_profile
  region              = var.region
}

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 7.0"
    }
  }
}
