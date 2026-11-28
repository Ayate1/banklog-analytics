

-- Immutable events: only insert identities not already present.
-- Full refresh is required to apply corrections to previously loaded events.
-- Grain: one valid source event, identified by event_id.
-- Left joins retain unexpected unmatched events, so not_null tests expose them.
WITH keyed AS (
    SELECT e.*,
        CAST(EXTRACT(YEAR FROM event_date) * 10000
       + EXTRACT(MONTH FROM event_date) * 100
       + EXTRACT(DAY FROM event_date) AS BIGINT) AS date_key,
        MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('source' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('source' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST('' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST('VALUE' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('VALUE' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(source_id AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(source_id AS VARCHAR), '')
    
    )) AS source_key,
        MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('severity' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('severity' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST('' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST('VALUE' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('VALUE' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(severity AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(severity AS VARCHAR), '')
    
    )) AS severity_key,
        MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('host' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('host' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(source_id AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(source_id AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(CASE WHEN NOT (TRUE) THEN 'NOT_APPLICABLE'
         WHEN host_id IS NULL OR TRIM(host_id) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(CASE WHEN NOT (TRUE) THEN 'NOT_APPLICABLE'
         WHEN host_id IS NULL OR TRIM(host_id) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(CASE WHEN (TRUE) AND host_id IS NOT NULL
              AND TRIM(host_id) <> '' THEN host_id
         ELSE '' END AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(CASE WHEN (TRUE) AND host_id IS NOT NULL
              AND TRIM(host_id) <> '' THEN host_id
         ELSE '' END AS VARCHAR), '')
    
    )) AS host_key,
        MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('service' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('service' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(source_id AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(source_id AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(CASE WHEN NOT (source_id = 'banking_simulated') THEN 'NOT_APPLICABLE'
         WHEN service_id IS NULL OR TRIM(service_id) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(CASE WHEN NOT (source_id = 'banking_simulated') THEN 'NOT_APPLICABLE'
         WHEN service_id IS NULL OR TRIM(service_id) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(CASE WHEN (source_id = 'banking_simulated') AND service_id IS NOT NULL
              AND TRIM(service_id) <> '' THEN service_id
         ELSE '' END AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(CASE WHEN (source_id = 'banking_simulated') AND service_id IS NOT NULL
              AND TRIM(service_id) <> '' THEN service_id
         ELSE '' END AS VARCHAR), '')
    
    )) AS service_key,
        MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('component' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('component' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(source_id AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(source_id AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(CASE WHEN NOT (source_id = 'bgl') THEN 'NOT_APPLICABLE'
         WHEN component_name IS NULL OR TRIM(component_name) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(CASE WHEN NOT (source_id = 'bgl') THEN 'NOT_APPLICABLE'
         WHEN component_name IS NULL OR TRIM(component_name) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(CASE WHEN (source_id = 'bgl') AND component_name IS NOT NULL
              AND TRIM(component_name) <> '' THEN component_name
         ELSE '' END AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(CASE WHEN (source_id = 'bgl') AND component_name IS NOT NULL
              AND TRIM(component_name) <> '' THEN component_name
         ELSE '' END AS VARCHAR), '')
    
    )) AS component_key,
        MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('event_type' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('event_type' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(source_id AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(source_id AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(CASE WHEN NOT (TRUE) THEN 'NOT_APPLICABLE'
         WHEN event_type IS NULL OR TRIM(event_type) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(CASE WHEN NOT (TRUE) THEN 'NOT_APPLICABLE'
         WHEN event_type IS NULL OR TRIM(event_type) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(CASE WHEN (TRUE) AND event_type IS NOT NULL
              AND TRIM(event_type) <> '' THEN event_type
         ELSE '' END AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(CASE WHEN (TRUE) AND event_type IS NOT NULL
              AND TRIM(event_type) <> '' THEN event_type
         ELSE '' END AS VARCHAR), '')
    
    )) AS event_type_key
    FROM "banklog"."main_curated"."int_log_events" e
    
    WHERE NOT EXISTS (
        SELECT 1 FROM "banklog"."main_marts"."fct_log_events" existing
        WHERE existing.event_id = e.event_id
    )
    
)
SELECT e.event_id,
    d_date.date_key,
    d_source.source_key,
    d_severity.severity_key,
    d_host.host_key,
    d_service.service_key,
    d_component.component_key,
    d_event_type.event_type_key,
    e.event_timestamp, e.event_date, e.event_count,
    e.raw_line_size_bytes, e.message_size_bytes, e.is_alert,
    e.observed_service_version, e.run_id, e.dataset_version, e.ingested_at,
    e.source_offset, e.source_index
FROM keyed e
LEFT JOIN "banklog"."main_marts"."dim_date" d_date ON e.date_key = d_date.date_key
LEFT JOIN "banklog"."main_marts"."dim_source" d_source ON e.source_key = d_source.source_key
LEFT JOIN "banklog"."main_marts"."dim_severity" d_severity ON e.severity_key = d_severity.severity_key
LEFT JOIN "banklog"."main_marts"."dim_host" d_host ON e.host_key = d_host.host_key
LEFT JOIN "banklog"."main_marts"."dim_service" d_service ON e.service_key = d_service.service_key
LEFT JOIN "banklog"."main_marts"."dim_component" d_component ON e.component_key = d_component.component_key
LEFT JOIN "banklog"."main_marts"."dim_event_type" d_event_type ON e.event_type_key = d_event_type.event_type_key