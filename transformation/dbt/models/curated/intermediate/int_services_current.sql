-- Latest complete service catalog at an optional run cutoff for SCD2 replay.
WITH eligible AS (
    SELECT * FROM {{ ref('stg_services') }}
    {% if var('catalog_as_of_run', none) is not none %}
    WHERE run_sequence <= {{ var('catalog_as_of_run') | int }}
    {% endif %}
)
SELECT * FROM eligible
WHERE run_sequence = (SELECT MAX(run_sequence) FROM eligible)
