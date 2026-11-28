-- Preserve every collected catalog state. A current-state view is separate.
SELECT r.run_id, r.ingested_at, r.source_id, l.run_sequence,
        {{ extract_json('r.payload', '$.host_id') }} AS host_id,
        {{ extract_json('r.payload', '$.hostname') }} AS hostname
FROM {{ source('banklog_raw','records') }} r
LEFT JOIN {{ source('banklog_raw','loaded_runs') }} l ON r.run_id = l.run_id
WHERE r.entity = 'hosts' AND r.source_id = 'banking_simulated'
