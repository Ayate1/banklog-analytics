
    

    create  table
      "banklog"."main_marts"."dim_date__dbt_tmp"
  
    
    as (
      -- Grain: one UTC calendar date observed in valid events (not a dense calendar).
WITH dates AS (
    SELECT DISTINCT event_date AS calendar_date
    FROM "banklog"."main_curated"."int_log_events"
)
SELECT CAST(EXTRACT(YEAR FROM calendar_date) * 10000
       + EXTRACT(MONTH FROM calendar_date) * 100
       + EXTRACT(DAY FROM calendar_date) AS BIGINT) AS date_key,
    calendar_date,
    EXTRACT(YEAR FROM calendar_date) AS year,
    EXTRACT(QUARTER FROM calendar_date) AS quarter,
    EXTRACT(MONTH FROM calendar_date) AS month,
    EXTRACT(DAY FROM calendar_date) AS day,
    
        EXTRACT(ISODOW FROM calendar_date)
     AS day_of_week
FROM dates
    );
    
  