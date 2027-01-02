resource "oci_core_vcn" "lab" {
  compartment_id = local.compartment_id
  cidr_blocks    = [var.vcn_cidr]
  display_name   = "${var.name_prefix}-vcn"
  dns_label      = "ocik3s"
  freeform_tags  = var.freeform_tags
}

resource "oci_core_internet_gateway" "lab" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.lab.id
  display_name   = "${var.name_prefix}-igw"
  enabled        = true
  freeform_tags  = var.freeform_tags
}

resource "oci_core_route_table" "public" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.lab.id
  display_name   = "${var.name_prefix}-public-rt"
  freeform_tags  = var.freeform_tags

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.lab.id
  }
}

resource "oci_core_security_list" "public" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.lab.id
  display_name   = "${var.name_prefix}-public-sl"
  freeform_tags  = var.freeform_tags

  # SSH, key-only.
  dynamic "ingress_security_rules" {
    for_each = var.ssh_allowed_cidrs
    content {
      protocol    = "6" # TCP
      source      = ingress_security_rules.value
      source_type = "CIDR_BLOCK"
      description = "SSH"
      tcp_options {
        min = 22
        max = 22
      }
    }
  }

  # HTTP/HTTPS for a future ingress controller.
  dynamic "ingress_security_rules" {
    for_each = setproduct(var.web_allowed_cidrs, var.web_ports)
    content {
      protocol    = "6"
      source      = ingress_security_rules.value[0]
      source_type = "CIDR_BLOCK"
      description = "TCP ${ingress_security_rules.value[1]}"
      tcp_options {
        min = ingress_security_rules.value[1]
        max = ingress_security_rules.value[1]
      }
    }
  }

  # All traffic between nodes in the VCN: k3s API 6443, kubelet 10250, flannel VXLAN 8472/udp, etc.
  ingress_security_rules {
    protocol    = "all"
    source      = var.vcn_cidr
    source_type = "CIDR_BLOCK"
    description = "All intra-VCN traffic (k3s)"
  }

  # ICMP echo requests from anywhere (ping / path MTU discovery).
  ingress_security_rules {
    protocol    = "1"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    description = "ICMP echo"
    icmp_options {
      type = 8
    }
  }

  # ICMP fragmentation needed within the VCN (path MTU discovery).
  ingress_security_rules {
    protocol    = "1"
    source      = var.vcn_cidr
    source_type = "CIDR_BLOCK"
    description = "ICMP fragmentation needed (intra-VCN)"
    icmp_options {
      type = 3
      code = 4
    }
  }

  egress_security_rules {
    protocol         = "all"
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    description      = "All egress"
  }
}

resource "oci_core_subnet" "public" {
  compartment_id             = local.compartment_id
  vcn_id                     = oci_core_vcn.lab.id
  cidr_block                 = var.subnet_cidr
  display_name               = "${var.name_prefix}-public-subnet"
  dns_label                  = "public"
  route_table_id             = oci_core_route_table.public.id
  security_list_ids          = [oci_core_security_list.public.id]
  prohibit_public_ip_on_vnic = false
  freeform_tags              = var.freeform_tags
}
