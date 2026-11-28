# BankLog Analytics — Data Model

Status: proposed V1, to validate against `benchmarks/results/bgl_profile.json` and the complete warehouse. No cloud deployment is implied.

## 1. Scope and grain

Process: technical log observability and storage analysis. BGL is historical HPC data, not bank data; banking_simulated is a separate deterministic synthetic source. A fact is one structurally valid, deduplicated source event, identified by `event_id`. No raw record is deleted. Invalid events remain in `raw.records` and are exposed in `rejected_log_events`. Catalog records are not facts.

## 2. Conceptual source model (MCD)

```mermaid
erDiagram
  APPLICATION ||--o{ SERVICE : contains
  HOST ||--o{ SERVICE : hosts
  SERVICE ||--o{ BANKING_LOG : emits
  HOST ||--o{ BANKING_LOG : observes
  BGL_NODE ||--o{ BGL_LOG : emits
  BGL_COMPONENT ||--o{ BGL_LOG : categorizes
```

Banking host/application associations are present in both the service catalog and generated events; validate them against the catalog applicable to that event. BGL nodes are not banking hosts. The two source domains have no operational relationship.

## 3. Logical dimensional model (MLD)

```mermaid
erDiagram
  DIM_DATE ||--o{ FCT_LOG_EVENTS : date_key
  DIM_SOURCE ||--o{ FCT_LOG_EVENTS : source_key
  DIM_HOST ||--o{ FCT_LOG_EVENTS : host_key
  DIM_SERVICE ||--o{ FCT_LOG_EVENTS : service_key
  DIM_COMPONENT ||--o{ FCT_LOG_EVENTS : component_key
  DIM_SEVERITY ||--o{ FCT_LOG_EVENTS : severity_key
  DIM_EVENT_TYPE ||--o{ FCT_LOG_EVENTS : event_type_key
  FCT_LOG_EVENTS {
    string event_id PK
    int date_key FK
    string source_key FK
    string host_key FK
    string service_key FK
    string component_key FK
    string severity_key FK
    string event_type_key FK
    timestamp event_timestamp
    int event_count
    int raw_line_size_bytes
    int message_size_bytes
    boolean is_alert
    string observed_service_version
  }
  DIM_DATE {
    int date_key PK
    date calendar_date
  }
  DIM_SOURCE {
    string source_key PK
    string source_id
    boolean is_synthetic
  }
  DIM_HOST {
    string host_key PK
    string source_id
    string host_id
    string hostname
  }
  DIM_SERVICE {
    string service_key PK
    string source_id
    string service_id
    string service_name
    string application_id
    string application_name
  }
  DIM_COMPONENT {
    string component_key PK
    string source_id
    string component_name
  }
  DIM_SEVERITY {
    string severity_key PK
    string severity_name
  }
  DIM_EVENT_TYPE {
    string event_type_key PK
    string source_id
    string event_type_name
  }
```

Dimension business keys are source-scoped where applicable; derive stable technical keys by hashing a canonical tuple of the dimension name, source and business key (consistent encoding on both adapters). Use a dedicated NOT_APPLICABLE member for a concept absent by design, e.g. banking service for BGL and HPC component for simulated banking; reserve UNKNOWN for applicable but missing/unrecognized values. Do not silently equate BGL nodes with simulated hosts or HPC components with bank services. The date dimension uses UTC event date, not ingestion date; preserve BGL source-local date and detailed timestamp in staging. Normalize severity to INFO, WARNING, ERROR, SEVERE, FAILURE, FATAL, UNKNOWN, preserving raw severity in staging; confirm the mapping against the actual profiling report.

Measures: `event_count=1`; `raw_line_size_bytes` is the original BGL byte count including line ending, NULL for simulated events; `message_size_bytes` is the UTF-8 byte count of the parsed message (0 for an empty message, NULL if unavailable); `is_alert` follows the BGL label, NULL for synthetic records without an equivalent label. `observed_service_version` is supplied by simulated logs and NULL for BGL. These nullable fields express missing applicability rather than zeros. Store `run_id`, `ingested_at`, `dataset_version` as lineage in the fact or curated layer.

