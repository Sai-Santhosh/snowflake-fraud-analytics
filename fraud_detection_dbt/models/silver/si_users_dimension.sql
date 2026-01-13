{{
    config(
        materialized='incremental',
        unique_key='user_id',
        tags=['silver', 'dimension', 'users']
    )
}}

/*
=============================================================================
Silver Layer: Users Dimension
=============================================================================
Description: 
    Dimension table containing user profile information and demographics.
    Uses SCD Type 1 (overwrite) strategy to maintain current user state.

Author: Sai Santhosh V C
License: MIT 2026

Data Flow:
    Bronze Layer → Users Dimension (this model)
=============================================================================
*/

WITH user_records AS (
    SELECT
        user_id,
        user_age,
        user_gender,
        account_creation_date,
        account_status,
        user_profile_completeness,
        previous_fraud_attempts,
        user_location,
        transaction_date,
        _loaded_at
    FROM {{ ref('br_fraud_detection_raw_data') }}
    {% if is_incremental() %}
        WHERE user_id NOT IN (SELECT user_id FROM {{ this }})
           OR _loaded_at > (SELECT COALESCE(MAX(_updated_at), '1900-01-01') FROM {{ this }})
    {% endif %}
),

-- Get the most recent record for each user
user_latest AS (
    SELECT
        user_id,
        FIRST_VALUE(user_age) OVER (
            PARTITION BY user_id 
            ORDER BY transaction_date DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS age,
        FIRST_VALUE(user_gender) OVER (
            PARTITION BY user_id 
            ORDER BY transaction_date DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS gender,
        FIRST_VALUE(account_creation_date) OVER (
            PARTITION BY user_id 
            ORDER BY transaction_date ASC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS account_creation_date,
        FIRST_VALUE(account_status) OVER (
            PARTITION BY user_id 
            ORDER BY transaction_date DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS account_status,
        FIRST_VALUE(user_profile_completeness) OVER (
            PARTITION BY user_id 
            ORDER BY transaction_date DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS profile_completeness,
        FIRST_VALUE(previous_fraud_attempts) OVER (
            PARTITION BY user_id 
            ORDER BY transaction_date DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS previous_fraud_attempts,
        FIRST_VALUE(user_location) OVER (
            PARTITION BY user_id 
            ORDER BY transaction_date DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS location,
        MAX(_loaded_at) OVER (PARTITION BY user_id) AS _updated_at
    FROM user_records
),

-- Deduplicate
user_dimension AS (
    SELECT DISTINCT
        user_id,
        age,
        gender,
        account_creation_date,
        account_status,
        profile_completeness,
        previous_fraud_attempts,
        location,
        
        -- Derived fields
        CASE
            WHEN age < 25 THEN 'Young Adult'
            WHEN age < 35 THEN 'Adult'
            WHEN age < 50 THEN 'Middle Aged'
            WHEN age < 65 THEN 'Senior'
            ELSE 'Elderly'
        END AS age_group,
        
        CASE
            WHEN previous_fraud_attempts = 0 THEN 'Clean'
            WHEN previous_fraud_attempts <= 2 THEN 'Low Risk'
            WHEN previous_fraud_attempts <= 5 THEN 'Medium Risk'
            ELSE 'High Risk'
        END AS fraud_history_category,
        
        -- Metadata
        _updated_at
    FROM user_latest
)

SELECT * FROM user_dimension
