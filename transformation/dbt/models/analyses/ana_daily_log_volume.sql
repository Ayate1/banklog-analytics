-- Business question: On which UTC dates do log volumes peak, by source?
SELECT f.event_date, s.source_id, s.is_synthetic,
    SUM(f.event_count) AS total_events
FROM {{ ref('fct_log_events') }} f
JOIN {{ ref('dim_source') }} s ON f.source_key = s.source_key
GROUP BY f.event_date, s.source_id, s.is_synthetic
