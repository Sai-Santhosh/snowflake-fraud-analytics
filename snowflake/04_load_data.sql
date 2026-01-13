-- =============================================================================
-- Snowflake Setup Script: Data Loading
-- =============================================================================
-- Author: Sai Santhosh V C
-- License: MIT 2026
--
-- Description: Scripts for loading data from S3 into staging tables.
-- =============================================================================

USE DATABASE DEV_FRAUD_DETECTION;
USE SCHEMA PUBLIC;

-- -----------------------------------------------------------------------------
-- List Files in Stage (Verification)
-- -----------------------------------------------------------------------------
LIST @fraud_data_s3_stage;

-- -----------------------------------------------------------------------------
-- Load All Years Data
-- -----------------------------------------------------------------------------

-- Load 2022 data
COPY INTO transactions_staging
FROM @fraud_data_s3_stage/year=2022/
FILE_FORMAT = (TYPE = 'JSON' STRIP_OUTER_ARRAY = TRUE)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = 'CONTINUE'
PURGE = FALSE;

-- Load 2023 data
COPY INTO transactions_staging
FROM @fraud_data_s3_stage/year=2023/
FILE_FORMAT = (TYPE = 'JSON' STRIP_OUTER_ARRAY = TRUE)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = 'CONTINUE'
PURGE = FALSE;

-- Load 2024 data
COPY INTO transactions_staging
FROM @fraud_data_s3_stage/year=2024/
FILE_FORMAT = (TYPE = 'JSON' STRIP_OUTER_ARRAY = TRUE)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = 'CONTINUE'
PURGE = FALSE;

-- -----------------------------------------------------------------------------
-- Verify Data Load
-- -----------------------------------------------------------------------------

-- Check total record count
SELECT COUNT(*) AS total_records FROM transactions_staging;

-- Check records by year
SELECT 
    YEAR(TransactionDate) AS transaction_year,
    COUNT(*) AS record_count
FROM transactions_staging
GROUP BY YEAR(TransactionDate)
ORDER BY transaction_year;

-- Check data quality
SELECT 
    COUNT(*) AS total_records,
    COUNT(DISTINCT TransactionID) AS unique_transactions,
    COUNT(DISTINCT UserID) AS unique_users,
    SUM(CASE WHEN IsFraud = 1 THEN 1 ELSE 0 END) AS fraud_count,
    ROUND(SUM(CASE WHEN IsFraud = 1 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS fraud_rate
FROM transactions_staging;

-- Check for NULL values in critical columns
SELECT 
    'TransactionID' AS column_name, COUNT(*) - COUNT(TransactionID) AS null_count
FROM transactions_staging
UNION ALL
SELECT 'UserID', COUNT(*) - COUNT(UserID) FROM transactions_staging
UNION ALL
SELECT 'TransactionDate', COUNT(*) - COUNT(TransactionDate) FROM transactions_staging
UNION ALL
SELECT 'TransactionAmount', COUNT(*) - COUNT(TransactionAmount) FROM transactions_staging
UNION ALL
SELECT 'IsFraud', COUNT(*) - COUNT(IsFraud) FROM transactions_staging;

-- Sample data preview
SELECT * FROM transactions_staging LIMIT 10;

-- -----------------------------------------------------------------------------
-- Copy Data to Production (After Validation)
-- -----------------------------------------------------------------------------
/*
-- Run this after validating development data

USE DATABASE PROD_FRAUD_DETECTION;
USE SCHEMA PUBLIC;

-- Create production staging table (same structure)
CREATE TABLE IF NOT EXISTS transactions_staging CLONE DEV_FRAUD_DETECTION.PUBLIC.transactions_staging;

-- Or load directly to production
COPY INTO transactions_staging
FROM @fraud_data_s3_stage
FILE_FORMAT = (TYPE = 'JSON' STRIP_OUTER_ARRAY = TRUE)
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = 'CONTINUE';
*/
