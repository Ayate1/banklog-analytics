SELECT v.event_id FROM {{ ref('int_log_events') }} v
JOIN {{ ref('rejected_log_events') }} r ON v.event_id = r.event_id
