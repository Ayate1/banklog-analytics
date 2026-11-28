
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  WITH duplicate_keys AS (
    
    SELECT 'applications' AS entity, run_id, application_id AS business_id, COUNT(*) AS n
    FROM "banklog"."main_curated"."stg_applications"
    GROUP BY run_id, application_id
    HAVING application_id IS NULL OR TRIM(application_id) = '' OR COUNT(*) > 1
     UNION ALL 
    
    SELECT 'hosts' AS entity, run_id, host_id AS business_id, COUNT(*) AS n
    FROM "banklog"."main_curated"."stg_hosts"
    GROUP BY run_id, host_id
    HAVING host_id IS NULL OR TRIM(host_id) = '' OR COUNT(*) > 1
     UNION ALL 
    
    SELECT 'services' AS entity, run_id, service_id AS business_id, COUNT(*) AS n
    FROM "banklog"."main_curated"."stg_services"
    GROUP BY run_id, service_id
    HAVING service_id IS NULL OR TRIM(service_id) = '' OR COUNT(*) > 1
    
    
)
SELECT * FROM duplicate_keys
  
  
      
    ) dbt_internal_test