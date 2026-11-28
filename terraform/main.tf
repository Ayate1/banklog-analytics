
provider "google" {
  project = var.project_id
  region  = var.region
}

locals {
  config = jsondecode(
    file("${path.module}/../config/cloud.json")
  )

  required_apis = toset([
    "iam.googleapis.com",
    "storage.googleapis.com",
    "bigquery.googleapis.com",
    "run.googleapis.com",
    "artifactregistry.googleapis.com",
    "cloudbuild.googleapis.com"
  ])
}

resource "google_project_service" "apis" {
  for_each = local.required_apis

  project = var.project_id
  service = each.value

  disable_on_destroy = false
}
