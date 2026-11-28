
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  -- Validate aggregate grains, positive counts and rate ranges.
SELECT 'ana_daily_log_volume_grain' AS check_name FROM "banklog"."main_analytics"."ana_daily_log_volume" GROUP BY event_date, source_id HAVING COUNT(*) <> 1
UNION ALL
SELECT 'ana_daily_log_volume_count' AS check_name FROM "banklog"."main_analytics"."ana_daily_log_volume" WHERE total_events IS NULL OR total_events <= 0
UNION ALL
SELECT 'ana_severity_by_service_grain' AS check_name FROM "banklog"."main_analytics"."ana_severity_by_service" GROUP BY service_key HAVING COUNT(*) <> 1
UNION ALL
SELECT 'ana_severity_by_service_count' AS check_name FROM "banklog"."main_analytics"."ana_severity_by_service" WHERE total_events IS NULL OR total_events <= 0
UNION ALL
SELECT 'ana_host_alerts_grain' AS check_name FROM "banklog"."main_analytics"."ana_host_alerts" GROUP BY host_key HAVING COUNT(*) <> 1
UNION ALL
SELECT 'ana_host_alerts_count' AS check_name FROM "banklog"."main_analytics"."ana_host_alerts" WHERE total_events IS NULL OR total_events <= 0
UNION ALL
SELECT 'ana_storage_by_component_grain' AS check_name FROM "banklog"."main_analytics"."ana_storage_by_component" GROUP BY component_key HAVING COUNT(*) <> 1
UNION ALL
SELECT 'ana_storage_by_component_count' AS check_name FROM "banklog"."main_analytics"."ana_storage_by_component" WHERE total_events IS NULL OR total_events <= 0
UNION ALL
SELECT 'ana_service_version_quality_grain' AS check_name FROM "banklog"."main_analytics"."ana_service_version_quality" GROUP BY service_key, service_version HAVING COUNT(*) <> 1
UNION ALL
SELECT 'ana_service_version_quality_count' AS check_name FROM "banklog"."main_analytics"."ana_service_version_quality" WHERE total_events IS NULL OR total_events <= 0
UNION ALL
SELECT 'ana_severity_by_service_rate' AS check_name FROM "banklog"."main_analytics"."ana_severity_by_service" WHERE severe_events IS NULL OR total_events IS NULL OR severe_events < 0 OR severe_events > total_events OR total_events > total_events OR (total_events > 0 AND (severe_rate_pct IS NULL OR severe_rate_pct < 0 OR severe_rate_pct > 100 OR ABS(severe_rate_pct - 100.0 * severe_events / NULLIF(total_events,0)) > 0.000001)) OR (total_events = 0 AND severe_rate_pct IS NOT NULL)
UNION ALL
SELECT 'ana_host_alerts_rate' AS check_name FROM "banklog"."main_analytics"."ana_host_alerts" WHERE alert_events IS NULL OR labelled_events IS NULL OR alert_events < 0 OR alert_events > labelled_events OR labelled_events > total_events OR (labelled_events > 0 AND (alert_rate_pct IS NULL OR alert_rate_pct < 0 OR alert_rate_pct > 100 OR ABS(alert_rate_pct - 100.0 * alert_events / NULLIF(labelled_events,0)) > 0.000001)) OR (labelled_events = 0 AND alert_rate_pct IS NOT NULL)
UNION ALL
SELECT 'ana_service_version_quality_rate' AS check_name FROM "banklog"."main_analytics"."ana_service_version_quality" WHERE error_events IS NULL OR total_events IS NULL OR error_events < 0 OR error_events > total_events OR total_events > total_events OR (total_events > 0 AND (error_rate_pct IS NULL OR error_rate_pct < 0 OR error_rate_pct > 100 OR ABS(error_rate_pct - 100.0 * error_events / NULLIF(total_events,0)) > 0.000001)) OR (total_events = 0 AND error_rate_pct IS NOT NULL)
UNION ALL
SELECT 'storage_ranges' AS check_name FROM "banklog"."main_analytics"."ana_storage_by_component" WHERE raw_bytes < 0 OR missing_size_events < 0 OR missing_size_events > total_events
  
  
      
    ) dbt_internal_test