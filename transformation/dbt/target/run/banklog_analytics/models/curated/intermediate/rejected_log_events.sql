
  
  create view "banklog"."main_curated"."rejected_log_events__dbt_tmp" as (
    -- Keep the original payload and the primary rejection reason for audit.
SELECT event_id, source_id, dataset_version, run_id, ingested_at,
    source_offset, source_index, format_type, parse_error, payload
FROM "banklog"."main_curated"."int_event_candidates"
WHERE parse_error IS NOT NULL
  );
