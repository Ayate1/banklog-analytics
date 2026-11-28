
locals {
  source_mount_path = "/mnt/bgl"
}

resource "google_cloud_run_v2_service" "source_api" {
  count = var.source_image == null ? 0 : 1

  name     = "${local.config.prefix}-source-api"
  project  = var.project_id
  location = var.region

  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false

  template {
    service_account = google_service_account.source.email

    execution_environment = "EXECUTION_ENVIRONMENT_GEN2"

    timeout = "300s"

    max_instance_request_concurrency = 1

    scaling {
      min_instance_count = 0
      max_instance_count = 1
    }

    containers {
      image = var.source_image

      ports {
        container_port = 8000
      }

      resources {
        limits = {
          cpu    = "1"
          memory = "1Gi"
        }

        cpu_idle = true
      }

      env {
        name  = "BGL_PATH"
        value = "${local.source_mount_path}/${local.config.source_object}"
      }

      env {
        name  = "BANKING_RELEASE"
        value = tostring(var.banking_release)
      }

      volume_mounts {
        name       = "bgl-source"
        mount_path = local.source_mount_path
      }
    }

    volumes {
      name = "bgl-source"

      gcs {
        bucket    = google_storage_bucket.source.name
        read_only = true
      }
    }
  }

  depends_on = [
    google_project_service.apis,
    google_storage_bucket_iam_member.source_reader
  ]
}
