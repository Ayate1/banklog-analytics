
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  -- Every valid event must be represented exactly once in the fact, and vice versa.
WITH expected AS (
    SELECT event_id, COUNT(*) AS n FROM "banklog"."main_curated"."int_log_events" GROUP BY event_id
), actual AS (
    SELECT event_id, COUNT(*) AS n FROM "banklog"."main_marts"."fct_log_events" GROUP BY event_id
)
SELECT COALESCE(e.event_id, a.event_id) AS event_id, e.n AS expected_count, a.n AS actual_count
FROM expected e FULL OUTER JOIN actual a ON e.event_id = a.event_id
WHERE e.n IS DISTINCT FROM 1 OR a.n IS DISTINCT FROM 1
  
  
      
    ) dbt_internal_test