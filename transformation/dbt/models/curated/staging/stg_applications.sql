-- Preserve every collected catalog state. A current-state view is separate.
SELECT r.run_id, r.ingested_at, r.source_id, l.run_sequence,
        {{ extract_json('r.payload', '$.application_id') }} AS application_id,
        {{ extract_json('r.payload', '$.application_name') }} AS application_name
FROM {{ source('banklog_raw','records') }} r
LEFT JOIN {{ source('banklog_raw','loaded_runs') }} l ON r.run_id = l.run_id
WHERE r.entity = 'applications' AND r.source_id = 'banking_simulated'
