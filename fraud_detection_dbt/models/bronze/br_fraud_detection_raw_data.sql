{{
    config(
        materialized='incremental',
        unique_key='TransactionID',
        on_schema_change='append_new_columns',
        tags=['bronze', 'raw', 'incremental']
    )
}}

/*
=============================================================================
Bronze Layer: Raw Fraud Detection Data
=============================================================================
Description: 
    Ingests raw transaction data from the staging table with minimal 
    transformations. Applies type casting and deduplication while preserving
    the original data structure.

Author: Sai Santhosh V C
License: MIT 2026

Data Flow:
    S3 → Snowflake Staging → Bronze Layer (this model)
=============================================================================
*/

WITH source_data AS (
    SELECT
        -- Transaction Identifiers
        TransactionID::STRING AS transaction_id,
        UserID::STRING AS user_id,
        
        -- Transaction Details
        TransactionDate::TIMESTAMP AS transaction_date,
        TransactionAmount::FLOAT AS transaction_amount,
        TransactionType::STRING AS transaction_type,
        MerchantID::STRING AS merchant_id,
        Currency::STRING AS currency,
        TransactionStatus::STRING AS transaction_status,
        
        -- Device & Network Information
        DeviceType::STRING AS device_type,
        IP_Address::STRING AS ip_address,
        DeviceID::STRING AS device_id,
        
        -- Payment Information
        PaymentMethod::STRING AS payment_method,
        LocationCoordinates::STRING AS location_coordinates,
        
        -- Fraud Indicators
        CAST(SuspiciousFlag AS INTEGER) AS suspicious_flag,
        CAST(IsFraud AS INTEGER) AS is_fraud,
        ReviewStatus::STRING AS review_status,
        AnomalyScore::FLOAT AS anomaly_score,
        
        -- Temporal Information
        TransactionTime::STRING AS transaction_time,
        
        -- User Demographics
        Age::INTEGER AS user_age,
        Gender::STRING AS user_gender,
        AccountCreationDate::TIMESTAMP AS account_creation_date,
        Location::STRING AS user_location,
        AccountStatus::STRING AS account_status,
        
        -- User Profile Metrics
        UserProfileCompleteness::FLOAT AS user_profile_completeness,
        PreviousFraudAttempts::INTEGER AS previous_fraud_attempts,
        
        -- Metadata
        CURRENT_TIMESTAMP() AS _loaded_at,
        '{{ invocation_id }}' AS _batch_id
        
    FROM {{ source('fraud_detection', 'transactions_staging') }}
    
    {% if is_incremental() %}
        -- Only process new records since last run
        WHERE TransactionID::STRING > (
            SELECT COALESCE(MAX(transaction_id), '')
            FROM {{ this }}
        )
    {% endif %}
),

-- Remove duplicates based on transaction_id
deduplicated AS (
    SELECT 
        *,
        ROW_NUMBER() OVER (
            PARTITION BY transaction_id 
            ORDER BY transaction_date DESC
        ) AS row_num
    FROM source_data
)

SELECT
    transaction_id,
    user_id,
    transaction_date,
    transaction_amount,
    transaction_type,
    merchant_id,
    currency,
    transaction_status,
    device_type,
    ip_address,
    device_id,
    payment_method,
    location_coordinates,
    suspicious_flag,
    is_fraud,
    review_status,
    anomaly_score,
    transaction_time,
    user_age,
    user_gender,
    account_creation_date,
    user_location,
    account_status,
    user_profile_completeness,
    previous_fraud_attempts,
    _loaded_at,
    _batch_id
FROM deduplicated
WHERE row_num = 1
