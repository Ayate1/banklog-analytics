
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  -- Exactly one active version per service; positive and nonoverlapping intervals.
WITH ordered AS (
    SELECT service_id, dbt_scd_id, dbt_valid_from, dbt_valid_to,
        LEAD(dbt_valid_from) OVER (
            PARTITION BY service_id ORDER BY dbt_valid_from, dbt_scd_id
        ) AS next_valid_from,
        SUM(CASE WHEN dbt_valid_to IS NULL THEN 1 ELSE 0 END)
            OVER (PARTITION BY service_id) AS active_count
    FROM "banklog"."main_snapshots"."snap_services"
)
SELECT * FROM ordered
WHERE active_count <> 1
   OR dbt_valid_from IS NULL
   OR (dbt_valid_to IS NOT NULL AND dbt_valid_to <= dbt_valid_from)
   OR (next_valid_from IS NOT NULL AND
       (dbt_valid_to IS NULL OR dbt_valid_to > next_valid_from))
  
  
      
    ) dbt_internal_test