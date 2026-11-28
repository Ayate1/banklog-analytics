
  
  create view "banklog"."main_curated"."stg_banking_logs__dbt_tmp" as (
    -- All banking events remain visible in staging, including invalid ones.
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
            '$.source_index'
        )

    

 AS BIGINT) AS source_index,
        TRY_CAST(

    

        json_extract_string(
            payload,
            '$.event_timestamp'
        )

    

 AS TIMESTAMPTZ) AS event_timestamp,
        

    

        json_extract_string(
            payload,
            '$.service_id'
        )

    

 AS service_id,
        

    

        json_extract_string(
            payload,
            '$.application_id'
        )

    

 AS application_id,
        

    

        json_extract_string(
            payload,
            '$.host_id'
        )

    

 AS host_id,
        

    

        json_extract_string(
            payload,
            '$.service_version'
        )

    

 AS observed_service_version,
        

    

        json_extract_string(
            payload,
            '$.severity'
        )

    

 AS severity_raw,
        

    

        json_extract_string(
            payload,
            '$.event_type'
        )

    

 AS event_type,
        

    

        json_extract_string(
            payload,
            '$.message'
        )

    

 AS message,
        TRY_CAST(

    

        json_extract_string(
            payload,
            '$.is_synthetic'
        )

    

 AS BOOLEAN) AS is_synthetic
    FROM "banklog"."raw"."records"
    WHERE entity = 'banking_logs'
)
SELECT *,
    CAST(timezone('UTC', event_timestamp) AS DATE) AS event_date,
    octet_length(encode(message)) AS message_size_bytes,
    CASE WHEN UPPER(TRIM(severity_raw)) IN ('INFO','WARNING','ERROR','SEVERE','FAILURE','FATAL')
        THEN UPPER(TRIM(severity_raw)) ELSE 'UNKNOWN' END AS severity,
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
  );
