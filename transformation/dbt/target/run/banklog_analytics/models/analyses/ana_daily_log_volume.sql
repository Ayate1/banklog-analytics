
  
  create view "banklog"."main_analytics"."ana_daily_log_volume__dbt_tmp" as (
    -- Business question: On which UTC dates do log volumes peak, by source?
SELECT f.event_date, s.source_id, s.is_synthetic,
    SUM(f.event_count) AS total_events
FROM "banklog"."main_marts"."fct_log_events" f
JOIN "banklog"."main_marts"."dim_source" s ON f.source_key = s.source_key
GROUP BY f.event_date, s.source_id, s.is_synthetic
  );
