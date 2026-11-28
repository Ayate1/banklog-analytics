
output "project_id" {
  value = var.project_id
}

output "region" {
  value = var.region
}

output "source_bucket" {
  value = google_storage_bucket.source.name
}

output "landing_bucket" {
  value = google_storage_bucket.landing.name
}

output "bigquery_datasets" {
  value = {
    for key, dataset in google_bigquery_dataset.datasets :
    key => dataset.dataset_id
  }
}

output "artifact_registry" {
  value = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.images.repository_id}"
}

output "source_service_account" {
  value = google_service_account.source.email
}

output "collect_service_account" {
  value = google_service_account.collect.email
}

output "transform_service_account" {
  value = google_service_account.transform.email
}
output "source_api_url" {
  description = "Private Source API endpoint"
  value       = try(google_cloud_run_v2_service.source_api[0].uri, null)
}