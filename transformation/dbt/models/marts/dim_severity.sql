WITH levels AS (
    SELECT 'INFO' AS severity_name, 1 AS severity_rank
    UNION ALL SELECT 'WARNING', 2
    UNION ALL SELECT 'ERROR', 3
    UNION ALL SELECT 'SEVERE', 4
    UNION ALL SELECT 'FAILURE', 5
    UNION ALL SELECT 'FATAL', 6
    UNION ALL SELECT 'UNKNOWN', NULL
)
SELECT {{ mart_key('severity', "''", 'severity_name') }} AS severity_key, *
FROM levels
