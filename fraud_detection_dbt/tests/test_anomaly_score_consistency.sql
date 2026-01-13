/*
=============================================================================
Custom Test: Anomaly Score Consistency
=============================================================================
Description: 
    Validates that fraud transactions have appropriately high anomaly scores.
    Confirmed fraud should typically have anomaly score > 0.5.

Author: Sai Santhosh V C
License: MIT 2026
=============================================================================
*/

SELECT
    transaction_id,
    anomaly_score,
    is_fraud,
    'Fraud transaction with unexpectedly low anomaly score' AS validation_error
FROM {{ ref('si_transactions_fact') }}
WHERE is_fraud = 1 AND anomaly_score < 0.3
