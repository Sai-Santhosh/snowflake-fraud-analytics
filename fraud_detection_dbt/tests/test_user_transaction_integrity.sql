/*
=============================================================================
Custom Test: User Transaction Integrity
=============================================================================
Description: 
    Validates referential integrity between transactions and users.
    All transactions should have valid user references.

Author: Sai Santhosh V C
License: MIT 2026
=============================================================================
*/

SELECT
    t.transaction_id,
    t.user_id,
    'Transaction references non-existent user' AS validation_error
FROM {{ ref('si_transactions_fact') }} t
LEFT JOIN {{ ref('si_users_dimension') }} u ON t.user_id = u.user_id
WHERE u.user_id IS NULL
