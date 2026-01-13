/*
=============================================================================
Custom Test: Age Range Validation
=============================================================================
Description: 
    Validates that user ages are within acceptable range (18-75).
    Returns records that violate this constraint.

Author: Sai Santhosh V C
License: MIT 2026
=============================================================================
*/

SELECT
    user_id,
    age,
    'Age out of valid range (18-75)' AS validation_error
FROM {{ ref('si_users_dimension') }}
WHERE age < 18 OR age > 75
