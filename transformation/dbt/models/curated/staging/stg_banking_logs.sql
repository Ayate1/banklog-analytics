WITH source_data AS (

    SELECT *
    FROM {{ source('banklog_raw', 'records') }}

    WHERE entity = 'banking_logs'
      AND source_id = 'banking_simulated'

),

transformed AS (

    SELECT

        {{ extract_json('payload', '$.event_id') }}
            AS event_id,

        source_id,

        {{ extract_json('payload', '$.dataset_version') }}
            AS dataset_version,

        CAST(
            {{ extract_json('payload', '$.source_index') }}
            AS BIGINT
        ) AS source_index,

        CAST(
            {{ extract_json('payload', '$.event_timestamp') }}
            AS TIMESTAMPTZ
        ) AS event_timestamp,

        {{ extract_json('payload', '$.service_id') }}
            AS service_id,

        {{ extract_json('payload', '$.application_id') }}
            AS application_id,

        {{ extract_json('payload', '$.host_id') }}
            AS host_id,

        {{ extract_json('payload', '$.service_version') }}
            AS observed_service_version,

        UPPER(
            TRIM(
                {{ extract_json('payload', '$.severity') }}
            )
        ) AS severity,

        {{ extract_json('payload', '$.event_type') }}
            AS event_type,

        {{ extract_json('payload', '$.message') }}
            AS message,

        TRUE AS is_synthetic,

        run_id,

        ingested_at

    FROM source_data

)

SELECT *
FROM transformed
