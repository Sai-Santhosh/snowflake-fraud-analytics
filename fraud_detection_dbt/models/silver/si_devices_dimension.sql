{{
    config(
        materialized='incremental',
        unique_key='device_id',
        tags=['silver', 'dimension', 'devices']
    )
}}

/*
=============================================================================
Silver Layer: Devices Dimension
=============================================================================
Description: 
    Dimension table containing device information used in transactions.
    Tracks device types and associated IP addresses.

Author: Sai Santhosh V C
License: MIT 2026

Data Flow:
    Bronze Layer → Devices Dimension (this model)
=============================================================================
*/

WITH device_records AS (
    SELECT
        device_id,
        device_type,
        ip_address,
        transaction_date,
        _loaded_at
    FROM {{ ref('br_fraud_detection_raw_data') }}
    WHERE device_id IS NOT NULL
    {% if is_incremental() %}
        AND device_id NOT IN (SELECT device_id FROM {{ this }})
    {% endif %}
),

-- Get the first occurrence of each device
device_first_seen AS (
    SELECT
        device_id,
        FIRST_VALUE(device_type) OVER (
            PARTITION BY device_id 
            ORDER BY transaction_date ASC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS device_type,
        FIRST_VALUE(ip_address) OVER (
            PARTITION BY device_id 
            ORDER BY transaction_date ASC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS first_ip_address,
        FIRST_VALUE(ip_address) OVER (
            PARTITION BY device_id 
            ORDER BY transaction_date DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS last_ip_address,
        MIN(transaction_date) OVER (PARTITION BY device_id) AS first_seen_date,
        MAX(transaction_date) OVER (PARTITION BY device_id) AS last_seen_date,
        COUNT(*) OVER (PARTITION BY device_id) AS transaction_count,
        MAX(_loaded_at) OVER (PARTITION BY device_id) AS _updated_at
    FROM device_records
),

-- Deduplicate and add derived fields
device_dimension AS (
    SELECT DISTINCT
        device_id,
        device_type,
        first_ip_address,
        last_ip_address,
        first_seen_date,
        last_seen_date,
        transaction_count,
        
        -- Derived fields
        CASE
            WHEN first_ip_address != last_ip_address THEN TRUE
            ELSE FALSE
        END AS ip_changed,
        
        DATEDIFF('day', first_seen_date, last_seen_date) AS device_age_days,
        
        -- Metadata
        _updated_at
    FROM device_first_seen
)

SELECT * FROM device_dimension
