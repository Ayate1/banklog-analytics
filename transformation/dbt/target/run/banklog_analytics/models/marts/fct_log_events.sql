
        
            delete from "banklog"."main_marts"."fct_log_events"
            where (
                event_id) in (
                select (event_id)
                from "fct_log_events__dbt_tmp20261128162516690494"
            );

        
    

    insert into "banklog"."main_marts"."fct_log_events" ("event_id", "date_key", "source_key", "severity_key", "host_key", "service_key", "component_key", "event_type_key", "event_timestamp", "event_date", "event_count", "raw_line_size_bytes", "message_size_bytes", "is_alert", "observed_service_version", "run_id", "dataset_version", "ingested_at", "source_offset", "source_index")
    (
        select "event_id", "date_key", "source_key", "severity_key", "host_key", "service_key", "component_key", "event_type_key", "event_timestamp", "event_date", "event_count", "raw_line_size_bytes", "message_size_bytes", "is_alert", "observed_service_version", "run_id", "dataset_version", "ingested_at", "source_offset", "source_index"
        from "fct_log_events__dbt_tmp20261128162516690494"
    )
  