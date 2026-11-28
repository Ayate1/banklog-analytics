
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  SELECT event_id FROM "banklog"."main_curated"."int_log_events"
WHERE event_count <> 1 OR raw_line_size_bytes < 0 OR message_size_bytes < 0
    OR source_offset < 0 OR source_index < 0
  
  
      
    ) dbt_internal_test