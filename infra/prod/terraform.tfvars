region       = "asia-southeast1"
cluster_name = "glab-prod"
network_name = "glab-prod-vpc"
subnet_name  = "glab-prod-subnet"

subnet_cidr         = "10.40.0.0/20"
pods_range_name     = "glab-prod-pods"
pods_cidr           = "10.50.0.0/16"
services_range_name = "glab-prod-services"
services_cidr       = "10.60.0.0/20"
master_cidr         = "172.16.0.16/28"

registry_id             = "glab"
registry_immutable_tags = true
