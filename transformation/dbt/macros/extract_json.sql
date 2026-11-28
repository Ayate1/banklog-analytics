{% macro extract_json(column_name, json_path) %}

    {% if target.type == 'duckdb' %}

        json_extract_string(
            {{ column_name }},
            '{{ json_path }}'
        )

    {% elif target.type == 'bigquery' %}

        JSON_VALUE(
            {{ column_name }},
            '{{ json_path }}'
        )

    {% else %}

        {{ exceptions.raise_compiler_error(
            "Unsupported database adapter"
        ) }}

    {% endif %}

{% endmacro %}
