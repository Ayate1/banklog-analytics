
    

    create  table
      "banklog"."main_marts"."dim_source__dbt_tmp"
  
    
    as (
      WITH sources AS (
    SELECT 'bgl' AS source_id, 'HPC' AS source_domain, FALSE AS is_synthetic
    UNION ALL
    SELECT 'banking_simulated', 'BANKING_SIMULATED', TRUE
)
SELECT MD5(CONCAT(
    
        CAST(LENGTH(COALESCE(CAST('source' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('source' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST('' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST('VALUE' AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST('VALUE' AS VARCHAR), ''), 
    
        CAST(LENGTH(COALESCE(CAST(source_id AS VARCHAR), '')) AS VARCHAR),
        ':', COALESCE(CAST(source_id AS VARCHAR), '')
    
    )) AS source_key, *
FROM sources
    );
    
  