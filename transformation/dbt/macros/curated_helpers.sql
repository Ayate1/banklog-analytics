{% macro curated_type(kind) -%}
    {%- if target.type == 'duckdb' -%}
        {{ {'text':'VARCHAR','integer':'BIGINT','instant':'TIMESTAMPTZ','local_time':'TIMESTAMP','date':'DATE','bool':'BOOLEAN'}[kind] }}
    {%- elif target.type == 'bigquery' -%}
        {{ {'text':'STRING','integer':'INT64','instant':'TIMESTAMP','local_time':'DATETIME','date':'DATE','bool':'BOOL'}[kind] }}
    {%- else -%}
        {{ exceptions.raise_compiler_error('Unsupported adapter: ' ~ target.type) }}
    {%- endif -%}
{%- endmacro %}

{% macro curated_try_cast(expr, kind) -%}
    {% if target.type == 'duckdb' -%}
        TRY_CAST({{ expr }} AS {{ curated_type(kind) }})
    {%- else -%}
        SAFE_CAST({{ expr }} AS {{ curated_type(kind) }})
    {%- endif %}
{%- endmacro %}

{% macro curated_null(kind) -%}
    CAST(NULL AS {{ curated_type(kind) }})
{%- endmacro %}

{% macro curated_capture(expr, pattern) -%}
    NULLIF(
        {% if target.type == 'duckdb' -%}
            regexp_extract({{ expr }}, '{{ pattern }}', 1)
        {%- else -%}
            REGEXP_EXTRACT({{ expr }}, '{{ pattern }}')
        {%- endif %}, '')
{%- endmacro %}

{% macro bgl_token(expr, index) -%}
    {{ curated_capture(expr, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){' ~ index ~ '}([^[:space:]]+)') }}
{%- endmacro %}

{% macro bgl_message(expr, header_count) -%}
    COALESCE({{ curated_capture(expr, '^[[:space:]]*(?:[^[:space:]]+[[:space:]]+){' ~ (header_count-1) ~ '}[^[:space:]]+[[:space:]]+(.*)$') }}, '')
{%- endmacro %}

{% macro curated_epoch_seconds(expr) -%}
    CASE WHEN {{ expr }} BETWEEN -62135596800 AND 253402300799 THEN
        {% if target.type == 'duckdb' -%}
            to_timestamp({{ expr }})
        {%- else -%}
            TIMESTAMP_SECONDS({{ expr }})
        {%- endif %}
    END
{%- endmacro %}

{% macro curated_utc_date(expr) -%}
    {% if target.type == 'duckdb' -%}
        CAST(timezone('UTC', {{ expr }}) AS DATE)
    {%- else -%}
        DATE({{ expr }}, 'UTC')
    {%- endif %}
{%- endmacro %}

{% macro curated_message_bytes(expr) -%}
    {% if target.type == 'duckdb' -%}
        octet_length(encode({{ expr }}))
    {%- else -%}
        BYTE_LENGTH({{ expr }})
    {%- endif %}
{%- endmacro %}

{% macro curated_severity(expr) -%}
    CASE WHEN UPPER(TRIM({{ expr }})) IN ('INFO','WARNING','ERROR','SEVERE','FAILURE','FATAL')
        THEN UPPER(TRIM({{ expr }})) ELSE 'UNKNOWN' END
{%- endmacro %}
