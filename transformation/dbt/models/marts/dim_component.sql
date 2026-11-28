WITH members AS (
    SELECT DISTINCT source_id,
        {{ mart_member_kind('component_name', "source_id = 'bgl'") }} AS member_kind,
        {{ mart_member_value('component_name', "source_id = 'bgl'") }} AS member_value
    FROM {{ ref('int_log_events') }}
    UNION DISTINCT
    SELECT 'bgl', 'UNKNOWN', ''
    UNION DISTINCT SELECT 'banking_simulated', 'NOT_APPLICABLE', ''
)
SELECT {{ mart_key('component', 'source_id', 'member_value', 'member_kind') }} AS component_key,
    source_id, member_kind,
    CASE WHEN member_kind = 'VALUE' THEN member_value ELSE member_kind END AS component_name
FROM members