## 4. Physical model (MPD)

- Raw: `raw.records`, `raw.loaded_runs`; keep full JSON payload, run metadata and manifests. Raw loading is protected per run; event uniqueness across runs must be separately tested.
- Curated: `stg_bgl_logs`, `stg_banking_logs`, `stg_applications`, `stg_hosts`, `stg_services`, `rejected_log_events`, `int_log_events`. Preserve both BGL header variants, raw fields and diagnostic flags. Validate timestamps using safe casts; route structurally invalid or unusable timestamp rows to rejection, retain empty messages and unknown severity with explicit flags. Keep literal BGL type `NULL` distinct from SQL NULL. Normalize without changing raw payloads.
- Marts: seven `dim_*` tables and `fct_log_events`. DuckDB uses VARCHAR, BIGINT, INTEGER, BOOLEAN, TIMESTAMPTZ, DATE; BigQuery uses STRING, INT64, BOOL, TIMESTAMP, DATE. Adapter-specific parsing and byte-length functions can be isolated in dbt macros. BigQuery candidate fact design: partition by UTC event date; cluster by `source_key`, `severity_key`, `host_key` as a benchmark hypothesis, not a measured optimization. Include explicit `event_date DATE` in the physical fact for partitioning.
- Tests: unique/not_null on all primary keys; not_null and relationships on all fact FKs; accepted_values on normalized severity and source; singular reconciliation test (distinct raw event IDs = distinct valid event IDs + distinct rejected event IDs, with no overlap; separate raw duplicate check). Source freshness uses ingestion/load time, not historical event time; document the finite-source and empty-run semantics. Add temporal, catalog consistency and no overlapping snapshot validity tests.

## 5. SCD Type 2

Use `snap_services` with `unique_key=service_id` (currently one banking source; source-scoped key if extended), `strategy=check`, tracked attributes `service_version`, `criticality`, `status`. dbt supplies `dbt_scd_id`, `dbt_valid_from`, `dbt_valid_to`. Observe release 1 then release 2 (filter latest complete catalog by a run-sequence cutoff for replay if both already landed). Do not snapshot all historical catalog rows together, nor join historical facts to the current service attributes. `dim_service` holds stable identity attributes only. Snapshot timestamps reflect observation/replay time, not historical event time. For the current simulator, version-specific analysis uses the version carried by each event; only associate snapshot attributes by service and version after verifying the pair identifies a single state. If versions can recur or attributes change without version changes, add source-effective time/release identifiers before claiming as-of joins. A genuine event-time SCD2 join needs source-effective validity windows, not dbt observation time.

## 6. Business-question models

| Model | Question | Calculation / scope |
|---|---|---|
| `ana_daily_log_volume` | When do log volumes peak? | Count by UTC date/hour and source; do not compare unrelated historical periods without qualification. |
| `ana_severity_by_service` | Which simulated services have the highest share of severe events? | Count ERROR/FATAL/SEVERE/FAILURE divided by all valid events per service; exclude UNKNOWN from known-severity denominator if reporting known-severity rates, disclose denominator. |
| `ana_host_alerts` | Which BGL nodes generate most labeled alerts? | Count `is_alert=true` by BGL node, with volume context; not incident counts. |
| `ana_storage_by_component` | Which HPC components produce the most raw log bytes? | Sum BGL original line bytes, not actual compressed or billed storage. |
| `ana_service_version_quality` | How does simulated error share vary by software version? | Compare per service and observed version; descriptive, no causal inference. |

## 7. Acceptance before implementation

Confirm BGL fingerprint and full line count from the profile; inspect format and unknown severity distributions. Reconcile counts in DuckDB against manifests and confirm how many BGL lines are actually landed. The profile scans the original file; it does not load the full warehouse. Continue incremental collection and loading to EOF before final full-volume benchmarks. Preserve the initial catalog for SCD2 replay. Cloud resources, production idempotence and full dbt implementation remain to be done.

References: course Capstone README §§1–3; Data Engineering lesson 3 slides 10–12 (Kimball, fact/dimension, SCD); dbt & SQL lesson 6 slides 7, 9, 10, 15 (snapshot, sources, tests, project layers).
