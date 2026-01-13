{{
    config(
        materialized='incremental',
        unique_key='merchant_id',
        tags=['gold', 'analytics', 'merchants']
    )
}}

/*
=============================================================================
Gold Layer: Merchant Risk Scores
=============================================================================
Description: 
    Risk assessment metrics for merchants based on transaction patterns
    and fraud history. Used for merchant monitoring and partnership decisions.

Author: Sai Santhosh V C
License: MIT 2026

Use Cases:
    - Merchant Risk Assessment
    - Partnership Evaluation
    - Fraud Pattern Analysis
=============================================================================
*/

WITH merchant_transactions AS (
    SELECT
        merchant_id,
        
        -- Transaction Volume
        COUNT(transaction_id) AS total_transactions,
        COUNT(DISTINCT user_id) AS unique_customers,
        COUNT(DISTINCT DATE_TRUNC('day', transaction_date)) AS active_days,
        
        -- Financial Metrics
        SUM(transaction_amount) AS total_revenue,
        AVG(transaction_amount) AS avg_transaction_amount,
        STDDEV(transaction_amount) AS stddev_transaction_amount,
        
        -- Fraud Metrics
        COUNT(CASE WHEN is_fraud = 1 THEN 1 END) AS fraud_transactions,
        SUM(CASE WHEN is_fraud = 1 THEN transaction_amount ELSE 0 END) AS fraudulent_amount,
        COUNT(CASE WHEN suspicious_flag = 1 THEN 1 END) AS suspicious_transactions,
        
        -- Risk Indicators
        AVG(anomaly_score) AS avg_anomaly_score,
        MAX(anomaly_score) AS max_anomaly_score,
        PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY anomaly_score) AS p95_anomaly_score,
        
        -- Time Range
        MIN(transaction_date) AS first_transaction_date,
        MAX(transaction_date) AS last_transaction_date,
        
        -- Metadata
        MAX(_loaded_at) AS _updated_at
        
    FROM {{ ref('si_transactions_fact') }}
    {% if is_incremental() %}
        WHERE _loaded_at > (SELECT COALESCE(MAX(_updated_at), '1900-01-01') FROM {{ this }})
    {% endif %}
    GROUP BY merchant_id
),

merchant_risk_calc AS (
    SELECT
        mt.*,
        
        -- Calculated Rates
        ROUND(
            (mt.fraud_transactions::FLOAT / NULLIF(mt.total_transactions, 0)) * 100, 
            4
        ) AS fraud_rate,
        
        ROUND(
            (mt.fraudulent_amount / NULLIF(mt.total_revenue, 0)) * 100, 
            4
        ) AS fraud_revenue_percentage,
        
        ROUND(
            (mt.suspicious_transactions::FLOAT / NULLIF(mt.total_transactions, 0)) * 100, 
            4
        ) AS suspicious_rate,
        
        -- Performance Metrics
        ROUND(
            mt.total_transactions::FLOAT / NULLIF(mt.active_days, 0), 
            2
        ) AS transactions_per_day,
        
        ROUND(
            mt.total_revenue / NULLIF(mt.active_days, 0), 
            2
        ) AS revenue_per_day,
        
        -- Merchant Risk Score
        ROUND(
            (
                -- Fraud rate weight (0-40)
                LEAST((mt.fraud_transactions::FLOAT / NULLIF(mt.total_transactions, 0)) * 400, 40) +
                -- Average anomaly weight (0-25)
                mt.avg_anomaly_score * 25 +
                -- P95 anomaly weight (0-20)
                mt.p95_anomaly_score * 20 +
                -- Suspicious rate weight (0-15)
                LEAST((mt.suspicious_transactions::FLOAT / NULLIF(mt.total_transactions, 0)) * 150, 15)
            ), 
            2
        ) AS merchant_risk_score
        
    FROM merchant_transactions mt
)

SELECT
    merchant_id,
    
    -- Volume Metrics
    total_transactions,
    unique_customers,
    active_days,
    ROUND(transactions_per_day, 2) AS transactions_per_day,
    
    -- Financial Metrics
    ROUND(total_revenue, 2) AS total_revenue,
    ROUND(avg_transaction_amount, 2) AS avg_transaction_amount,
    ROUND(COALESCE(stddev_transaction_amount, 0), 2) AS stddev_transaction_amount,
    ROUND(revenue_per_day, 2) AS revenue_per_day,
    
    -- Fraud Metrics
    fraud_transactions,
    ROUND(fraudulent_amount, 2) AS fraudulent_amount,
    suspicious_transactions,
    ROUND(fraud_rate, 4) AS fraud_rate,
    ROUND(fraud_revenue_percentage, 4) AS fraud_revenue_percentage,
    ROUND(suspicious_rate, 4) AS suspicious_rate,
    
    -- Risk Metrics
    ROUND(avg_anomaly_score, 4) AS avg_anomaly_score,
    ROUND(max_anomaly_score, 4) AS max_anomaly_score,
    ROUND(p95_anomaly_score, 4) AS p95_anomaly_score,
    merchant_risk_score,
    
    -- Risk Category
    CASE
        WHEN merchant_risk_score >= 60 THEN 'Critical'
        WHEN merchant_risk_score >= 40 THEN 'High'
        WHEN merchant_risk_score >= 20 THEN 'Medium'
        WHEN merchant_risk_score >= 5 THEN 'Low'
        ELSE 'Minimal'
    END AS risk_tier,
    
    -- Operational Period
    first_transaction_date,
    last_transaction_date,
    DATEDIFF('day', first_transaction_date, last_transaction_date) AS operational_days,
    
    -- Metadata
    _updated_at

FROM merchant_risk_calc
