resource "oci_core_instance" "k3s" {
  count = var.instance_count

  compartment_id      = local.compartment_id
  availability_domain = local.ad_name
  display_name        = "${var.name_prefix}-${count.index + 1}"
  shape               = var.instance_shape
  freeform_tags       = var.freeform_tags

  # Encrypt boot volume traffic in transit and disable the legacy metadata (IMDSv1) endpoint.
  launch_options {
    network_type                        = "PARAVIRTUALIZED"
    is_pv_encryption_in_transit_enabled = true
  }

  instance_options {
    are_legacy_imds_endpoints_disabled = true
  }

  shape_config {
    ocpus         = var.ocpus_per_instance
    memory_in_gbs = var.memory_gb_per_instance
  }

  source_details {
    source_type             = "image"
    source_id               = local.image_id
    boot_volume_size_in_gbs = var.boot_volume_size_gb
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.public.id
    assign_public_ip = true
    hostname_label   = "${var.name_prefix}-${count.index + 1}"
    display_name     = "${var.name_prefix}-${count.index + 1}-vnic"
  }

  metadata = {
    ssh_authorized_keys = local.ssh_public_keys
    user_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
      hostname = "${var.name_prefix}-${count.index + 1}"
    }))
  }

  lifecycle {
    # Keep nodes stable when Oracle publishes a newer platform image.
    ignore_changes = [source_details[0].source_id]
  }
}
