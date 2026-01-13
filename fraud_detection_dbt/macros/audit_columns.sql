/*
=============================================================================
Macro: Audit Columns
=============================================================================
Description: 
    Adds standard audit columns to models for tracking data lineage
    and load timestamps.

Author: Sai Santhosh V C
License: MIT 2026
=============================================================================
*/

{% macro audit_columns() %}
    CURRENT_TIMESTAMP() AS _loaded_at,
    '{{ invocation_id }}' AS _batch_id,
    '{{ target.name }}' AS _target_environment
{% endmacro %}


{% macro incremental_filter(timestamp_column, lookback_hours=24) %}
    {%- if is_incremental() %}
        WHERE {{ timestamp_column }} > (
            SELECT DATEADD('hour', -{{ lookback_hours }}, MAX({{ timestamp_column }}))
            FROM {{ this }}
        )
    {%- endif %}
{% endmacro %}
