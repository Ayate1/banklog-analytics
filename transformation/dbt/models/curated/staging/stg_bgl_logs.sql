-- Preserve raw payload; parse the two BGL header layouts without guessing a timezone.
WITH extracted AS (
    SELECT run_id, ingested_at, source_id, payload,
        {{ extract_json('payload', '$.event_id') }} AS event_id,
        {{ extract_json('payload', '$.dataset_version') }} AS dataset_version,
        {{ curated_try_cast(extract_json('payload', '$.source_offset'), 'integer') }} AS source_offset,
        {{ curated_try_cast(extract_json('payload', '$.raw_line_size_bytes'), 'integer') }} AS raw_line_size_bytes,
        {{ extract_json('payload', '$.raw_line') }} AS raw_line,
        {{ extract_json('payload', '$.raw_line_base64') }} AS raw_line_base64
    FROM {{ source('banklog_raw','records') }}
    WHERE entity = 'bgl_logs'
), lines AS (
    SELECT *, regexp_replace(raw_line, '[[:space:]]+$', '') AS clean_line
    FROM extracted
), tokens AS (
    SELECT *,
        {% for i in range(9) %}
        {{ bgl_token('clean_line', i) }} AS t{{ i }}{% if not loop.last %},{% endif %}
        {% endfor %}
    FROM lines
), candidates AS (
    SELECT *,
        COALESCE(t6 IN ('RAS','NULL') AND t8 IS NOT NULL, FALSE) AS standard_candidate,
        COALESCE(t5 IN ('RAS','NULL') AND t7 IS NOT NULL, FALSE) AS short_candidate
    FROM tokens
), formats AS (
    SELECT *, CASE
        WHEN standard_candidate AND short_candidate THEN
            CASE
                WHEN t8 IN ('INFO','WARNING','ERROR','SEVERE','FAILURE','FATAL')
                  AND t7 NOT IN ('INFO','WARNING','ERROR','SEVERE','FAILURE','FATAL') THEN 'standard'
                WHEN t7 IN ('INFO','WARNING','ERROR','SEVERE','FAILURE','FATAL')
                  AND t8 NOT IN ('INFO','WARNING','ERROR','SEVERE','FAILURE','FATAL') THEN 'without_node_repeat'
                ELSE 'ambiguous' END
        WHEN standard_candidate THEN 'standard'
        WHEN short_candidate THEN 'without_node_repeat'
        ELSE 'unrecognized' END AS format_type
    FROM candidates
), parsed AS (
    SELECT run_id, ingested_at, source_id, payload, event_id, dataset_version,
        source_offset, raw_line_size_bytes, raw_line, raw_line_base64, format_type,
        t0 AS alert_label, t1 AS timestamp_unix_raw, t2 AS source_date_raw,
        t3 AS host_id, t4 AS event_time_raw,
        CASE WHEN format_type = 'standard' THEN t5 END AS node_repeat,
        CASE WHEN format_type = 'standard' THEN t6 WHEN format_type = 'without_node_repeat' THEN t5 END AS event_type,
        CASE WHEN format_type = 'standard' THEN t7 WHEN format_type = 'without_node_repeat' THEN t6 END AS component_name,
        CASE WHEN format_type = 'standard' THEN t8 WHEN format_type = 'without_node_repeat' THEN t7 END AS severity_raw,
        CASE WHEN format_type = 'standard' THEN {{ bgl_message('clean_line',9) }}
             WHEN format_type = 'without_node_repeat' THEN {{ bgl_message('clean_line',8) }} END AS message,
        {{ curated_try_cast(curated_capture('t1','^([+-]?[0-9]+)$'), 'integer') }} AS timestamp_unix,
        {{ curated_try_cast("replace(" ~ curated_capture('t2','^([0-9]{4}[.][0-9]{2}[.][0-9]{2})$') ~ ", '.', '-')", 'date') }} AS source_event_date,
        CASE WHEN {{ curated_capture('t4','^([0-9]{4}-[0-9]{2}-[0-9]{2}-[0-9]{2}[.][0-9]{2}[.][0-9]{2}[.][0-9]{6})$') }} IS NOT NULL THEN
            {{ curated_try_cast("concat(substr(t4,1,10),' ',replace(substr(t4,12,8),'.',':'),substr(t4,20))", 'local_time') }}
        END AS event_local_datetime
    FROM formats
), typed AS (
    SELECT *, {{ curated_epoch_seconds('timestamp_unix') }} AS event_timestamp,
        {{ curated_severity('severity_raw') }} AS severity
    FROM parsed
)
SELECT *,
    {{ curated_utc_date('event_timestamp') }} AS event_date,
    {{ curated_message_bytes('message') }} AS message_size_bytes,
    CASE WHEN alert_label IS NOT NULL THEN alert_label <> '-' END AS is_alert,
    CASE WHEN message IS NOT NULL THEN TRIM(message) = '' END AS message_empty,
    source_event_date = CAST(event_local_datetime AS DATE) AS date_consistent,
    CASE
        WHEN source_id IS DISTINCT FROM 'bgl' THEN 'invalid_source'
        WHEN event_id IS NULL OR TRIM(event_id) = '' THEN 'missing_event_id'
        WHEN dataset_version IS NULL OR TRIM(dataset_version) = '' THEN 'missing_dataset_version'
        WHEN source_offset IS NULL OR source_offset < 0 OR raw_line_size_bytes IS NULL OR raw_line_size_bytes <= 0 THEN 'invalid_raw_metadata'
        WHEN raw_line IS NULL AND raw_line_base64 IS NOT NULL THEN 'invalid_utf8'
        WHEN raw_line IS NULL OR TRIM(raw_line) = '' THEN 'empty_line'
        WHEN format_type = 'ambiguous' THEN 'ambiguous_header'
        WHEN format_type = 'unrecognized' THEN 'unrecognized_header'
        WHEN event_timestamp IS NULL OR source_event_date IS NULL OR event_local_datetime IS NULL THEN 'invalid_temporal_fields'
        ELSE NULL END AS parse_error
FROM typed
