-- Stable service identity (Type 1 descriptors); SCD2 is a separate snapshot.
WITH applications_ranked AS (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY source_id, application_id ORDER BY run_sequence DESC
    ) AS row_num
    FROM {{ ref('stg_applications') }}
), applications AS (
    SELECT * FROM applications_ranked WHERE row_num = 1
), catalog AS (
    SELECT * FROM {{ ref('int_services_current') }}
), members AS (
    SELECT DISTINCT source_id,
        {{ mart_member_kind('service_id', "source_id = 'banking_simulated'") }} AS member_kind,
        {{ mart_member_value('service_id', "source_id = 'banking_simulated'") }} AS member_value
    FROM {{ ref('int_log_events') }}
    UNION DISTINCT
    SELECT source_id, 'VALUE', service_id FROM catalog
    WHERE service_id IS NOT NULL AND TRIM(service_id) <> ''
    UNION DISTINCT SELECT 'bgl', 'NOT_APPLICABLE', ''
    UNION DISTINCT SELECT 'banking_simulated', 'UNKNOWN', ''
)
SELECT {{ mart_key('service', 'm.source_id', 'm.member_value', 'm.member_kind') }} AS service_key,
    m.source_id, m.member_kind,
    CASE WHEN m.member_kind = 'VALUE' THEN m.member_value END AS service_id,
    CASE WHEN m.member_kind <> 'VALUE' THEN m.member_kind
         ELSE COALESCE(c.service_name, m.member_value) END AS service_name,
    c.application_id, a.application_name
FROM members m
LEFT JOIN catalog c ON m.source_id = c.source_id AND m.member_kind = 'VALUE'
    AND m.member_value = c.service_id
LEFT JOIN applications a ON c.source_id = a.source_id AND c.application_id = a.application_id
