{% macro slugfy(text) -%}

{{text | lower | replace(' ', '_')}}

{%- endmacro %}