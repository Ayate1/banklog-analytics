
  
  create view "banklog"."main_curated"."int_log_events__dbt_tmp" as (
    -- Retain all valid rows. Identity tests fail on duplicates; never hide them.
SELECT event_id, source_id, dataset_version, run_id, ingested_at,
    event_timestamp, event_date, source_event_date, event_local_datetime,
    host_id, service_id, application_id, component_name, event_type,
    severity, severity_raw, message, message_size_bytes, raw_line_size_bytes,
    is_alert, alert_label, message_empty, date_consistent, observed_service_version,
    is_synthetic, source_offset, source_index, format_type,
    1 AS event_count
FROM "banklog"."main_curated"."int_event_candidates"
WHERE parse_error IS NULL
  );
