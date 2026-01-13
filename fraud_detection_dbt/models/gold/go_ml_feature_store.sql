{{
    config(
        materialized='incremental',
        unique_key='transaction_id',
        tags=['gold', 'ml', 'features']
    )
}}

/*
=============================================================================
Gold Layer: ML Feature Store
=============================================================================
Description: 
    Pre-computed features for machine learning fraud prediction models.
    Combines transaction, user, and merchant features into a single
    training/inference dataset.

Author: Sai Santhosh V C
License: MIT 2026

Use Cases:
    - ML Model Training
    - Real-time Inference
    - Feature Engineering
=============================================================================
*/

WITH transaction_base AS (
    SELECT
        transaction_id,
        user_id,
        merchant_id,
        transaction_date,
        transaction_amount,
        transaction_type,
        payment_method,
        device_type,
        anomaly_score,
        suspicious_flag,
        is_fraud,
        time_of_day,
        is_weekend,
        user_age,
        previous_fraud_attempts,
        account_age_days,
        _loaded_at
    FROM {{ ref('si_transactions_fact') }}
    {% if is_incremental() %}
        WHERE transaction_id > (SELECT COALESCE(MAX(transaction_id), '') FROM {{ this }})
    {% endif %}
),

user_features AS (
    SELECT
        user_id,
        total_transactions AS user_total_transactions,
        fraud_transactions AS user_fraud_transactions,
        fraud_rate AS user_fraud_rate,
        avg_transaction_amount AS user_avg_amount,
        stddev_transaction_amount AS user_stddev_amount,
        unique_devices AS user_unique_devices,
        unique_ip_addresses AS user_unique_ips,
        behavioral_risk_score AS user_risk_score,
        transactions_per_active_day AS user_activity_rate
    FROM {{ ref('go_user_behavior_analytics') }}
),

merchant_features AS (
    SELECT
        merchant_id,
        total_transactions AS merchant_total_transactions,
        fraud_transactions AS merchant_fraud_transactions,
        fraud_rate AS merchant_fraud_rate,
        avg_transaction_amount AS merchant_avg_amount,
        avg_anomaly_score AS merchant_avg_anomaly,
        merchant_risk_score
    FROM {{ ref('go_merchant_risk_scores') }}
),

combined_features AS (
    SELECT
        t.transaction_id,
        
        -- =====================================================================
        -- Transaction Features
        -- =====================================================================
        t.transaction_amount,
        
        -- Amount-based features
        CASE 
            WHEN t.transaction_amount < 50 THEN 1
            WHEN t.transaction_amount < 200 THEN 2
            WHEN t.transaction_amount < 500 THEN 3
            ELSE 4
        END AS amount_bucket,
        
        -- Transaction type encoding
        CASE t.transaction_type
            WHEN 'Purchase' THEN 1
            WHEN 'Refund' THEN 2
            WHEN 'Transfer' THEN 3
            ELSE 0
        END AS transaction_type_encoded,
        
        -- Payment method encoding
        CASE t.payment_method
            WHEN 'Credit Card' THEN 1
            WHEN 'Debit Card' THEN 2
            WHEN 'PayPal' THEN 3
            WHEN 'Bank Transfer' THEN 4
            ELSE 0
        END AS payment_method_encoded,
        
        -- Device type encoding
        CASE t.device_type
            WHEN 'Desktop' THEN 1
            WHEN 'Mobile' THEN 2
            WHEN 'Tablet' THEN 3
            ELSE 0
        END AS device_type_encoded,
        
        -- Time-based features
        CASE t.time_of_day
            WHEN 'Morning' THEN 1
            WHEN 'Afternoon' THEN 2
            WHEN 'Evening' THEN 3
            WHEN 'Night' THEN 4
            WHEN 'Late Night' THEN 5
            ELSE 0
        END AS time_of_day_encoded,
        
        CASE WHEN t.is_weekend THEN 1 ELSE 0 END AS is_weekend_flag,
        
        -- Current anomaly score
        t.anomaly_score,
        t.suspicious_flag,
        
        -- =====================================================================
        -- User Features
        -- =====================================================================
        t.user_age,
        t.previous_fraud_attempts,
        t.account_age_days,
        
        -- User aggregated features
        COALESCE(u.user_total_transactions, 0) AS user_total_transactions,
        COALESCE(u.user_fraud_transactions, 0) AS user_fraud_transactions,
        COALESCE(u.user_fraud_rate, 0) AS user_fraud_rate,
        COALESCE(u.user_avg_amount, 0) AS user_avg_amount,
        COALESCE(u.user_stddev_amount, 0) AS user_stddev_amount,
        COALESCE(u.user_unique_devices, 0) AS user_unique_devices,
        COALESCE(u.user_unique_ips, 0) AS user_unique_ips,
        COALESCE(u.user_risk_score, 0) AS user_risk_score,
        COALESCE(u.user_activity_rate, 0) AS user_activity_rate,
        
        -- Amount deviation from user average
        CASE 
            WHEN u.user_avg_amount > 0 
            THEN (t.transaction_amount - u.user_avg_amount) / NULLIF(u.user_stddev_amount, 0)
            ELSE 0 
        END AS amount_zscore,
        
        -- =====================================================================
        -- Merchant Features
        -- =====================================================================
        COALESCE(m.merchant_total_transactions, 0) AS merchant_total_transactions,
        COALESCE(m.merchant_fraud_transactions, 0) AS merchant_fraud_transactions,
        COALESCE(m.merchant_fraud_rate, 0) AS merchant_fraud_rate,
        COALESCE(m.merchant_avg_amount, 0) AS merchant_avg_amount,
        COALESCE(m.merchant_avg_anomaly, 0) AS merchant_avg_anomaly,
        COALESCE(m.merchant_risk_score, 0) AS merchant_risk_score,
        
        -- =====================================================================
        -- Combined Risk Features
        -- =====================================================================
        -- Combined risk score (weighted)
        ROUND(
            t.anomaly_score * 0.4 +
            COALESCE(u.user_risk_score, 0) / 100 * 0.35 +
            COALESCE(m.merchant_risk_score, 0) / 100 * 0.25,
            4
        ) AS combined_risk_score,
        
        -- =====================================================================
        -- Target Variable
        -- =====================================================================
        t.is_fraud,
        
        -- =====================================================================
        -- Metadata
        -- =====================================================================
        t.transaction_date,
        t.user_id,
        t.merchant_id,
        t._loaded_at AS _feature_generated_at
        
    FROM transaction_base t
    LEFT JOIN user_features u ON t.user_id = u.user_id
    LEFT JOIN merchant_features m ON t.merchant_id = m.merchant_id
)

SELECT * FROM combined_features
