
    

    create  table
      "banklog"."main_marts"."dim_severity__dbt_tmp"
  
    
    as (
      WITH levels AS (
    SELECT 'INFO' AS severity_name, 1 AS severity_rank
    UNION ALL SELECT 'WARNING', 2
    UNION ALL SELECT 'ERROR', 3
    UNION ALL SELECT 'SEVERE', 4
    UNION ALL SELECT 'FAILURE', 5
    UNION ALL SELECT 'FATAL', 6
    UNION ALL SELECT 'UNKNOWN', NULL
)
SELECT MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('severity' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('severity' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST('' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST('VALUE' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('VALUE' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(severity_name AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(severity_name AS VARCHAR), '')
    
    )) AS severity_key, *
FROM levels
    );
    
  