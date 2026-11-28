-- Preserve every collected catalog state. A current-state view is separate.
SELECT r.run_id, r.ingested_at, r.source_id, l.run_sequence,
        {{ extract_json('r.payload', '$.service_id') }} AS service_id,
        {{ extract_json('r.payload', '$.service_name') }} AS service_name,
        {{ extract_json('r.payload', '$.application_id') }} AS application_id,
        {{ extract_json('r.payload', '$.host_id') }} AS host_id,
        {{ extract_json('r.payload', '$.service_version') }} AS service_version,
        {{ extract_json('r.payload', '$.criticality') }} AS criticality,
        {{ extract_json('r.payload', '$.status') }} AS status
FROM {{ source('banklog_raw','records') }} r
LEFT JOIN {{ source('banklog_raw','loaded_runs') }} l ON r.run_id = l.run_id
WHERE r.entity = 'services' AND r.source_id = 'banking_simulated'
