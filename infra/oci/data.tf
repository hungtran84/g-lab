data "oci_identity_compartments" "lab" {
  compartment_id            = var.tenancy_ocid
  name                      = var.compartment_name
  compartment_id_in_subtree = true
  state                     = "ACTIVE"
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = var.tenancy_ocid
}

# Latest platform image for the shape that matches the name regex (newest first).
data "oci_core_images" "node" {
  compartment_id           = local.compartment_id
  shape                    = var.instance_shape
  operating_system         = var.image_operating_system
  operating_system_version = var.image_version
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"

  filter {
    name   = "display_name"
    values = [var.image_name_regex]
    regex  = true
  }
}

locals {
  compartment_id = data.oci_identity_compartments.lab.compartments[0].id
  ad_name        = data.oci_identity_availability_domains.ads.availability_domains[0].name
  image_id       = data.oci_core_images.node.images[0].id

  ssh_public_keys = join("\n", concat(
    [trimspace(var.ssh_public_key)],
    [for k in var.extra_ssh_public_keys : trimspace(k)],
  ))
}
