
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  -- Any returned row indicates a mismatch between the marts and analytic views.
WITH baseline AS (
    SELECT s.source_id, SUM(f.event_count) AS total_events,
        SUM(CASE WHEN f.is_alert THEN f.event_count ELSE 0 END) AS alerts,
        SUM(f.raw_line_size_bytes) AS raw_bytes
    FROM "banklog"."main_marts"."fct_log_events" f
    JOIN "banklog"."main_marts"."dim_source" s ON f.source_key = s.source_key
    GROUP BY s.source_id
), expected AS (
    SELECT 'daily_bgl' AS check_name, COALESCE(SUM(CASE WHEN source_id='bgl' THEN total_events END),0) AS expected_value FROM baseline
    UNION ALL SELECT 'daily_banking', COALESCE(SUM(CASE WHEN source_id='banking_simulated' THEN total_events END),0) FROM baseline
    UNION ALL SELECT 'services', COALESCE(SUM(CASE WHEN source_id='banking_simulated' THEN total_events END),0) FROM baseline
    UNION ALL SELECT 'versions', COALESCE(SUM(CASE WHEN source_id='banking_simulated' THEN total_events END),0) FROM baseline
    UNION ALL SELECT 'hosts', COALESCE(SUM(CASE WHEN source_id='bgl' THEN total_events END),0) FROM baseline
    UNION ALL SELECT 'storage_events', COALESCE(SUM(CASE WHEN source_id='bgl' THEN total_events END),0) FROM baseline
    UNION ALL SELECT 'alerts', COALESCE(SUM(CASE WHEN source_id='bgl' THEN alerts END),0) FROM baseline
    UNION ALL SELECT 'raw_bytes', COALESCE(SUM(CASE WHEN source_id='bgl' THEN raw_bytes END),0) FROM baseline
), observed AS (
    SELECT 'daily_bgl' AS check_name, COALESCE(SUM(total_events),0) AS observed_value FROM "banklog"."main_analytics"."ana_daily_log_volume" WHERE source_id='bgl'
    UNION ALL SELECT 'daily_banking', COALESCE(SUM(total_events),0) FROM "banklog"."main_analytics"."ana_daily_log_volume" WHERE source_id='banking_simulated'
    UNION ALL SELECT 'services', COALESCE(SUM(total_events),0) FROM "banklog"."main_analytics"."ana_severity_by_service"
    UNION ALL SELECT 'versions', COALESCE(SUM(total_events),0) FROM "banklog"."main_analytics"."ana_service_version_quality"
    UNION ALL SELECT 'hosts', COALESCE(SUM(total_events),0) FROM "banklog"."main_analytics"."ana_host_alerts"
    UNION ALL SELECT 'storage_events', COALESCE(SUM(total_events),0) FROM "banklog"."main_analytics"."ana_storage_by_component"
    UNION ALL SELECT 'alerts', COALESCE(SUM(alert_events),0) FROM "banklog"."main_analytics"."ana_host_alerts"
    UNION ALL SELECT 'raw_bytes', COALESCE(SUM(raw_bytes),0) FROM "banklog"."main_analytics"."ana_storage_by_component"
)
SELECT e.check_name, e.expected_value, o.observed_value
FROM expected e JOIN observed o ON e.check_name=o.check_name
WHERE e.expected_value <> o.observed_value
  
  
      
    ) dbt_internal_test