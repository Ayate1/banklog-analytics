-- Raw event IDs must exist and be globally unique across the two sources.
WITH ids AS (
    SELECT 

    

        json_extract_string(
            payload,
            '$.event_id'
        )

    

 AS event_id
    FROM "banklog"."raw"."records"
    WHERE entity IN ('bgl_logs','banking_logs')
)
SELECT event_id, COUNT(*) AS row_count
FROM ids
GROUP BY event_id
HAVING event_id IS NULL OR TRIM(event_id) = '' OR COUNT(*) > 1