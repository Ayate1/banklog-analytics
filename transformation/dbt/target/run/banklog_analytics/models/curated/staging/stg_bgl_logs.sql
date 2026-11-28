
  
  create view "banklog"."main_curated"."stg_bgl_logs__dbt_tmp" as (
    -- Preserve raw payload; parse the two BGL header layouts without guessing a timezone.
WITH extracted AS (
    SELECT run_id, ingested_at, source_id, payload,
        

    

        json_extract_string(
            payload,
            '$.event_id'
        )

    

 AS event_id,
        

    

        json_extract_string(
            payload,
            '$.dataset_version'
        )

    

 AS dataset_version,
        TRY_CAST(

    

        json_extract_string(
            payload,
            '$.source_offset'
        )

    

 AS BIGINT) AS source_offset,
        TRY_CAST(

    

        json_extract_string(
            payload,
            '$.raw_line_size_bytes'
        )

    

 AS BIGINT) AS raw_line_size_bytes,
        

    

        json_extract_string(
            payload,
            '$.raw_line'
        )

    

 AS raw_line,
        

    

        json_extract_string(
            payload,
            '$.raw_line_base64'
        )

    

 AS raw_line_base64
    FROM "banklog"."raw"."records"
    WHERE entity = 'bgl_logs'
), lines AS (
    SELECT *, regexp_replace(raw_line, '[[:space:]]+$', '') AS clean_line
    FROM extracted
), tokens AS (
    SELECT *,
        
        NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){0}([^[:space:]]+)', 1), '') AS t0,
        
        NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){1}([^[:space:]]+)', 1), '') AS t1,
        
        NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){2}([^[:space:]]+)', 1), '') AS t2,
        
        NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){3}([^[:space:]]+)', 1), '') AS t3,
        
        NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){4}([^[:space:]]+)', 1), '') AS t4,
        
        NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){5}([^[:space:]]+)', 1), '') AS t5,
        
        NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){6}([^[:space:]]+)', 1), '') AS t6,
        
        NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){7}([^[:space:]]+)', 1), '') AS t7,
        
        NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){8}([^[:space:]]+)', 1), '') AS t8
        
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
        CASE WHEN format_type = 'standard' THEN COALESCE(NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){8}[^[:space:]]+[[:space:]]+(.*)$', 1), ''), '')
             WHEN format_type = 'without_node_repeat' THEN COALESCE(NULLIF(
        regexp_extract(clean_line, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){7}[^[:space:]]+[[:space:]]+(.*)$', 1), ''), '') END AS message,
        TRY_CAST(NULLIF(
        regexp_extract(t1, '^([+-]?[0-9]+)$', 1), '') AS BIGINT) AS timestamp_unix,
        TRY_CAST(replace(NULLIF(
        regexp_extract(t2, '^([0-9]{4}[.][0-9]{2}[.][0-9]{2})$', 1), ''), '.', '-') AS DATE) AS source_event_date,
        CASE WHEN NULLIF(
        regexp_extract(t4, '^([0-9]{4}-[0-9]{2}-[0-9]{2}-[0-9]{2}[.][0-9]{2}[.][0-9]{2}[.][0-9]{6})$', 1), '') IS NOT NULL THEN
            TRY_CAST(concat(substr(t4,1,10),' ',replace(substr(t4,12,8),'.',':'),substr(t4,20)) AS TIMESTAMP)
        END AS event_local_datetime
    FROM formats
), typed AS (
    SELECT *, CASE WHEN timestamp_unix BETWEEN -62135596800 AND 253402300799 THEN
        to_timestamp(timestamp_unix)
    END AS event_timestamp,
        CASE WHEN UPPER(TRIM(severity_raw)) IN ('INFO','WARNING','ERROR','SEVERE','FAILURE','FATAL')
        THEN UPPER(TRIM(severity_raw)) ELSE 'UNKNOWN' END AS severity
    FROM parsed
)
SELECT *,
    CAST(timezone('UTC', event_timestamp) AS DATE) AS event_date,
    octet_length(encode(message)) AS message_size_bytes,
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
  );
