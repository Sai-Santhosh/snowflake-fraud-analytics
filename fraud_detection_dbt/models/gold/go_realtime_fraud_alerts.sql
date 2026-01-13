{{
    config(
        materialized='incremental',
        unique_key='transaction_id',
        tags=['gold', 'realtime', 'alerts']
    )
}}

/*
=============================================================================
Gold Layer: Real-Time Fraud Alerts
=============================================================================
Description: 
    Real-time fraud detection alerts for transactions that exceed risk
    thresholds. Used for immediate fraud prevention and investigation.

Author: Sai Santhosh V C
License: MIT 2026

Use Cases:
    - Real-time Fraud Monitoring
    - Alert Dashboard
    - Investigation Queue
=============================================================================
*/

WITH high_risk_transactions AS (
    SELECT
        -- Transaction Details
        transaction_id,
        user_id,
        merchant_id,
        device_id,
        
        -- Transaction Info
        transaction_date,
        transaction_time,
        transaction_amount,
        transaction_type,
        payment_method,
        
        -- Location Info
        ip_address,
        user_location,
        location_coordinates,
        
        -- Risk Indicators
        anomaly_score,
        suspicious_flag,
        is_fraud,
        risk_level,
        
        -- User Context
        user_age,
        account_status,
        previous_fraud_attempts,
        account_age_days,
        
        -- Temporal Context
        time_of_day,
        is_weekend,
        
        -- Metadata
        _loaded_at
        
    FROM {{ ref('si_transactions_fact') }}
    WHERE 
        -- Include transactions that are high risk or confirmed fraud
        anomaly_score > {{ var('moderate_risk_threshold', 0.5) }}
        OR is_fraud = 1
        
    {% if is_incremental() %}
        AND transaction_id > (SELECT COALESCE(MAX(transaction_id), '') FROM {{ this }})
    {% endif %}
),

enriched_alerts AS (
    SELECT
        hrt.*,
        
        -- Alert Priority Calculation
        CASE
            WHEN hrt.is_fraud = 1 THEN 'P0 - Confirmed Fraud'
            WHEN hrt.anomaly_score > {{ var('high_risk_threshold', 0.8) }} THEN 'P1 - Critical Alert'
            WHEN hrt.anomaly_score > {{ var('moderate_risk_threshold', 0.5) }} 
                 AND hrt.previous_fraud_attempts > 0 THEN 'P1 - Critical Alert'
            WHEN hrt.anomaly_score > 0.7 THEN 'P2 - High Alert'
            WHEN hrt.anomaly_score > {{ var('moderate_risk_threshold', 0.5) }} THEN 'P3 - Medium Alert'
            ELSE 'P4 - Low Alert'
        END AS alert_priority,
        
        -- Risk Factors (for investigation)
        ARRAY_CONSTRUCT_COMPACT(
            CASE WHEN hrt.anomaly_score > {{ var('high_risk_threshold', 0.8) }} 
                 THEN 'High Anomaly Score' END,
            CASE WHEN hrt.previous_fraud_attempts > 0 
                 THEN 'Previous Fraud History' END,
            CASE WHEN hrt.time_of_day = 'Late Night' 
                 THEN 'Late Night Transaction' END,
            CASE WHEN hrt.transaction_amount > 500 
                 THEN 'Large Transaction Amount' END,
            CASE WHEN hrt.account_age_days < 30 
                 THEN 'New Account' END,
            CASE WHEN hrt.account_status = 'Suspended' 
                 THEN 'Suspended Account' END
        ) AS risk_factors,
        
        -- Recommended Action
        CASE
            WHEN hrt.is_fraud = 1 THEN 'Block & Investigate'
            WHEN hrt.anomaly_score > {{ var('high_risk_threshold', 0.8) }} THEN 'Immediate Review'
            WHEN hrt.anomaly_score > 0.7 THEN 'Priority Review'
            ELSE 'Standard Review'
        END AS recommended_action,
        
        -- Alert Timestamp
        CURRENT_TIMESTAMP() AS alert_generated_at
        
    FROM high_risk_transactions hrt
)

SELECT
    -- Alert Identification
    transaction_id AS alert_id,
    transaction_id,
    alert_priority,
    recommended_action,
    
    -- Risk Assessment
    ROUND(anomaly_score, 4) AS anomaly_score,
    risk_level,
    risk_factors,
    
    -- Transaction Details
    transaction_date,
    transaction_time,
    ROUND(transaction_amount, 2) AS transaction_amount,
    transaction_type,
    payment_method,
    
    -- Entity References
    user_id,
    merchant_id,
    device_id,
    
    -- Location Context
    ip_address,
    user_location,
    location_coordinates,
    
    -- User Context
    user_age,
    account_status,
    previous_fraud_attempts,
    account_age_days,
    
    -- Temporal Context
    time_of_day,
    is_weekend,
    
    -- Fraud Status
    suspicious_flag,
    is_fraud,
    
    -- Metadata
    alert_generated_at,
    _loaded_at AS transaction_loaded_at

FROM enriched_alerts
ORDER BY 
    CASE alert_priority
        WHEN 'P0 - Confirmed Fraud' THEN 1
        WHEN 'P1 - Critical Alert' THEN 2
        WHEN 'P2 - High Alert' THEN 3
        WHEN 'P3 - Medium Alert' THEN 4
        ELSE 5
    END,
    anomaly_score DESC
