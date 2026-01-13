-- =============================================================================
-- Snowflake Setup Script: Database Creation
-- =============================================================================
-- Author: Sai Santhosh V C
-- License: MIT 2026
--
-- Description: Creates development and production databases for the fraud
--              detection pipeline.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Development Database
-- -----------------------------------------------------------------------------
CREATE DATABASE IF NOT EXISTS DEV_FRAUD_DETECTION
    COMMENT = 'Development environment for fraud detection pipeline';

-- Create schemas
USE DATABASE DEV_FRAUD_DETECTION;

CREATE SCHEMA IF NOT EXISTS PUBLIC
    COMMENT = 'Default schema for staging data';

CREATE SCHEMA IF NOT EXISTS BRONZE
    COMMENT = 'Bronze layer - raw data ingestion';

CREATE SCHEMA IF NOT EXISTS SILVER
    COMMENT = 'Silver layer - cleaned and transformed data';

CREATE SCHEMA IF NOT EXISTS GOLD
    COMMENT = 'Gold layer - business-ready analytics';

CREATE SCHEMA IF NOT EXISTS SEEDS
    COMMENT = 'Seed data for reference tables';

CREATE SCHEMA IF NOT EXISTS SNAPSHOTS
    COMMENT = 'SCD Type 2 snapshots';

-- -----------------------------------------------------------------------------
-- Production Database
-- -----------------------------------------------------------------------------
CREATE DATABASE IF NOT EXISTS PROD_FRAUD_DETECTION
    COMMENT = 'Production environment for fraud detection pipeline';

-- Create schemas
USE DATABASE PROD_FRAUD_DETECTION;

CREATE SCHEMA IF NOT EXISTS PUBLIC
    COMMENT = 'Default schema for staging data';

CREATE SCHEMA IF NOT EXISTS BRONZE
    COMMENT = 'Bronze layer - raw data ingestion';

CREATE SCHEMA IF NOT EXISTS SILVER
    COMMENT = 'Silver layer - cleaned and transformed data';

CREATE SCHEMA IF NOT EXISTS GOLD
    COMMENT = 'Gold layer - business-ready analytics';

CREATE SCHEMA IF NOT EXISTS SEEDS
    COMMENT = 'Seed data for reference tables';

CREATE SCHEMA IF NOT EXISTS SNAPSHOTS
    COMMENT = 'SCD Type 2 snapshots';

-- -----------------------------------------------------------------------------
-- Grant Permissions
-- -----------------------------------------------------------------------------
-- Note: Adjust role names according to your organization's setup

-- Development permissions
GRANT USAGE ON DATABASE DEV_FRAUD_DETECTION TO ROLE SYSADMIN;
GRANT ALL PRIVILEGES ON ALL SCHEMAS IN DATABASE DEV_FRAUD_DETECTION TO ROLE SYSADMIN;

-- Production permissions (more restrictive)
GRANT USAGE ON DATABASE PROD_FRAUD_DETECTION TO ROLE SYSADMIN;
GRANT ALL PRIVILEGES ON ALL SCHEMAS IN DATABASE PROD_FRAUD_DETECTION TO ROLE SYSADMIN;

-- Read-only access for analysts
-- GRANT USAGE ON DATABASE PROD_FRAUD_DETECTION TO ROLE ANALYST;
-- GRANT USAGE ON SCHEMA PROD_FRAUD_DETECTION.GOLD TO ROLE ANALYST;
-- GRANT SELECT ON ALL TABLES IN SCHEMA PROD_FRAUD_DETECTION.GOLD TO ROLE ANALYST;
