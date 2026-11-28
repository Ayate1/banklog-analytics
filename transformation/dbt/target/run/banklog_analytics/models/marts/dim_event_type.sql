
    

    create  table
      "banklog"."main_marts"."dim_event_type__dbt_tmp"
  
    
    as (
      WITH members AS (
    SELECT DISTINCT source_id,
        CASE WHEN NOT (TRUE) THEN 'NOT_APPLICABLE'
         WHEN event_type IS NULL OR TRIM(event_type) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS member_kind,
        CASE WHEN (TRUE) AND event_type IS NOT NULL
              AND TRIM(event_type) <> '' THEN event_type
         ELSE '' END AS member_value
    FROM "banklog"."main_curated"."int_log_events"
    UNION
    SELECT 'bgl', 'UNKNOWN', ''
    UNION SELECT 'banking_simulated', 'UNKNOWN', ''
)
SELECT MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('event_type' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('event_type' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(source_id AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(source_id AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(member_kind AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(member_kind AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(member_value AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(member_value AS VARCHAR), '')
    
    )) AS event_type_key,
    source_id, member_kind,
    CASE WHEN member_kind = 'VALUE' THEN member_value ELSE member_kind END AS event_type_name
FROM members
    );
    
  