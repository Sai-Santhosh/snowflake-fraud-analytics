/*
=============================================================================
Custom Test: Transaction Amount Range Validation
=============================================================================
Description: 
    Validates that transaction amounts are within expected range ($1-$1000).
    Returns records that violate this constraint.

Author: Sai Santhosh V C
License: MIT 2026
=============================================================================
*/

SELECT
    transaction_id,
    transaction_amount,
    'Transaction amount out of expected range ($1-$1000)' AS validation_error
FROM {{ ref('si_transactions_fact') }}
WHERE transaction_amount < 1.0 OR transaction_amount > 1000.0
