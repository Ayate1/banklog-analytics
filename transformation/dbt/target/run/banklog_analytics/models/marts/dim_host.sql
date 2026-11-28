
    

    create  table
      "banklog"."main_marts"."dim_host__dbt_tmp"
  
    
    as (
      WITH catalog_ranked AS (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY source_id, host_id ORDER BY run_sequence DESC
    ) AS row_num
    FROM "banklog"."main_curated"."stg_hosts"
), catalog AS (
    SELECT * FROM catalog_ranked WHERE row_num = 1
), members AS (
    SELECT DISTINCT source_id,
        CASE WHEN NOT (TRUE) THEN 'NOT_APPLICABLE'
         WHEN host_id IS NULL OR TRIM(host_id) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS member_kind,
        CASE WHEN (TRUE) AND host_id IS NOT NULL
              AND TRIM(host_id) <> '' THEN host_id
         ELSE '' END AS member_value
    FROM "banklog"."main_curated"."int_log_events"
    UNION
    SELECT source_id, 'VALUE', host_id FROM catalog
    WHERE host_id IS NOT NULL AND TRIM(host_id) <> ''
    UNION SELECT 'bgl', 'UNKNOWN', ''
    UNION SELECT 'banking_simulated', 'UNKNOWN', ''
)
SELECT MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('host' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('host' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(m.source_id AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(m.source_id AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(m.member_kind AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(m.member_kind AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(m.member_value AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(m.member_value AS VARCHAR), '')
    
    )) AS host_key,
    m.source_id, m.member_kind,
    CASE WHEN m.member_kind = 'VALUE' THEN m.member_value END AS host_id,
    CASE WHEN m.member_kind <> 'VALUE' THEN m.member_kind
         WHEN m.source_id = 'bgl' THEN m.member_value
         ELSE COALESCE(c.hostname, m.member_value) END AS hostname
FROM members m
LEFT JOIN catalog c ON m.source_id = c.source_id AND m.member_kind = 'VALUE'
    AND m.member_value = c.host_id
    );
    
  