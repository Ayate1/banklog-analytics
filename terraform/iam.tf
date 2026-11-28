
# ======================================
# SERVICE ACCOUNTS
# ======================================

resource "google_service_account" "source" {
  account_id   = "banklog-source"
  display_name = "BankLog Source API"

  depends_on = [google_project_service.apis]
}

resource "google_service_account" "collect" {
  account_id   = "banklog-collect"
  display_name = "BankLog Collector"

  depends_on = [google_project_service.apis]
}

resource "google_service_account" "transform" {
  account_id   = "banklog-transform"
  display_name = "BankLog dbt Transformation"

  depends_on = [google_project_service.apis]
}

# ======================================
# SOURCE API PERMISSIONS
# ======================================

resource "google_storage_bucket_iam_member" "source_reader" {
  bucket = google_storage_bucket.source.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.source.email}"
}

# ======================================
# COLLECTOR PERMISSIONS
# ======================================

resource "google_storage_bucket_iam_member" "landing_writer" {
  bucket = google_storage_bucket.landing.name
  role   = "roles/storage.objectUser"
  member = "serviceAccount:${google_service_account.collect.email}"
}

resource "google_project_iam_member" "collect_job_user" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.collect.email}"
}

resource "google_bigquery_dataset_iam_member" "collect_raw_editor" {
  dataset_id = google_bigquery_dataset.datasets["raw"].dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:${google_service_account.collect.email}"
}

# ======================================
# DBT PERMISSIONS
# ======================================

resource "google_project_iam_member" "transform_job_user" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.transform.email}"
}

resource "google_bigquery_dataset_iam_member" "transform_raw_reader" {
  dataset_id = google_bigquery_dataset.datasets["raw"].dataset_id
  role       = "roles/bigquery.dataViewer"
  member     = "serviceAccount:${google_service_account.transform.email}"
}

resource "google_bigquery_dataset_iam_member" "transform_editor" {
  for_each = toset([
    "curated",
    "marts",
    "snapshots",
    "analytics"
  ])

  dataset_id = google_bigquery_dataset.datasets[each.key].dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:${google_service_account.transform.email}"
}

resource "google_cloud_run_v2_service_iam_member" "collector_source_invoker" {
  count = var.source_image == null ? 0 : 1

  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.source_api[0].name

  role   = "roles/run.invoker"
  member = "serviceAccount:${google_service_account.collect.email}"
}
