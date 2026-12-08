{#- Smart integer date key YYYYMMDD, computed the same way for dim_date.date_key and every
    *_date_key foreign key so the two sides of the join always agree. -#}
{% macro date_key(date_expr) -%}
    cast(
        extract(year from {{ date_expr }}) * 10000
        + extract(month from {{ date_expr }}) * 100
        + extract(day from {{ date_expr }})
    as integer)
{%- endmacro %}
