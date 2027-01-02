variable "tenancy_ocid" {
  description = "OCID of the tenancy. Supplied via TF_VAR_tenancy_ocid or terraform.tfvars, never committed."
  type        = string
}

variable "oci_config_profile" {
  description = "Profile in the OCI CLI config file used for authentication."
  type        = string
  default     = "DEFAULT"
}

variable "region" {
  description = "OCI region. Always Free resources can only be created in the tenancy home region."
  type        = string
  default     = "ap-sydney-1"
}

variable "compartment_name" {
  description = "Name of the compartment that owns the lab resources."
  type        = string
  default     = "sandbox"
}

variable "name_prefix" {
  description = "Prefix for resource names and the instance hostnames."
  type        = string
  default     = "oci-k3s"
}

variable "vcn_cidr" {
  description = "CIDR of the lab VCN."
  type        = string
  default     = "10.20.0.0/16"
}

variable "subnet_cidr" {
  description = "CIDR of the public subnet that holds the k3s nodes."
  type        = string
  default     = "10.20.1.0/24"
}

variable "ssh_allowed_cidrs" {
  description = "CIDRs allowed to reach SSH (port 22). Authentication is key-only."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "web_allowed_cidrs" {
  description = "CIDRs allowed to reach HTTP/HTTPS (ports 80 and 443), for a future ingress controller."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "web_ports" {
  description = "TCP ports opened to web_allowed_cidrs."
  type        = list(number)
  default     = [80, 443]
}

variable "instance_count" {
  description = "Number of k3s node VMs."
  type        = number
  default     = 2
}

variable "instance_shape" {
  description = "Compute shape. VM.Standard.A1.Flex is the Always Free Ampere shape."
  type        = string
  default     = "VM.Standard.A1.Flex"
}

variable "ocpus_per_instance" {
  description = "OCPUs per VM. Always Free allows 2 A1 OCPUs in total."
  type        = number
  default     = 1
}

variable "memory_gb_per_instance" {
  description = "Memory in GB per VM. Always Free allows 12 GB of A1 memory in total."
  type        = number
  default     = 6
}

variable "boot_volume_size_gb" {
  description = "Boot volume size in GB (minimum 47). 2 x 50 GB leaves 100 GB of the 200 GB free block storage for data volumes."
  type        = number
  default     = 50
}

variable "image_operating_system" {
  description = "Operating system of the platform image."
  type        = string
  default     = "Canonical Ubuntu"
}

variable "image_version" {
  description = "Operating system version of the platform image. OCI labels Minimal images as 24.04 Minimal aarch64."
  type        = string
  default     = "24.04 Minimal aarch64"
}

variable "image_name_regex" {
  description = "Regex the image display name must match. Minimal images are preferred because they ship fewer packages."
  type        = string
  default     = "^Canonical-Ubuntu-24\\.04-Minimal-aarch64-"
}

variable "ssh_public_key" {
  description = "SSH public key installed for the default user. Supplied via TF_VAR_ssh_public_key (CI secret) or terraform.tfvars, so plans do not depend on a file on one machine."
  type        = string

  validation {
    condition     = can(regex("^(ssh-|ecdsa-)", trimspace(var.ssh_public_key)))
    error_message = "ssh_public_key must be an OpenSSH public key."
  }
}

variable "extra_ssh_public_keys" {
  description = "Additional SSH public keys to install for the default user."
  type        = list(string)
  default     = []
}

variable "freeform_tags" {
  description = "Free-form tags applied to every resource."
  type        = map(string)
  default = {
    project = "oci-lab"
    managed = "terraform"
  }
}
