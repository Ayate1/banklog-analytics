
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  -- Synthetic events must match an actually collected service version and its associations.
-- Do not use the current version for historical event validation.
SELECT e.event_id, e.service_id, e.observed_service_version
FROM "banklog"."main_curated"."int_log_events" e
WHERE e.source_id = 'banking_simulated'
  AND NOT EXISTS (
    SELECT 1 FROM "banklog"."main_curated"."stg_services" s
    WHERE s.source_id = e.source_id AND s.service_id = e.service_id
      AND s.service_version = e.observed_service_version
      AND s.host_id = e.host_id AND s.application_id = e.application_id
  )
  
  
      
    ) dbt_internal_test