
  
  create view "banklog"."main_curated"."stg_applications__dbt_tmp" as (
    -- Preserve every collected catalog state. A current-state view is separate.
SELECT r.run_id, r.ingested_at, r.source_id, l.run_sequence,
        

    

        json_extract_string(
            r.payload,
            '$.application_id'
        )

    

 AS application_id,
        

    

        json_extract_string(
            r.payload,
            '$.application_name'
        )

    

 AS application_name
FROM "banklog"."raw"."records" r
LEFT JOIN "banklog"."raw"."loaded_runs" l ON r.run_id = l.run_id
WHERE r.entity = 'applications' AND r.source_id = 'banking_simulated'
  );
