
  
  create view "banklog"."main_curated"."stg_services__dbt_tmp" as (
    -- Preserve every collected catalog state. A current-state view is separate.
SELECT r.run_id, r.ingested_at, r.source_id, l.run_sequence,
        

    

        json_extract_string(
            r.payload,
            '$.service_id'
        )

    

 AS service_id,
        

    

        json_extract_string(
            r.payload,
            '$.service_name'
        )

    

 AS service_name,
        

    

        json_extract_string(
            r.payload,
            '$.application_id'
        )

    

 AS application_id,
        

    

        json_extract_string(
            r.payload,
            '$.host_id'
        )

    

 AS host_id,
        

    

        json_extract_string(
            r.payload,
            '$.service_version'
        )

    

 AS service_version,
        

    

        json_extract_string(
            r.payload,
            '$.criticality'
        )

    

 AS criticality,
        

    

        json_extract_string(
            r.payload,
            '$.status'
        )

    

 AS status
FROM "banklog"."raw"."records" r
LEFT JOIN "banklog"."raw"."loaded_runs" l ON r.run_id = l.run_id
WHERE r.entity = 'services' AND r.source_id = 'banking_simulated'
  );
