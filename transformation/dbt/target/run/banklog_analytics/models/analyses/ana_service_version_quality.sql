
  
  create view "banklog"."main_analytics"."ana_service_version_quality__dbt_tmp" as (
    -- Business question: How do error rates vary across observed simulated service versions?
-- Errors here include ERROR and FATAL; this is descriptive, not causal.
-- The version is the one recorded by the event, not the latest snapshot version.
WITH counts AS (
    SELECT d.service_key, d.service_id, d.service_name,
        COALESCE(f.observed_service_version, 'UNKNOWN') AS service_version,
        SUM(f.event_count) AS total_events,
        SUM(CASE WHEN v.severity_name IN ('ERROR','FATAL')
            THEN f.event_count ELSE 0 END) AS error_events
    FROM "banklog"."main_marts"."fct_log_events" f
    JOIN "banklog"."main_marts"."dim_source" s ON f.source_key = s.source_key
    JOIN "banklog"."main_marts"."dim_service" d ON f.service_key = d.service_key
    JOIN "banklog"."main_marts"."dim_severity" v ON f.severity_key = v.severity_key
    WHERE s.source_id = 'banking_simulated'
    GROUP BY d.service_key, d.service_id, d.service_name,
        COALESCE(f.observed_service_version, 'UNKNOWN')
)
SELECT *, 100.0 * error_events / NULLIF(total_events, 0) AS error_rate_pct
FROM counts
  );
