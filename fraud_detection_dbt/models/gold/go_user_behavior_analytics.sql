{{
    config(
        materialized='incremental',
        unique_key='user_id',
        tags=['gold', 'analytics', 'users']
    )
}}

/*
=============================================================================
Gold Layer: User Behavior Analytics
=============================================================================
Description: 
    Comprehensive user behavior metrics and risk scoring for fraud analysis.
    Aggregates transaction patterns and identifies high-risk users.

Author: Sai Santhosh V C
License: MIT 2026

Use Cases:
    - User Risk Profiling
    - Fraud Investigation
    - Customer Segmentation
=============================================================================
*/

WITH user_transactions AS (
    SELECT
        user_id,
        
        -- Transaction Counts
        COUNT(transaction_id) AS total_transactions,
        COUNT(CASE WHEN is_fraud = 1 THEN 1 END) AS fraud_transactions,
        COUNT(CASE WHEN suspicious_flag = 1 THEN 1 END) AS suspicious_transactions,
        
        -- Financial Metrics
        SUM(transaction_amount) AS total_amount,
        AVG(transaction_amount) AS avg_transaction_amount,
        MAX(transaction_amount) AS max_transaction_amount,
        STDDEV(transaction_amount) AS stddev_transaction_amount,
        
        -- Device Metrics
        COUNT(DISTINCT device_id) AS unique_devices,
        COUNT(DISTINCT ip_address) AS unique_ip_addresses,
        
        -- Temporal Metrics
        MIN(transaction_date) AS first_transaction_date,
        MAX(transaction_date) AS last_transaction_date,
        COUNT(DISTINCT DATE_TRUNC('day', transaction_date)) AS active_days,
        
        -- Location Metrics
        COUNT(DISTINCT user_location) AS unique_locations,
        
        -- Payment Metrics
        COUNT(DISTINCT payment_method) AS payment_methods_used,
        COUNT(DISTINCT merchant_id) AS unique_merchants,
        
        -- Risk Indicators
        AVG(anomaly_score) AS avg_anomaly_score,
        MAX(anomaly_score) AS max_anomaly_score,
        
        -- Time Pattern Metrics
        COUNT(CASE WHEN is_weekend = TRUE THEN 1 END) AS weekend_transactions,
        COUNT(CASE WHEN time_of_day = 'Late Night' THEN 1 END) AS late_night_transactions,
        
        -- Amount Pattern Metrics
        COUNT(CASE WHEN amount_category = 'Very Large' THEN 1 END) AS very_large_transactions,
        
        -- Metadata
        MAX(_loaded_at) AS _updated_at
        
    FROM {{ ref('si_transactions_fact') }}
    {% if is_incremental() %}
        WHERE _loaded_at > (SELECT COALESCE(MAX(_updated_at), '1900-01-01') FROM {{ this }})
    {% endif %}
    GROUP BY user_id
),

user_risk_scoring AS (
    SELECT
        ut.*,
        
        -- Fraud Rate
        ROUND(
            (ut.fraud_transactions::FLOAT / NULLIF(ut.total_transactions, 0)) * 100, 
            2
        ) AS fraud_rate,
        
        -- Activity Rate (transactions per active day)
        ROUND(
            ut.total_transactions::FLOAT / NULLIF(ut.active_days, 0), 
            2
        ) AS transactions_per_active_day,
        
        -- Device Velocity (devices per transaction)
        ROUND(
            ut.unique_devices::FLOAT / NULLIF(ut.total_transactions, 0), 
            4
        ) AS device_velocity,
        
        -- IP Velocity
        ROUND(
            ut.unique_ip_addresses::FLOAT / NULLIF(ut.total_transactions, 0), 
            4
        ) AS ip_velocity,
        
        -- Account Age
        DATEDIFF('day', ut.first_transaction_date, ut.last_transaction_date) AS account_activity_span,
        
        -- Behavioral Risk Score (composite)
        ROUND(
            (
                -- Fraud history weight
                (ut.fraud_transactions::FLOAT / NULLIF(ut.total_transactions, 0)) * 40 +
                -- Anomaly score weight
                ut.avg_anomaly_score * 30 +
                -- Device velocity weight (normalized)
                LEAST((ut.unique_devices::FLOAT / NULLIF(ut.total_transactions, 0)) * 10, 10) +
                -- Late night activity weight
                (ut.late_night_transactions::FLOAT / NULLIF(ut.total_transactions, 0)) * 10 +
                -- High value transaction weight
                (ut.very_large_transactions::FLOAT / NULLIF(ut.total_transactions, 0)) * 10
            ), 
            2
        ) AS behavioral_risk_score
        
    FROM user_transactions ut
)

SELECT
    user_id,
    
    -- Transaction Summary
    total_transactions,
    fraud_transactions,
    suspicious_transactions,
    fraud_rate,
    
    -- Financial Summary
    ROUND(total_amount, 2) AS total_amount,
    ROUND(avg_transaction_amount, 2) AS avg_transaction_amount,
    ROUND(max_transaction_amount, 2) AS max_transaction_amount,
    ROUND(COALESCE(stddev_transaction_amount, 0), 2) AS stddev_transaction_amount,
    
    -- Device & Network Summary
    unique_devices,
    unique_ip_addresses,
    ROUND(device_velocity, 4) AS device_velocity,
    ROUND(ip_velocity, 4) AS ip_velocity,
    
    -- Temporal Summary
    first_transaction_date,
    last_transaction_date,
    active_days,
    account_activity_span,
    ROUND(transactions_per_active_day, 2) AS transactions_per_active_day,
    
    -- Pattern Summary
    unique_locations,
    payment_methods_used,
    unique_merchants,
    weekend_transactions,
    late_night_transactions,
    very_large_transactions,
    
    -- Risk Summary
    ROUND(avg_anomaly_score, 4) AS avg_anomaly_score,
    ROUND(max_anomaly_score, 4) AS max_anomaly_score,
    behavioral_risk_score,
    
    -- Risk Category
    CASE
        WHEN behavioral_risk_score >= 70 THEN 'Critical Risk'
        WHEN behavioral_risk_score >= 50 THEN 'High Risk'
        WHEN behavioral_risk_score >= 30 THEN 'Medium Risk'
        WHEN behavioral_risk_score >= 10 THEN 'Low Risk'
        ELSE 'Minimal Risk'
    END AS risk_category,
    
    -- Metadata
    _updated_at

FROM user_risk_scoring
