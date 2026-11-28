{{ config(
    materialized='incremental',
    unique_key='event_id',
    incremental_strategy=('delete+insert' if target.type == 'duckdb' else 'merge'),
    on_schema_change='fail'
) }}

-- Immutable events: only insert identities not already present.
-- Full refresh is required to apply corrections to previously loaded events.
-- Grain: one valid source event, identified by event_id.
-- Left joins retain unexpected unmatched events, so not_null tests expose them.
WITH keyed AS (
    SELECT e.*,
        {{ mart_date_key('event_date') }} AS date_key,
        {{ mart_key('source', "''", 'source_id') }} AS source_key,
        {{ mart_key('severity', "''", 'severity') }} AS severity_key,
        {{ mart_key('host', 'source_id', mart_member_value('host_id', "TRUE"), mart_member_kind('host_id', "TRUE")) }} AS host_key,
        {{ mart_key('service', 'source_id', mart_member_value('service_id', "source_id = 'banking_simulated'"), mart_member_kind('service_id', "source_id = 'banking_simulated'")) }} AS service_key,
        {{ mart_key('component', 'source_id', mart_member_value('component_name', "source_id = 'bgl'"), mart_member_kind('component_name', "source_id = 'bgl'")) }} AS component_key,
        {{ mart_key('event_type', 'source_id', mart_member_value('event_type', "TRUE"), mart_member_kind('event_type', "TRUE")) }} AS event_type_key
    FROM {{ ref('int_log_events') }} e
    {% if is_incremental() %}
    WHERE NOT EXISTS (
        SELECT 1 FROM {{ this }} existing
        WHERE existing.event_id = e.event_id
    )
    {% endif %}
)
SELECT e.event_id,
    d_date.date_key,
    d_source.source_key,
    d_severity.severity_key,
    d_host.host_key,
    d_service.service_key,
    d_component.component_key,
    d_event_type.event_type_key,
    e.event_timestamp, e.event_date, e.event_count,
    e.raw_line_size_bytes, e.message_size_bytes, e.is_alert,
    e.observed_service_version, e.run_id, e.dataset_version, e.ingested_at,
    e.source_offset, e.source_index
FROM keyed e
LEFT JOIN {{ ref('dim_date') }} d_date ON e.date_key = d_date.date_key
LEFT JOIN {{ ref('dim_source') }} d_source ON e.source_key = d_source.source_key
LEFT JOIN {{ ref('dim_severity') }} d_severity ON e.severity_key = d_severity.severity_key
LEFT JOIN {{ ref('dim_host') }} d_host ON e.host_key = d_host.host_key
LEFT JOIN {{ ref('dim_service') }} d_service ON e.service_key = d_service.service_key
LEFT JOIN {{ ref('dim_component') }} d_component ON e.component_key = d_component.component_key
LEFT JOIN {{ ref('dim_event_type') }} d_event_type ON e.event_type_key = d_event_type.event_type_key


{% if target.type == 'bigquery' %}
    {{ config(
        partition_by={
            "field": "event_date",
            "data_type": "date",
            "granularity": "day"
        },
        cluster_by=[
            "source_key",
            "severity_key",
            "event_id"
        ]
    ) }}
{% endif %}
