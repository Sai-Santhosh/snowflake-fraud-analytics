{{
    config(
        materialized='table',
        tags=['gold', 'dashboard', 'kpi']
    )
}}

/*
=============================================================================
Gold Layer: Fraud Detection Dashboard Metrics
=============================================================================
Description: 
    Aggregated KPIs and metrics for fraud detection dashboard.
    Provides high-level summary statistics for executive reporting.

Author: Sai Santhosh V C
License: MIT 2026

Use Cases:
    - Executive Dashboard
    - Daily/Weekly/Monthly Reports
    - KPI Tracking
=============================================================================
*/

WITH transaction_metrics AS (
    SELECT
        -- Volume Metrics
        COUNT(transaction_id) AS total_transactions,
        COUNT(DISTINCT user_id) AS unique_users,
        COUNT(DISTINCT merchant_id) AS unique_merchants,
        COUNT(DISTINCT device_id) AS unique_devices,
        
        -- Financial Metrics
        SUM(transaction_amount) AS total_transaction_amount,
        AVG(transaction_amount) AS avg_transaction_amount,
        MEDIAN(transaction_amount) AS median_transaction_amount,
        MIN(transaction_amount) AS min_transaction_amount,
        MAX(transaction_amount) AS max_transaction_amount,
        
        -- Fraud Metrics
        SUM(CASE WHEN is_fraud = 1 THEN 1 ELSE 0 END) AS total_fraud_transactions,
        SUM(CASE WHEN is_fraud = 1 THEN transaction_amount ELSE 0 END) AS total_fraudulent_amount,
        SUM(CASE WHEN suspicious_flag = 1 THEN 1 ELSE 0 END) AS total_suspicious_transactions,
        
        -- Anomaly Metrics
        AVG(anomaly_score) AS avg_anomaly_score,
        PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY anomaly_score) AS p95_anomaly_score,
        
        -- Time Range
        MIN(transaction_date) AS earliest_transaction,
        MAX(transaction_date) AS latest_transaction
        
    FROM {{ ref('si_transactions_fact') }}
),

fraud_rate_metrics AS (
    SELECT
        tm.*,
        
        -- Calculated Rates
        ROUND(
            (tm.total_fraud_transactions::FLOAT / NULLIF(tm.total_transactions, 0)) * 100, 
            4
        ) AS fraud_rate_percentage,
        
        ROUND(
            (tm.total_suspicious_transactions::FLOAT / NULLIF(tm.total_transactions, 0)) * 100, 
            4
        ) AS suspicious_rate_percentage,
        
        ROUND(
            (tm.total_fraudulent_amount / NULLIF(tm.total_transaction_amount, 0)) * 100, 
            4
        ) AS fraud_amount_percentage,
        
        -- Loss Metrics
        tm.total_fraudulent_amount AS estimated_fraud_loss,
        
        ROUND(
            tm.total_fraudulent_amount / NULLIF(tm.total_fraud_transactions, 0), 
            2
        ) AS avg_fraud_transaction_amount
        
    FROM transaction_metrics tm
)

SELECT
    -- Volume KPIs
    total_transactions,
    unique_users,
    unique_merchants,
    unique_devices,
    
    -- Financial KPIs
    ROUND(total_transaction_amount, 2) AS total_transaction_amount,
    ROUND(avg_transaction_amount, 2) AS avg_transaction_amount,
    ROUND(median_transaction_amount, 2) AS median_transaction_amount,
    
    -- Fraud KPIs
    total_fraud_transactions,
    ROUND(total_fraudulent_amount, 2) AS total_fraudulent_amount,
    total_suspicious_transactions,
    fraud_rate_percentage,
    suspicious_rate_percentage,
    fraud_amount_percentage,
    
    -- Risk KPIs
    ROUND(avg_anomaly_score, 4) AS avg_anomaly_score,
    ROUND(p95_anomaly_score, 4) AS p95_anomaly_score,
    
    -- Loss KPIs
    ROUND(estimated_fraud_loss, 2) AS estimated_fraud_loss,
    ROUND(avg_fraud_transaction_amount, 2) AS avg_fraud_transaction_amount,
    
    -- Time Range
    earliest_transaction,
    latest_transaction,
    DATEDIFF('day', earliest_transaction, latest_transaction) AS data_span_days,
    
    -- Metadata
    CURRENT_TIMESTAMP() AS _generated_at
    
FROM fraud_rate_metrics
