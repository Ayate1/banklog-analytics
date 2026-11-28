
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  -- Non-applicable measures must remain NULL rather than fabricated zeros or false flags.
SELECT f.event_id, s.source_id
FROM "banklog"."main_marts"."fct_log_events" f
JOIN "banklog"."main_marts"."dim_source" s ON f.source_key = s.source_key
JOIN "banklog"."main_marts"."dim_service" svc ON f.service_key = svc.service_key
JOIN "banklog"."main_marts"."dim_component" c ON f.component_key = c.component_key
JOIN "banklog"."main_marts"."dim_host" h ON f.host_key = h.host_key
JOIN "banklog"."main_marts"."dim_event_type" t ON f.event_type_key = t.event_type_key
WHERE f.event_count IS DISTINCT FROM 1
   OR f.raw_line_size_bytes < 0 OR f.message_size_bytes < 0
   OR f.event_date IS DISTINCT FROM CAST(timezone('UTC', f.event_timestamp) AS DATE)
   OR s.source_id IS DISTINCT FROM svc.source_id
   OR s.source_id IS DISTINCT FROM c.source_id
   OR s.source_id IS DISTINCT FROM h.source_id
   OR s.source_id IS DISTINCT FROM t.source_id
   OR (s.source_id = 'bgl' AND (
       svc.member_kind <> 'NOT_APPLICABLE' OR f.observed_service_version IS NOT NULL
       OR c.member_kind = 'NOT_APPLICABLE'))
   OR (s.source_id = 'banking_simulated' AND (
       c.member_kind <> 'NOT_APPLICABLE' OR svc.member_kind = 'NOT_APPLICABLE'
       OR f.raw_line_size_bytes IS NOT NULL OR f.is_alert IS NOT NULL))
  
  
      
    ) dbt_internal_test