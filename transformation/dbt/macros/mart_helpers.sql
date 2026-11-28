{# Canonical, length-prefixed tuple. Kind separates real values from sentinels. #}
{% macro mart_key(dimension, source_expr, value_expr, kind_expr="'VALUE'") -%}
    {%- set parts = ["'" ~ dimension ~ "'", source_expr, kind_expr, value_expr] -%}
    {%- if target.type == 'bigquery' %}LOWER(TO_HEX(MD5({% else %}MD5({% endif -%}
    CONCAT(
    {% for p in parts %}
        CAST(LENGTH(COALESCE(CAST({{ p }} AS {{ curated_type('text') }}), '')) AS {{ curated_type('text') }}),
        ':', COALESCE(CAST({{ p }} AS {{ curated_type('text') }}), ''){% if not loop.last %}, {% endif %}
    {% endfor %}
    ){% if target.type == 'bigquery' %}))) {% else %}){% endif %}
{%- endmacro %}

{% macro mart_member_kind(value_expr, applicable='TRUE') -%}
    CASE WHEN NOT ({{ applicable }}) THEN 'NOT_APPLICABLE'
         WHEN {{ value_expr }} IS NULL OR TRIM({{ value_expr }}) = '' THEN 'UNKNOWN'
         ELSE 'VALUE' END
{%- endmacro %}

{% macro mart_member_value(value_expr, applicable='TRUE') -%}
    CASE WHEN ({{ applicable }}) AND {{ value_expr }} IS NOT NULL
              AND TRIM({{ value_expr }}) <> '' THEN {{ value_expr }}
         ELSE '' END
{%- endmacro %}

{% macro mart_date_key(expr) -%}
    CAST(EXTRACT(YEAR FROM {{ expr }}) * 10000
       + EXTRACT(MONTH FROM {{ expr }}) * 100
       + EXTRACT(DAY FROM {{ expr }}) AS {{ curated_type('integer') }})
{%- endmacro %}
