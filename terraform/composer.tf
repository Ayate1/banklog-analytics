# Composer is optional and billed while idle. Enable only for the final demo.
variable "composer_image_version" {
  description = "Composer Gen 3 image; pin an available Airflow 2 build before deployment"
  type        = string
  default     = "composer-3-airflow-2"
}

resource "google_project_service" "composer_api" {
  count              = var.enable_composer ? 1 : 0
  project            = var.project_id
  service            = "composer.googleapis.com"
  disable_on_destroy = false
}

resource "google_service_account" "composer" {
  count        = var.enable_composer ? 1 : 0
  project      = var.project_id
  account_id   = "${local.config.prefix}-composer"
  display_name = "BankLog Composer orchestration"
  depends_on   = [google_project_service.apis]
}

resource "google_project_iam_member" "composer_worker" {
  count   = var.enable_composer ? 1 : 0
  project = var.project_id
  role    = "roles/composer.worker"
  member  = "serviceAccount:${google_service_account.composer[0].email}"
}

resource "google_project_iam_member" "composer_bigquery_jobs" {
  count   = var.enable_composer ? 1 : 0
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.composer[0].email}"
}

resource "google_bigquery_dataset_iam_member" "composer_raw_reader" {
  count      = var.enable_composer ? 1 : 0
  project    = var.project_id
  dataset_id = google_bigquery_dataset.datasets["raw"].dataset_id
  role       = "roles/bigquery.dataViewer"
  member     = "serviceAccount:${google_service_account.composer[0].email}"
}

resource "google_cloud_run_v2_service_iam_member" "composer_source" {
  count    = var.enable_composer && var.source_image != null ? 1 : 0
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.source_api[0].name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.composer[0].email}"
}

resource "google_cloud_run_v2_service_iam_member" "composer_collector" {
  count    = var.enable_composer && var.source_image != null && var.collector_image != null ? 1 : 0
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.collector[0].name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.composer[0].email}"
}

resource "google_cloud_run_v2_job_iam_member" "composer_dbt" {
  count    = var.enable_composer && var.dbt_image != null ? 1 : 0
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_job.dbt[0].name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.composer[0].email}"
}

# Polling the regional long-running operation needs project-level read access.
resource "google_project_iam_member" "composer_run_viewer" {
  count   = var.enable_composer ? 1 : 0
  project = var.project_id
  role    = "roles/run.viewer"
  member  = "serviceAccount:${google_service_account.composer[0].email}"
}

# Separate disposable bucket for DAGs and Composer artifacts, never raw data.
resource "google_storage_bucket" "composer" {
  count                       = var.enable_composer ? 1 : 0
  project                     = var.project_id
  name                        = "${var.project_id}-${local.config.prefix}-composer"
  location                    = var.region
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true
  depends_on                  = [google_project_service.apis]
}

locals {
  composer_dag_files = toset([
    "banklog_cloud_pipeline.py",
    "banklog_cloud_tasks.py"
  ])
  composer_airflow_config = {
    project_id        = var.project_id
    region            = var.region
    source_api_url    = try(google_cloud_run_v2_service.source_api[0].uri, null)
    collector_url     = try(google_cloud_run_v2_service.collector[0].uri, null)
    raw_dataset       = local.config.datasets.raw
    loaded_runs_table = local.config.tables.loaded_runs
    dbt_job_name      = try(google_cloud_run_v2_job.dbt[0].name, null)
  }
}

resource "google_composer_environment" "banklog" {
  count   = var.enable_composer ? 1 : 0
  project = var.project_id
  name    = "${local.config.prefix}-composer"
  region  = var.region

  storage_config {
    bucket = google_storage_bucket.composer[0].name
  }

  config {
    environment_size = "ENVIRONMENT_SIZE_SMALL"
    node_config {
      service_account = google_service_account.composer[0].email
    }
    software_config {
      image_version = var.composer_image_version
      env_variables = {
        AIRFLOW_VAR_BANKLOG_CLOUD_CONFIG = jsonencode(local.composer_airflow_config)
      }
    }
    workloads_config {
      worker {
        cpu        = 0.5
        memory_gb  = 2
        storage_gb = 1
        min_count  = 1
        max_count  = 1
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.source_image != null && var.collector_image != null && var.dbt_image != null
      error_message = "Deploy the three application images before enabling Composer."
    }
  }

  depends_on = [
    google_project_service.composer_api,
    google_project_iam_member.composer_worker,
    google_project_iam_member.composer_bigquery_jobs,
    google_project_iam_member.composer_run_viewer,
    google_bigquery_dataset_iam_member.composer_raw_reader,
    google_cloud_run_v2_service_iam_member.composer_source,
    google_cloud_run_v2_service_iam_member.composer_collector,
    google_cloud_run_v2_job_iam_member.composer_dbt
  ]
}

resource "google_storage_bucket_object" "composer_dags" {
  for_each = var.enable_composer ? local.composer_dag_files : toset([])
  bucket   = google_storage_bucket.composer[0].name
  name     = "dags/${each.value}"
  source   = "${path.module}/../transformation/dags/${each.value}"
  # Make Terraform notice content changes even when the local path is unchanged.
  detect_md5hash = filemd5("${path.module}/../transformation/dags/${each.value}")
  depends_on     = [google_composer_environment.banklog]
}

output "composer_environment_name" {
  value = try(google_composer_environment.banklog[0].name, null)
}

output "composer_dag_bucket" {
  value = try(google_storage_bucket.composer[0].name, null)
}
