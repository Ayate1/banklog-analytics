-- All banking events remain visible in staging, including invalid ones.
WITH extracted AS (
    SELECT run_id, ingested_at, source_id, payload,
        {{ extract_json('payload', '$.event_id') }} AS event_id,
        {{ extract_json('payload', '$.dataset_version') }} AS dataset_version,
        {{ curated_try_cast(extract_json('payload', '$.source_index'), 'integer') }} AS source_index,
        {{ curated_try_cast(extract_json('payload', '$.event_timestamp'), 'instant') }} AS event_timestamp,
        {{ extract_json('payload', '$.service_id') }} AS service_id,
        {{ extract_json('payload', '$.application_id') }} AS application_id,
        {{ extract_json('payload', '$.host_id') }} AS host_id,
        {{ extract_json('payload', '$.service_version') }} AS observed_service_version,
        {{ extract_json('payload', '$.severity') }} AS severity_raw,
        {{ extract_json('payload', '$.event_type') }} AS event_type,
        {{ extract_json('payload', '$.message') }} AS message,
        {{ curated_try_cast(extract_json('payload', '$.is_synthetic'), 'bool') }} AS is_synthetic
    FROM {{ source('banklog_raw','records') }}
    WHERE entity = 'banking_logs'
)
SELECT *,
    {{ curated_utc_date('event_timestamp') }} AS event_date,
    {{ curated_message_bytes('message') }} AS message_size_bytes,
    {{ curated_severity('severity_raw') }} AS severity,
    CASE WHEN message IS NOT NULL THEN TRIM(message) = '' END AS message_empty,
    CASE
        WHEN source_id IS DISTINCT FROM 'banking_simulated' OR is_synthetic IS DISTINCT FROM TRUE THEN 'invalid_source'
        WHEN event_id IS NULL OR TRIM(event_id) = '' THEN 'missing_event_id'
        WHEN dataset_version IS NULL OR TRIM(dataset_version) = '' THEN 'missing_dataset_version'
        WHEN source_index IS NULL OR source_index < 0 THEN 'invalid_source_index'
        WHEN event_timestamp IS NULL THEN 'invalid_temporal_fields'
        WHEN NULLIF(TRIM(service_id),'') IS NULL OR NULLIF(TRIM(application_id),'') IS NULL
          OR NULLIF(TRIM(host_id),'') IS NULL OR NULLIF(TRIM(observed_service_version),'') IS NULL
          OR NULLIF(TRIM(event_type),'') IS NULL THEN 'missing_business_key'
        ELSE NULL END AS parse_error
FROM extracted
