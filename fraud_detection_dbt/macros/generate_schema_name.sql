/*
=============================================================================
Macro: Generate Schema Name
=============================================================================
Description: 
    Custom macro to generate schema names based on the custom_schema_name
    and target environment. Ensures proper schema naming across environments.

Author: Sai Santhosh V C
License: MIT 2026
=============================================================================
*/

{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- set default_schema = target.schema -%}
    
    {%- if custom_schema_name is none -%}
        {{ default_schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
