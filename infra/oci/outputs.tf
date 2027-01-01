output "compartment_id" {
  description = "Compartment that owns the lab resources."
  value       = local.compartment_id
}

output "vcn_id" {
  description = "Lab VCN OCID."
  value       = oci_core_vcn.lab.id
}

output "subnet_id" {
  description = "Public subnet OCID."
  value       = oci_core_subnet.public.id
}

output "image" {
  description = "Platform image used for the nodes."
  value       = data.oci_core_images.node.images[0].display_name
}

output "instances" {
  description = "k3s node VMs with their addresses."
  value = [for i in oci_core_instance.k3s : {
    name       = i.display_name
    public_ip  = i.public_ip
    private_ip = i.private_ip
    shape      = i.shape
    ocpus      = i.shape_config[0].ocpus
    memory_gb  = i.shape_config[0].memory_in_gbs
  }]
}

output "ssh_commands" {
  description = "SSH commands for each node."
  value       = [for i in oci_core_instance.k3s : "ssh -i ~/.ssh/oci-lab ubuntu@${i.public_ip}  # ${i.display_name}"]
}
