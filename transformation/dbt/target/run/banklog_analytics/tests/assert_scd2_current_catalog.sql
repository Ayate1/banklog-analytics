
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  -- Current snapshot rows must match the current complete catalog.
WITH active AS (
    SELECT * FROM "banklog"."main_snapshots"."snap_services" WHERE dbt_valid_to IS NULL
), catalog AS (
    SELECT * FROM "banklog"."main_curated"."int_services_current"
)
SELECT COALESCE(a.service_id, c.service_id) AS service_id
FROM active a FULL OUTER JOIN catalog c ON a.service_id = c.service_id
WHERE a.service_id IS NULL OR c.service_id IS NULL
   OR a.service_name IS DISTINCT FROM c.service_name
   OR a.application_id IS DISTINCT FROM c.application_id
   OR a.host_id IS DISTINCT FROM c.host_id
   OR a.service_version IS DISTINCT FROM c.service_version
   OR a.criticality IS DISTINCT FROM c.criticality
   OR a.status IS DISTINCT FROM c.status
  
  
      
    ) dbt_internal_test