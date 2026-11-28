
  
  create view "banklog"."main_curated"."stg_banking_logs__dbt_tmp" as (
    WITH source_data AS (

    SELECT *
    FROM "banklog"."raw"."records"

    WHERE entity = 'banking_logs'
      AND source_id = 'banking_simulated'

),

transformed AS (

    SELECT

        

    

        json_extract_string(
            payload,
            '$.event_id'
        )

    


            AS event_id,

        source_id,

        

    

        json_extract_string(
            payload,
            '$.dataset_version'
        )

    


            AS dataset_version,

        CAST(
            

    

        json_extract_string(
            payload,
            '$.source_index'
        )

    


            AS BIGINT
        ) AS source_index,

        CAST(
            

    

        json_extract_string(
            payload,
            '$.event_timestamp'
        )

    


            AS TIMESTAMPTZ
        ) AS event_timestamp,

        

    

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

        UPPER(
            TRIM(
                

    

        json_extract_string(
            payload,
            '$.severity'
        )

    


            )
        ) AS severity,

        

    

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

        TRUE AS is_synthetic,

        run_id,

        ingested_at

    FROM source_data

)

SELECT *
FROM transformed
  );
