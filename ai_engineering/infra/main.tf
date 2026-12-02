# Optional module: call from the existing Terraform root. Do not run separately.
terraform {
  required_providers {
    google = {
      source = "hashicorp/google"
      version = ">= 5.0"
    }
  }
}

variable "project_id" { type = string }
variable "region" { type = string }
variable "analytics_dataset" { type = string }
variable "bq_location" { type = string }
variable "model_location" { type = string }
variable "model_name" { type = string }
variable "image" { type = string }
variable "invokers" { type = set(string) }
variable "maximum_bytes_billed" {
  type = number
  default = 1073741824
}

resource "google_service_account" "ai" {
  project = var.project_id
  account_id = "banklog-ai-copilot"
  display_name = "BankLog AI read-only agent"
}

resource "google_project_iam_member" "jobs" {
  project = var.project_id
  role = "roles/bigquery.jobUser"
  member = "serviceAccount:${google_service_account.ai.email}"
}

resource "google_project_iam_member" "vertex" {
  project = var.project_id
  role = "roles/aiplatform.user"
  member = "serviceAccount:${google_service_account.ai.email}"
}

resource "google_bigquery_dataset_iam_member" "analytics" {
  project = var.project_id
  dataset_id = var.analytics_dataset
  role = "roles/bigquery.dataViewer"
  member = "serviceAccount:${google_service_account.ai.email}"
}

resource "google_cloud_run_v2_service" "copilot" {
  project = var.project_id
  name = "banklog-ai-copilot"
  location = var.region
  deletion_protection = false
  ingress = "INGRESS_TRAFFIC_ALL"
  template {
    service_account = google_service_account.ai.email
    timeout = "120s"
    max_instance_request_concurrency = 4
    scaling {
      min_instance_count = 0
      max_instance_count = 2
    }
    containers {
      image = var.image
      ports { container_port = 8080 }
      resources {
        limits = { cpu = "1", memory = "1Gi" }
        cpu_idle = true
      }
      dynamic "env" {
        for_each = {
          GOOGLE_CLOUD_PROJECT = var.project_id
          GOOGLE_CLOUD_LOCATION = var.model_location
          GOOGLE_GENAI_USE_VERTEXAI = "TRUE"
          BANKLOG_MODEL = var.model_name
          BANKLOG_BQ_PROJECT = var.project_id
          BANKLOG_BQ_DATASET = var.analytics_dataset
          BANKLOG_BQ_LOCATION = var.bq_location
          BANKLOG_MAX_BYTES = tostring(var.maximum_bytes_billed)
        }
        content {
          name = env.key
          value = env.value
        }
      }
    }
  }
  depends_on = [google_project_iam_member.jobs, google_project_iam_member.vertex, google_bigquery_dataset_iam_member.analytics]
}

# No allUsers or allAuthenticatedUsers. Grant only specified identities.
resource "google_cloud_run_v2_service_iam_member" "invoker" {
  for_each = var.invokers
  project = var.project_id
  location = var.region
  name = google_cloud_run_v2_service.copilot.name
  role = "roles/run.invoker"
  member = each.value
  lifecycle {
    precondition {
      condition = can(regex("^(user|group|serviceAccount):[^ ]+$", each.value))
      error_message = "Use a specific user, group or service account."
    }
  }
}

output "service_url" { value = google_cloud_run_v2_service.copilot.uri }
output "service_account" { value = google_service_account.ai.email }
