{{
    config(
        materialized='incremental',
        unique_key='transaction_id',
        tags=['silver', 'fact', 'transactions']
    )
}}

/*
=============================================================================
Silver Layer: Transactions Fact Table
=============================================================================
Description: 
    Central fact table containing all transaction records with enriched
    attributes. Serves as the primary source for analytical queries.

Author: Sai Santhosh V C
License: MIT 2026

Data Flow:
    Bronze Layer → Transactions Fact (this model)
=============================================================================
*/

WITH transactions AS (
    SELECT
        -- Primary Keys
        transaction_id,
        
        -- Foreign Keys
        user_id,
        device_id,
        merchant_id,
        
        -- Transaction Details
        transaction_date,
        transaction_time,
        transaction_amount,
        transaction_type,
        currency,
        transaction_status,
        payment_method,
        
        -- Location Information
        location_coordinates,
        user_location,
        
        -- Fraud Indicators
        suspicious_flag,
        is_fraud,
        review_status,
        anomaly_score,
        
        -- User Snapshot (at transaction time)
        user_age,
        user_gender,
        account_creation_date,
        account_status,
        user_profile_completeness,
        previous_fraud_attempts,
        
        -- Network Information
        ip_address,
        device_type,
        
        -- Metadata
        _loaded_at,
        _batch_id
        
    FROM {{ ref('br_fraud_detection_raw_data') }}
    
    {% if is_incremental() %}
        WHERE transaction_id > (
            SELECT COALESCE(MAX(transaction_id), '')
            FROM {{ this }}
        )
    {% endif %}
),

enriched_transactions AS (
    SELECT
        t.*,
        
        -- Date Parts (for partitioning and filtering)
        DATE_TRUNC('day', transaction_date) AS transaction_day,
        DATE_TRUNC('week', transaction_date) AS transaction_week,
        DATE_TRUNC('month', transaction_date) AS transaction_month,
        DATE_TRUNC('quarter', transaction_date) AS transaction_quarter,
        YEAR(transaction_date) AS transaction_year,
        MONTH(transaction_date) AS transaction_month_num,
        DAYOFWEEK(transaction_date) AS day_of_week,
        HOUR(TRY_TO_TIME(transaction_time)) AS transaction_hour,
        
        -- Time-based Derived Fields
        CASE
            WHEN HOUR(TRY_TO_TIME(transaction_time)) BETWEEN 0 AND 5 THEN 'Late Night'
            WHEN HOUR(TRY_TO_TIME(transaction_time)) BETWEEN 6 AND 11 THEN 'Morning'
            WHEN HOUR(TRY_TO_TIME(transaction_time)) BETWEEN 12 AND 17 THEN 'Afternoon'
            WHEN HOUR(TRY_TO_TIME(transaction_time)) BETWEEN 18 AND 21 THEN 'Evening'
            ELSE 'Night'
        END AS time_of_day,
        
        CASE
            WHEN DAYOFWEEK(transaction_date) IN (0, 6) THEN TRUE
            ELSE FALSE
        END AS is_weekend,
        
        -- Amount Categories
        CASE
            WHEN transaction_amount < 50 THEN 'Small'
            WHEN transaction_amount < 200 THEN 'Medium'
            WHEN transaction_amount < 500 THEN 'Large'
            ELSE 'Very Large'
        END AS amount_category,
        
        -- Risk Assessment
        CASE
            WHEN anomaly_score > {{ var('high_risk_threshold', 0.8) }} THEN 'High Risk'
            WHEN anomaly_score > {{ var('moderate_risk_threshold', 0.5) }} THEN 'Moderate Risk'
            ELSE 'Low Risk'
        END AS risk_level,
        
        -- Account Age at Transaction
        DATEDIFF('day', account_creation_date, transaction_date) AS account_age_days
        
    FROM transactions t
)

SELECT * FROM enriched_transactions
