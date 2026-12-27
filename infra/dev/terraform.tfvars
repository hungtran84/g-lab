region       = "asia-southeast1"
cluster_name = "glab-dev"
network_name = "glab-dev-vpc"
subnet_name  = "glab-dev-subnet"

subnet_cidr         = "10.10.0.0/20"
pods_range_name     = "glab-dev-pods"
pods_cidr           = "10.20.0.0/16"
services_range_name = "glab-dev-services"
services_cidr       = "10.30.0.0/20"
master_cidr         = "172.16.0.0/28"

gitops_repo_url = "https://github.com/hungtran84/g-lab.git"
gitops_revision = "main"

addons = {
  argocd  = true
  awx     = true
  jenkins = false
}
