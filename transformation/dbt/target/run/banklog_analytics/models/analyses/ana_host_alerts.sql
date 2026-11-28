
  
  create view "banklog"."main_analytics"."ana_host_alerts__dbt_tmp" as (
    -- Business question: Which BGL nodes generate the most source-labelled alerts?
WITH counts AS (
    SELECT h.host_key, h.host_id, h.hostname,
        SUM(f.event_count) AS total_events,
        SUM(CASE WHEN f.is_alert THEN f.event_count ELSE 0 END) AS alert_events,
        SUM(CASE WHEN f.is_alert IS NOT NULL THEN f.event_count ELSE 0 END) AS labelled_events
    FROM "banklog"."main_marts"."fct_log_events" f
    JOIN "banklog"."main_marts"."dim_source" s ON f.source_key = s.source_key
    JOIN "banklog"."main_marts"."dim_host" h ON f.host_key = h.host_key
    WHERE s.source_id = 'bgl'
    GROUP BY h.host_key, h.host_id, h.hostname
)
SELECT *, 100.0 * alert_events / NULLIF(labelled_events, 0) AS alert_rate_pct
FROM counts
  );
