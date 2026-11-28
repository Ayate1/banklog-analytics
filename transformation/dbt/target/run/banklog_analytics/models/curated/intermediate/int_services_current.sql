
  
  create view "banklog"."main_curated"."int_services_current__dbt_tmp" as (
    -- Latest complete service catalog at an optional run cutoff for SCD2 replay.
WITH eligible AS (
    SELECT * FROM "banklog"."main_curated"."stg_services"
    
)
SELECT * FROM eligible
WHERE run_sequence = (SELECT MAX(run_sequence) FROM eligible)
  );
