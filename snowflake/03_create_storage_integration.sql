-- =============================================================================
-- Snowflake Setup Script: Storage Integration (AWS S3)
-- =============================================================================
-- Author: Sai Santhosh V C
-- License: MIT 2026
--
-- Description: Creates storage integration for secure S3 access.
--              Requires ACCOUNTADMIN privileges.
-- =============================================================================

-- Note: This script must be run by ACCOUNTADMIN

-- -----------------------------------------------------------------------------
-- Create Storage Integration
-- -----------------------------------------------------------------------------
CREATE STORAGE INTEGRATION IF NOT EXISTS fraud_detection_s3_integration
    TYPE = EXTERNAL_STAGE
    STORAGE_PROVIDER = 'S3'
    ENABLED = TRUE
    STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::YOUR_AWS_ACCOUNT:role/snowflake-s3-role'
    STORAGE_ALLOWED_LOCATIONS = (
        's3://fraud-detection-raw-data/',
        's3://fraud-detection-processed/'
    )
    COMMENT = 'Storage integration for fraud detection S3 buckets';

-- -----------------------------------------------------------------------------
-- Describe Integration (for AWS trust policy setup)
-- -----------------------------------------------------------------------------
-- Run this command and use the output to configure your AWS IAM role
DESC INTEGRATION fraud_detection_s3_integration;

/*
The DESC command will return:
- STORAGE_AWS_IAM_USER_ARN: The Snowflake IAM user ARN
- STORAGE_AWS_EXTERNAL_ID: The external ID for the trust policy

Use these values in your AWS IAM role trust policy:
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "AWS": "<STORAGE_AWS_IAM_USER_ARN>"
      },
      "Action": "sts:AssumeRole",
      "Condition": {
        "StringEquals": {
          "sts:ExternalId": "<STORAGE_AWS_EXTERNAL_ID>"
        }
      }
    }
  ]
}
*/

-- -----------------------------------------------------------------------------
-- Grant Integration Usage
-- -----------------------------------------------------------------------------
GRANT USAGE ON INTEGRATION fraud_detection_s3_integration TO ROLE SYSADMIN;

-- -----------------------------------------------------------------------------
-- Create Stage Using Integration
-- -----------------------------------------------------------------------------
USE DATABASE DEV_FRAUD_DETECTION;
USE SCHEMA PUBLIC;

CREATE STAGE IF NOT EXISTS fraud_data_s3_stage
    STORAGE_INTEGRATION = fraud_detection_s3_integration
    URL = 's3://fraud-detection-raw-data/raw_data/'
    FILE_FORMAT = (TYPE = 'JSON' STRIP_OUTER_ARRAY = TRUE)
    COMMENT = 'Secure S3 stage using storage integration';
