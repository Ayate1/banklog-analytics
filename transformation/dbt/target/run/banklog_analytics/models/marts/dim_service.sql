
    

    create  table
      "banklog"."main_marts"."dim_service__dbt_tmp"
  
    
    as (
      -- Stable service identity (Type 1 descriptors); SCD2 is a separate snapshot.
WITH applications_ranked AS (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY source_id, application_id ORDER BY run_sequence DESC
    ) AS row_num
    FROM "banklog"."main_curated"."stg_applications"
), applications AS (
    SELECT * FROM applications_ranked WHERE row_num = 1
), catalog AS (
    SELECT * FROM "banklog"."main_curated"."int_services_current"
), members AS (
    SELECT DISTINCT source_id,
        CASE WHEN NOT (source_id = 'banking_simulated') THEN 'NOT_APPLICABLE'
         WHEN service_id IS NULL OR TRIM(service_id) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END AS member_kind,
        CASE WHEN (source_id = 'banking_simulated') AND service_id IS NOT NULL
              AND TRIM(service_id) <> '' THEN service_id
         ELSE '' END AS member_value
    FROM "banklog"."main_curated"."int_log_events"
    UNION
    SELECT source_id, 'VALUE', service_id FROM catalog
    WHERE service_id IS NOT NULL AND TRIM(service_id) <> ''
    UNION SELECT 'bgl', 'NOT_APPLICABLE', ''
    UNION SELECT 'banking_simulated', 'UNKNOWN', ''
)
SELECT MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('service' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('service' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(m.source_id AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(m.source_id AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(m.member_kind AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(m.member_kind AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(m.member_value AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(m.member_value AS VARCHAR), '')
    
    )) AS service_key,
    m.source_id, m.member_kind,
    CASE WHEN m.member_kind = 'VALUE' THEN m.member_value END AS service_id,
    CASE WHEN m.member_kind <> 'VALUE' THEN m.member_kind
         ELSE COALESCE(c.service_name, m.member_value) END AS service_name,
    c.application_id, a.application_name
FROM members m
LEFT JOIN catalog c ON m.source_id = c.source_id AND m.member_kind = 'VALUE'
    AND m.member_value = c.service_id
LEFT JOIN applications a ON c.source_id = a.source_id AND c.application_id = a.application_id
    );
    
  