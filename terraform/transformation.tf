
variable "dbt_image" {
  description = "Docker image URI for dbt BigQuery"
  type        = string
  default     = null
}

resource "google_cloud_run_v2_job" "dbt" {
  count = var.dbt_image == null ? 0 : 1

  name     = "${local.config.prefix}-dbt"
  project  = var.project_id
  location = var.region

  deletion_protection = false

  template {
    task_count  = 1
    parallelism = 1

    template {
      service_account = google_service_account.transform.email

      timeout     = "1800s"
      max_retries = 0

      containers {
        image = var.dbt_image

        resources {
          limits = {
            cpu    = "1"
            memory = "2Gi"
          }
        }

        env {
          name  = "BANKLOG_GCP_PROJECT"
          value = var.project_id
        }

        env {
          name  = "BANKLOG_BQ_REGION"
          value = var.region
        }

        env {
          name  = "BANKLOG_BQ_DATASET"
          value = local.config.prefix
        }

        env {
          name  = "BANKLOG_RAW_SCHEMA"
          value = local.config.datasets.raw
        }
      }
    }
  }

  depends_on = [
    google_project_service.apis,
    google_project_iam_member.transform_job_user,
    google_bigquery_dataset_iam_member.transform_raw_reader,
    google_bigquery_dataset_iam_member.transform_editor
  ]
}

output "dbt_job_name" {
  value = try(google_cloud_run_v2_job.dbt[0].name, null)
}
