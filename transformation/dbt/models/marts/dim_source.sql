WITH sources AS (
    SELECT 'bgl' AS source_id, 'HPC' AS source_domain, FALSE AS is_synthetic
    UNION ALL
    SELECT 'banking_simulated', 'BANKING_SIMULATED', TRUE
)
SELECT {{ mart_key('source', "''", 'source_id') }} AS source_key, *
FROM sources
