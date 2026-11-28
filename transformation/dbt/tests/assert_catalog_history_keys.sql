WITH duplicate_keys AS (
    {% for entity, key in [('applications','application_id'),('hosts','host_id'),('services','service_id')] %}
    SELECT '{{ entity }}' AS entity, run_id, {{ key }} AS business_id, COUNT(*) AS n
    FROM {{ ref('stg_' ~ entity) }}
    GROUP BY run_id, {{ key }}
    HAVING {{ key }} IS NULL OR TRIM({{ key }}) = '' OR COUNT(*) > 1
    {% if not loop.last %} UNION ALL {% endif %}
    {% endfor %}
)
SELECT * FROM duplicate_keys
