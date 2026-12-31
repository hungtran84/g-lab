# Minimal OLGTM observability storage (Loki + Tempo GCS buckets) and
# Workload Identity IAM bindings for the observability namespace.

resource "google_storage_bucket" "loki" {
  project                     = var.project_id
  name                        = "${var.project_id}-loki"
  location                    = var.region
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true

  lifecycle_rule {
    condition {
      age = 14
    }
    action {
      type = "Delete"
    }
  }
}

resource "google_storage_bucket" "tempo" {
  project                     = var.project_id
  name                        = "${var.project_id}-tempo"
  location                    = var.region
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true

  lifecycle_rule {
    condition {
      age = 14
    }
    action {
      type = "Delete"
    }
  }
}

resource "google_service_account" "loki" {
  project      = var.project_id
  account_id   = "kubelab-loki"
  display_name = "KubeLab Loki GCS"
}

resource "google_service_account" "tempo" {
  project      = var.project_id
  account_id   = "kubelab-tempo"
  display_name = "KubeLab Tempo GCS"
}

resource "google_storage_bucket_iam_member" "loki_object_admin" {
  bucket = google_storage_bucket.loki.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.loki.email}"
}

resource "google_storage_bucket_iam_member" "tempo_object_admin" {
  bucket = google_storage_bucket.tempo.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.tempo.email}"
}

resource "google_service_account_iam_member" "loki_workload_identity" {
  service_account_id = google_service_account.loki.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[observability/loki]"
}

resource "google_service_account_iam_member" "tempo_workload_identity" {
  service_account_id = google_service_account.tempo.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[observability/tempo]"
}

resource "google_storage_bucket_iam_member" "loki_bucket_reader" {
  bucket = google_storage_bucket.loki.name
  role   = "roles/storage.legacyBucketReader"
  member = "serviceAccount:${google_service_account.loki.email}"
}

resource "google_storage_bucket_iam_member" "tempo_bucket_reader" {
  bucket = google_storage_bucket.tempo.name
  role   = "roles/storage.legacyBucketReader"
  member = "serviceAccount:${google_service_account.tempo.email}"
}
