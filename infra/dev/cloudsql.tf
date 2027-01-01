# Cloud SQL for PostgreSQL (private IP only) and Workload Identity IAM access
# for glab-api.

resource "google_project_service" "cloudsql_apis" {
  for_each = toset([
    "sqladmin.googleapis.com",
    "servicenetworking.googleapis.com",
  ])

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_compute_global_address" "private_service_access" {
  project       = var.project_id
  name          = "google-managed-services-glab-dev"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  address       = "10.40.0.0"
  prefix_length = 20
  network       = module.vpc.network_self_link
}

resource "google_service_networking_connection" "private_vpc_connection" {
  network                 = module.vpc.network_self_link
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_service_access.name]

  depends_on = [google_project_service.cloudsql_apis]
}

resource "google_service_account" "kubelab_api" {
  project      = var.project_id
  account_id   = "kubelab-api"
  display_name = "KubeLab API Cloud SQL IAM"
}

resource "google_project_iam_member" "kubelab_api_cloudsql_roles" {
  for_each = toset([
    "roles/cloudsql.client",
    "roles/cloudsql.instanceUser",
  ])

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.kubelab_api.email}"
}

resource "google_service_account_iam_member" "kubelab_api_workload_identity" {
  service_account_id = google_service_account.kubelab_api.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[glab-platform/glab-api]"
}

module "cloudsql" {
  source  = "terraform-google-modules/sql-db/google//modules/postgresql"
  version = "28.4.0"

  project_id           = var.project_id
  name                 = "kubelab-pg"
  random_instance_name = false
  database_version     = "POSTGRES_17"
  edition              = "ENTERPRISE"
  region               = var.region
  zone                 = "${var.region}-a"
  tier                 = "db-f1-micro"
  availability_type    = "ZONAL"

  disk_size                   = 10
  disk_type                   = "PD_SSD"
  disk_autoresize             = true
  disk_autoresize_limit       = 0
  deletion_protection         = true
  deletion_protection_enabled = true

  enable_default_db   = true
  db_name             = "kubelab"
  enable_default_user = false

  ip_configuration = {
    ipv4_enabled                  = false
    private_network               = module.vpc.network_self_link
    allocated_ip_range            = null
    ssl_mode                      = "ALLOW_UNENCRYPTED_AND_ENCRYPTED"
    authorized_networks           = []
    psc_enabled                   = false
    psc_allowed_consumer_projects = []
  }

  backup_configuration = {
    enabled                        = true
    start_time                     = "20:00"
    location                       = null
    point_in_time_recovery_enabled = false
    transaction_log_retention_days = 7
    retained_backups               = 7
    retention_unit                 = "COUNT"
  }

  database_flags = [
    {
      name  = "cloudsql.iam_authentication"
      value = "on"
    }
  ]

  iam_users = []

  module_depends_on = [
    google_service_networking_connection.private_vpc_connection,
  ]
}

resource "google_sql_user" "kubelab_api_iam" {
  project  = var.project_id
  instance = module.cloudsql.instance_name
  name     = trimsuffix(google_service_account.kubelab_api.email, ".gserviceaccount.com")
  type     = "CLOUD_IAM_SERVICE_ACCOUNT"
}

resource "google_service_account" "kubelab_devops_bot" {
  project      = var.project_id
  account_id   = "kubelab-devops-bot"
  display_name = "KubeLab DevOps Bot Cloud SQL IAM (read-only)"
}

resource "google_project_iam_member" "kubelab_devops_bot_cloudsql_roles" {
  for_each = toset([
    "roles/cloudsql.client",
    "roles/cloudsql.instanceUser",
  ])

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.kubelab_devops_bot.email}"
}

resource "google_service_account_iam_member" "kubelab_devops_bot_workload_identity" {
  service_account_id = google_service_account.kubelab_devops_bot.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[glab-platform/glab-devops-bot]"
}

resource "google_sql_user" "kubelab_devops_bot_iam" {
  project  = var.project_id
  instance = module.cloudsql.instance_name
  name     = trimsuffix(google_service_account.kubelab_devops_bot.email, ".gserviceaccount.com")
  type     = "CLOUD_IAM_SERVICE_ACCOUNT"
}

