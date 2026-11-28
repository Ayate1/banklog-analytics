
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  -- Every raw event is routed exactly once, assuming the separately tested identity contract.
WITH raw_counts AS (
    SELECT COUNT(*) AS n FROM "banklog"."raw"."records"
    WHERE entity IN ('bgl_logs','banking_logs')
), valid_counts AS (
    SELECT COUNT(*) AS n FROM "banklog"."main_curated"."int_log_events"
), reject_counts AS (
    SELECT COUNT(*) AS n FROM "banklog"."main_curated"."rejected_log_events"
)
SELECT raw_counts.n AS raw_n, valid_counts.n AS valid_n, reject_counts.n AS rejected_n
FROM raw_counts CROSS JOIN valid_counts CROSS JOIN reject_counts
WHERE raw_counts.n <> valid_counts.n + reject_counts.n
  
  
      
    ) dbt_internal_test