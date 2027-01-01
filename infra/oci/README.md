# infra/oci

Terraform for the Oracle Cloud (Always Free) lab: one VCN with a public subnet and two
Ampere A1 VMs (`oci-k3s-1`, `oci-k3s-2`) prepared for a future k3s cluster. k3s itself is
not installed by this code.

Layout mirrors `infra/dev`: `providers.tf`, `backend.tf`, `variables.tf`,
`network.tf`, `compute.tf`, `outputs.tf`, plus `data.tf` for compartment, AD and image lookups.

## Prerequisites

- Terraform >= 1.12 (native `oci` backend).
- OCI CLI config at `~/.oci/config` (API key auth), used by both the provider and the backend.
- An SSH key pair, for example `ssh-keygen -t ed25519 -f ~/.ssh/oci-lab`.

## Usage

```bash
export TF_VAR_tenancy_ocid=<tenancy OCID>
export TF_VAR_ssh_public_key="$(cat ~/.ssh/oci-lab.pub)"
terraform init -backend-config="bucket=<TF_STATE_BUCKET_OCI>" -backend-config="namespace=<OCI_NAMESPACE>"
terraform plan
terraform apply
terraform output ssh_commands
```

For local runs the same values can go in a git-ignored `terraform.tfvars`
(see `terraform.tfvars.example`).

## CI

`.github/workflows/terraform-oci.yml` plans on pull requests (with a PR comment), applies on
push to `main`, and supports `workflow_dispatch` with plan, apply or destroy.

## Notes

- Always Free limits: 2 A1 OCPU / 12 GB RAM total, 200 GB block storage including boot volumes.
  Defaults use 2 x (1 OCPU, 6 GB) and 2 x 50 GB boot volumes, leaving 100 GB for data volumes.
- Image: latest `Canonical-Ubuntu-24.04-Minimal-aarch64`, looked up by shape.
- cloud-init sets the hostname, installs curl and clears the default iptables REJECT rules
  that OCI Ubuntu images ship, so k3s networking works later.
- A1 capacity errors ("Out of host capacity") are common; re-run `terraform apply` later.
- State is remote in OCI Object Storage and is not stored in Git.
