
  
  create view "banklog"."main_curated"."int_event_candidates__dbt_tmp" as (
    -- Explicit common schema; missing applicability is NULL, not fabricated.
SELECT event_id, source_id, dataset_version, run_id, ingested_at, payload,
    event_timestamp, event_date, source_event_date, event_local_datetime,
    host_id, CAST(NULL AS VARCHAR) AS service_id,
    CAST(NULL AS VARCHAR) AS application_id, component_name,
    event_type, severity, severity_raw, message, message_size_bytes,
    raw_line_size_bytes, is_alert, alert_label, message_empty, date_consistent,
    CAST(NULL AS VARCHAR) AS observed_service_version,
    FALSE AS is_synthetic, source_offset, CAST(NULL AS BIGINT) AS source_index,
    format_type, parse_error
FROM "banklog"."main_curated"."stg_bgl_logs"
UNION ALL
SELECT event_id, source_id, dataset_version, run_id, ingested_at, payload,
    event_timestamp, event_date, CAST(NULL AS DATE), CAST(NULL AS TIMESTAMP),
    host_id, service_id, application_id, CAST(NULL AS VARCHAR),
    event_type, severity, severity_raw, message, message_size_bytes,
    CAST(NULL AS BIGINT), CAST(NULL AS BOOLEAN), CAST(NULL AS VARCHAR), message_empty,
    CAST(NULL AS BOOLEAN), observed_service_version,
    is_synthetic, CAST(NULL AS BIGINT), source_index,
    'structured_json', parse_error
FROM "banklog"."main_curated"."stg_banking_logs"
  );
