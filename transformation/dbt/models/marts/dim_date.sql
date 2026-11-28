-- Grain: one UTC calendar date observed in valid events (not a dense calendar).
WITH dates AS (
    SELECT DISTINCT event_date AS calendar_date
    FROM {{ ref('int_log_events') }}
)
SELECT {{ mart_date_key('calendar_date') }} AS date_key,
    calendar_date,
    EXTRACT(YEAR FROM calendar_date) AS year,
    EXTRACT(QUARTER FROM calendar_date) AS quarter,
    EXTRACT(MONTH FROM calendar_date) AS month,
    EXTRACT(DAY FROM calendar_date) AS day,
    {% if target.type == 'duckdb' %}
        EXTRACT(ISODOW FROM calendar_date)
    {% else %}
        MOD(EXTRACT(DAYOFWEEK FROM calendar_date) + 5, 7) + 1
    {% endif %} AS day_of_week
FROM dates
