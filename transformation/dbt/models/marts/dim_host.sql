WITH catalog_ranked AS (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY source_id, host_id ORDER BY run_sequence DESC
    ) AS row_num
    FROM {{ ref('stg_hosts') }}
), catalog AS (
    SELECT * FROM catalog_ranked WHERE row_num = 1
), members AS (
    SELECT DISTINCT source_id,
        {{ mart_member_kind('host_id') }} AS member_kind,
        {{ mart_member_value('host_id') }} AS member_value
    FROM {{ ref('int_log_events') }}
    UNION DISTINCT
    SELECT source_id, 'VALUE', host_id FROM catalog
    WHERE host_id IS NOT NULL AND TRIM(host_id) <> ''
    UNION DISTINCT SELECT 'bgl', 'UNKNOWN', ''
    UNION DISTINCT SELECT 'banking_simulated', 'UNKNOWN', ''
)
SELECT {{ mart_key('host', 'm.source_id', 'm.member_value', 'm.member_kind') }} AS host_key,
    m.source_id, m.member_kind,
    CASE WHEN m.member_kind = 'VALUE' THEN m.member_value END AS host_id,
    CASE WHEN m.member_kind <> 'VALUE' THEN m.member_kind
         WHEN m.source_id = 'bgl' THEN m.member_value
         ELSE COALESCE(c.hostname, m.member_value) END AS hostname
FROM members m
LEFT JOIN catalog c ON m.source_id = c.source_id AND m.member_kind = 'VALUE'
    AND m.member_value = c.host_id
