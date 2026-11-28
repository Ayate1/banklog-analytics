
    

    create  table
      "banklog"."main_marts"."dim_component__dbt_tmp"
  
    
    as (
      WITH members AS (
    SELECT DISTINCT source_id,
        CASE WHEN NOT (source_id = 'bgl') THEN 'NOT_APPLICABLE'
         WHEN component_name IS NULL OR TRIM(component_name) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS member_kind,
        CASE WHEN (source_id = 'bgl') AND component_name IS NOT NULL
              AND TRIM(component_name) <> '' THEN component_name
         ELSE '' END AS member_value
    FROM "banklog"."main_curated"."int_log_events"
    UNION
    SELECT 'bgl', 'UNKNOWN', ''
    UNION SELECT 'banking_simulated', 'NOT_APPLICABLE', ''
)
SELECT MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('component' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('component' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(source_id AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(source_id AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(member_kind AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(member_kind AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(member_value AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(member_value AS VARCHAR), '')
    
    )) AS component_key,
    source_id, member_kind,
    CASE WHEN member_kind = 'VALUE' THEN member_value ELSE member_kind END AS component_name
FROM members
    );
    
  