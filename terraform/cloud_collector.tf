variable "collector_image" {
  description = "Immutable Docker image URI for the cloud collector"
  type        = string
  default     = null
}

resource "google_cloud_run_v2_service" "collector" {
  count               = var.source_image != null && var.collector_image != null ? 1 : 0
  name                = "${local.config.prefix}-collector"
  project             = var.project_id
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false

  template {
    service_account                  = google_service_account.collect.email
    timeout                          = "900s"
    max_instance_request_concurrency = 1
    scaling {
      min_instance_count = 0
      max_instance_count = 1
    }
    containers {
      image = var.collector_image
      ports {
        container_port = 8080
      }
      resources {
        limits = {
          cpu    = "1"
          memory = "1Gi"
        }
        cpu_idle = true
      }
      env {
        name  = "PROJECT_ID"
        value = var.project_id
      }
      env {
        name  = "REGION"
        value = var.region
      }
      env {
        name  = "LANDING_BUCKET"
        value = google_storage_bucket.landing.name
      }
      env {
        name  = "SOURCE_API_URL"
        value = google_cloud_run_v2_service.source_api[0].uri
      }
    }
  }
  depends_on = [
    google_cloud_run_v2_service_iam_member.collector_source_invoker,
    google_storage_bucket_iam_member.landing_writer,
    google_project_iam_member.collect_job_user,
    google_bigquery_dataset_iam_member.collect_raw_editor,
    google_bigquery_table.raw_records,
    google_bigquery_table.loaded_runs
  ]
}

output "collector_url" {
  value = try(google_cloud_run_v2_service.collector[0].uri, null)
}
