WITH members AS (
    SELECT DISTINCT source_id,
        {{ mart_member_kind('event_type', "TRUE") }} AS member_kind,
        {{ mart_member_value('event_type', "TRUE") }} AS member_value
    FROM {{ ref('int_log_events') }}
    UNION DISTINCT
    SELECT 'bgl', 'UNKNOWN', ''
    UNION DISTINCT SELECT 'banking_simulated', 'UNKNOWN', ''
)
SELECT {{ mart_key('event_type', 'source_id', 'member_value', 'member_kind') }} AS event_type_key,
    source_id, member_kind,
    CASE WHEN member_kind = 'VALUE' THEN member_value ELSE member_kind END AS event_type_name
FROM members
