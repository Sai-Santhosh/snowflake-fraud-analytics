-- =============================================================================
-- Snowflake Setup Script: Staging Table Creation
-- =============================================================================
-- Author: Sai Santhosh V C
-- License: MIT 2026
--
-- Description: Creates the staging table for raw transaction data loaded
--              from AWS S3.
-- =============================================================================

-- Use appropriate database (change for production)
USE DATABASE DEV_FRAUD_DETECTION;
USE SCHEMA PUBLIC;

-- -----------------------------------------------------------------------------
-- Create Staging Table
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS transactions_staging (
    -- Transaction Identifiers
    TransactionID VARCHAR(50) NOT NULL,
    UserID VARCHAR(50) NOT NULL,
    
    -- Transaction Details
    TransactionDate TIMESTAMP_NTZ,
    TransactionAmount FLOAT,
    TransactionType VARCHAR(50),
    MerchantID VARCHAR(100),
    Currency VARCHAR(10),
    TransactionStatus VARCHAR(50),
    
    -- Device & Network Information
    DeviceType VARCHAR(50),
    IP_Address VARCHAR(50),
    DeviceID VARCHAR(100),
    
    -- Payment Information
    PaymentMethod VARCHAR(50),
    LocationCoordinates VARCHAR(100),
    
    -- Fraud Indicators
    SuspiciousFlag INTEGER,
    IsFraud INTEGER,
    ReviewStatus VARCHAR(50),
    AnomalyScore FLOAT,
    
    -- Temporal Information
    TransactionTime VARCHAR(20),
    
    -- User Demographics
    Age INTEGER,
    Gender VARCHAR(20),
    AccountCreationDate TIMESTAMP_NTZ,
    Location VARCHAR(100),
    AccountStatus VARCHAR(50),
    
    -- User Profile Metrics
    UserProfileCompleteness FLOAT,
    PreviousFraudAttempts INTEGER,
    
    -- Metadata
    _loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    _source_file VARCHAR(500)
)
COMMENT = 'Staging table for raw transaction data from S3';

-- Create clustered index for performance
ALTER TABLE transactions_staging CLUSTER BY (TransactionDate, UserID);

-- -----------------------------------------------------------------------------
-- Create File Format for JSON Data
-- -----------------------------------------------------------------------------
CREATE FILE FORMAT IF NOT EXISTS json_format
    TYPE = 'JSON'
    COMPRESSION = 'AUTO'
    STRIP_OUTER_ARRAY = TRUE
    ENABLE_OCTAL = FALSE
    ALLOW_DUPLICATE = FALSE
    STRIP_NULL_VALUES = FALSE
    IGNORE_UTF8_ERRORS = FALSE;

-- -----------------------------------------------------------------------------
-- Create External Stage for S3
-- -----------------------------------------------------------------------------
-- Note: Replace with your actual S3 bucket and credentials

CREATE STAGE IF NOT EXISTS fraud_detection_stage
    URL = 's3://fraud-detection-raw-data/raw_data/'
    -- For AWS credentials, use one of the following:
    -- Option 1: IAM Role (recommended)
    -- STORAGE_INTEGRATION = your_storage_integration
    -- Option 2: Access Keys (less secure)
    -- CREDENTIALS = (AWS_KEY_ID = 'your_key' AWS_SECRET_KEY = 'your_secret')
    FILE_FORMAT = json_format
    COMMENT = 'External stage for S3 fraud detection data';

-- -----------------------------------------------------------------------------
-- Sample COPY Command (Run after stage is configured)
-- -----------------------------------------------------------------------------
/*
-- Load data from S3 partitions
COPY INTO transactions_staging
FROM @fraud_detection_stage/year=2024/
FILE_FORMAT = (FORMAT_NAME = 'json_format')
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
ON_ERROR = 'CONTINUE';

-- Verify load
SELECT COUNT(*) FROM transactions_staging;
SELECT * FROM transactions_staging LIMIT 10;
*/
