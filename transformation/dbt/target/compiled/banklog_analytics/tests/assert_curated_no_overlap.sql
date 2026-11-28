SELECT v.event_id FROM "banklog"."main_curated"."int_log_events" v
JOIN "banklog"."main_curated"."rejected_log_events" r ON v.event_id = r.event_id