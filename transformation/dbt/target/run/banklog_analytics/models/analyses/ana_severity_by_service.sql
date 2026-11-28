
  
  create view "banklog"."main_analytics"."ana_severity_by_service__dbt_tmp" as (
    -- Business question: Which simulated banking services have the highest severe-event rates?
-- Severe events are ERROR, SEVERE, FAILURE or FATAL (project convention).
WITH counts AS (
    SELECT d.service_key, d.service_id, d.service_name, d.application_name,
        SUM(f.event_count) AS total_events,
        SUM(CASE WHEN v.severity_name IN ('ERROR','SEVERE','FAILURE','FATAL')
            THEN f.event_count ELSE 0 END) AS severe_events
    FROM "banklog"."main_marts"."fct_log_events" f
    JOIN "banklog"."main_marts"."dim_source" s ON f.source_key = s.source_key
    JOIN "banklog"."main_marts"."dim_service" d ON f.service_key = d.service_key
    JOIN "banklog"."main_marts"."dim_severity" v ON f.severity_key = v.severity_key
    WHERE s.source_id = 'banking_simulated'
    GROUP BY d.service_key, d.service_id, d.service_name, d.application_name
)
SELECT *, 100.0 * severe_events / NULLIF(total_events, 0) AS severe_rate_pct
FROM counts
  );
