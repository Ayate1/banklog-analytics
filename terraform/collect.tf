
# ======================================
# CLOUD STORAGE
# ======================================

resource "google_storage_bucket" "source" {
  name          = "${var.project_id}-banklog-source"
  location      = var.region
  storage_class = "STANDARD"

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = var.allow_data_destroy

  depends_on = [google_project_service.apis]
}

resource "google_storage_bucket" "landing" {
  name          = "${var.project_id}-banklog-landing"
  location      = var.region
  storage_class = "STANDARD"

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = var.allow_data_destroy

  depends_on = [google_project_service.apis]
}

# ======================================
# BIGQUERY DATASETS
# ======================================

resource "google_bigquery_dataset" "datasets" {
  for_each = local.config.datasets

  dataset_id = each.value
  project    = var.project_id
  location   = var.region

  delete_contents_on_destroy = var.allow_data_destroy

  depends_on = [google_project_service.apis]
}

# ======================================
# BIGQUERY RAW RECORDS
# ======================================

resource "google_bigquery_table" "raw_records" {
  dataset_id = google_bigquery_dataset.datasets["raw"].dataset_id
  table_id   = local.config.tables.records

  deletion_protection = !var.allow_data_destroy

  time_partitioning {
    type  = "DAY"
    field = "ingested_at"
  }

  clustering = ["entity", "source_id"]

  schema = jsonencode([
    {
      name = "run_id"
      type = "STRING"
      mode = "REQUIRED"
    },
    {
      name = "ingested_at"
      type = "TIMESTAMP"
      mode = "REQUIRED"
    },
    {
      name = "entity"
      type = "STRING"
      mode = "REQUIRED"
    },
    {
      name = "source_id"
      type = "STRING"
      mode = "REQUIRED"
    },
    {
      name = "payload"
      type = "JSON"
      mode = "REQUIRED"
    }
  ])
}

# ======================================
# INGESTION CONTROL TABLE
# ======================================

resource "google_bigquery_table" "loaded_runs" {
  dataset_id = google_bigquery_dataset.datasets["raw"].dataset_id
  table_id   = local.config.tables.loaded_runs

  deletion_protection = !var.allow_data_destroy

  schema = jsonencode([
    {
      name = "run_id"
      type = "STRING"
      mode = "REQUIRED"
    },
    {
      name = "run_sequence"
      type = "INT64"
      mode = "REQUIRED"
    },
    {
      name = "record_count"
      type = "INT64"
      mode = "REQUIRED"
    },
    {
      name = "manifest"
      type = "JSON"
      mode = "REQUIRED"
    },
    {
      name = "loaded_at"
      type = "TIMESTAMP"
      mode = "REQUIRED"
    }
  ])
}

# ======================================
# ARTIFACT REGISTRY
# ======================================

resource "google_artifact_registry_repository" "images" {
  location      = var.region
  repository_id = local.config.registry_repository
  description   = "BankLog Analytics Docker images"
  format        = "DOCKER"

  depends_on = [google_project_service.apis]
}
