-- Explicit common schema; missing applicability is NULL, not fabricated.
SELECT event_id, source_id, dataset_version, run_id, ingested_at, payload,
    event_timestamp, event_date, source_event_date, event_local_datetime,
    host_id, {{ curated_null('text') }} AS service_id,
    {{ curated_null('text') }} AS application_id, component_name,
    event_type, severity, severity_raw, message, message_size_bytes,
    raw_line_size_bytes, is_alert, alert_label, message_empty, date_consistent,
    {{ curated_null('text') }} AS observed_service_version,
    FALSE AS is_synthetic, source_offset, {{ curated_null('integer') }} AS source_index,
    format_type, parse_error
FROM {{ ref('stg_bgl_logs') }}
UNION ALL
SELECT event_id, source_id, dataset_version, run_id, ingested_at, payload,
    event_timestamp, event_date, {{ curated_null('date') }}, {{ curated_null('local_time') }},
    host_id, service_id, application_id, {{ curated_null('text') }},
    event_type, severity, severity_raw, message, message_size_bytes,
    {{ curated_null('integer') }}, {{ curated_null('bool') }}, {{ curated_null('text') }}, message_empty,
    {{ curated_null('bool') }}, observed_service_version,
    is_synthetic, {{ curated_null('integer') }}, source_index,
    'structured_json', parse_error
FROM {{ ref('stg_banking_logs') }}
