-- Business question: Which BGL components generate the largest original log byte volume?
-- Bytes cover valid events only and include the original line ending.
-- This is not compressed storage, warehouse storage or billed query bytes.
SELECT c.component_key, c.component_name, c.member_kind,
    SUM(f.event_count) AS total_events,
    SUM(f.raw_line_size_bytes) AS raw_bytes,
    SUM(CASE WHEN f.raw_line_size_bytes IS NULL THEN f.event_count ELSE 0 END) AS missing_size_events,
    SUM(f.raw_line_size_bytes) / 1048576.0 AS raw_mib,
    AVG(f.raw_line_size_bytes) AS avg_raw_bytes
FROM {{ ref('fct_log_events') }} f
JOIN {{ ref('dim_source') }} s ON f.source_key = s.source_key
JOIN {{ ref('dim_component') }} c ON f.component_key = c.component_key
WHERE s.source_id = 'bgl'
GROUP BY c.component_key, c.component_name, c.member_kind
