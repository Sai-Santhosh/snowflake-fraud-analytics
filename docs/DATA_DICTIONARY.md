# Data Dictionary

## Overview

This document provides detailed descriptions of all data entities, attributes, and their relationships in the Fraud Detection Data Pipeline.

---

## Source Data

### transactions_staging

**Description**: Raw transaction data loaded from AWS S3 into Snowflake staging.

| Column | Data Type | Description | Example |
|--------|-----------|-------------|---------|
| TransactionID | VARCHAR(50) | Unique transaction identifier | txn_0000001 |
| UserID | VARCHAR(50) | User who made the transaction | user_00001 |
| TransactionDate | TIMESTAMP | Date and time of transaction | 2024-01-15 14:30:00 |
| TransactionAmount | FLOAT | Transaction value in USD | 249.99 |
| TransactionType | VARCHAR(50) | Type of transaction | Purchase, Refund, Transfer |
| MerchantID | VARCHAR(100) | Merchant identifier | Amazon |
| Currency | VARCHAR(10) | Currency code | USD |
| TransactionStatus | VARCHAR(50) | Current status | Completed, Under Review |
| DeviceType | VARCHAR(50) | Device used | Mobile, Desktop, Tablet |
| IP_Address | VARCHAR(50) | Origin IP address | 192.168.1.100 |
| DeviceID | VARCHAR(100) | Device identifier | UUID |
| PaymentMethod | VARCHAR(50) | Payment method used | Credit Card, PayPal |
| LocationCoordinates | VARCHAR(100) | Geographic coordinates | 40.7128, -74.0060 |
| SuspiciousFlag | INTEGER | Suspicious activity flag | 0 or 1 |
| IsFraud | INTEGER | Confirmed fraud indicator | 0 or 1 |
| ReviewStatus | VARCHAR(50) | Fraud review status | Approved, Denied, N/A |
| AnomalyScore | FLOAT | Risk score (0-1) | 0.85 |
| TransactionTime | VARCHAR(20) | Time component | 14:30:00 |
| Age | INTEGER | User age | 35 |
| Gender | VARCHAR(20) | User gender | Male, Female, Other |
| AccountCreationDate | TIMESTAMP | Account creation date | 2022-06-15 |
| Location | VARCHAR(100) | User location | New York |
| AccountStatus | VARCHAR(50) | Account status | Active, Suspended, Closed |
| UserProfileCompleteness | FLOAT | Profile completion % | 85.5 |
| PreviousFraudAttempts | INTEGER | Historical fraud count | 0 |

---

## Bronze Layer

### br_fraud_detection_raw_data

**Description**: Minimally transformed raw data with type casting and deduplication.

| Column | Data Type | Description | Derived From |
|--------|-----------|-------------|--------------|
| transaction_id | STRING | Unique identifier | TransactionID |
| user_id | STRING | User identifier | UserID |
| transaction_date | TIMESTAMP | Transaction timestamp | TransactionDate |
| transaction_amount | FLOAT | Amount in USD | TransactionAmount |
| transaction_type | STRING | Transaction type | TransactionType |
| merchant_id | STRING | Merchant identifier | MerchantID |
| currency | STRING | Currency code | Currency |
| transaction_status | STRING | Current status | TransactionStatus |
| device_type | STRING | Device category | DeviceType |
| ip_address | STRING | IP address | IP_Address |
| device_id | STRING | Device UUID | DeviceID |
| payment_method | STRING | Payment type | PaymentMethod |
| location_coordinates | STRING | Lat/Long | LocationCoordinates |
| suspicious_flag | INTEGER | Suspicious flag | SuspiciousFlag |
| is_fraud | INTEGER | Fraud indicator | IsFraud |
| review_status | STRING | Review status | ReviewStatus |
| anomaly_score | FLOAT | Risk score | AnomalyScore |
| transaction_time | STRING | Time component | TransactionTime |
| user_age | INTEGER | User age | Age |
| user_gender | STRING | Gender | Gender |
| account_creation_date | TIMESTAMP | Account created | AccountCreationDate |
| user_location | STRING | Location | Location |
| account_status | STRING | Account status | AccountStatus |
| user_profile_completeness | FLOAT | Profile % | UserProfileCompleteness |
| previous_fraud_attempts | INTEGER | Fraud history | PreviousFraudAttempts |
| _loaded_at | TIMESTAMP | Load timestamp | System generated |
| _batch_id | STRING | Batch identifier | dbt invocation_id |

---

## Silver Layer

### si_users_dimension

**Description**: User dimension table with profile and risk categorization.

| Column | Data Type | Description | Business Logic |
|--------|-----------|-------------|----------------|
| user_id | STRING | Primary key | Unique user identifier |
| age | INTEGER | User age | First recorded age |
| gender | STRING | User gender | First recorded gender |
| account_creation_date | TIMESTAMP | Account created | Earliest date |
| account_status | STRING | Current status | Most recent status |
| profile_completeness | FLOAT | Profile % | Most recent value |
| previous_fraud_attempts | INTEGER | Fraud count | Most recent count |
| location | STRING | User location | Most recent location |
| age_group | STRING | Age category | Derived: Young Adult, Adult, Middle Aged, Senior, Elderly |
| fraud_history_category | STRING | Risk category | Derived: Clean, Low/Medium/High Risk |
| _updated_at | TIMESTAMP | Last update | Max load timestamp |

### si_devices_dimension

**Description**: Device dimension tracking device usage patterns.

| Column | Data Type | Description | Business Logic |
|--------|-----------|-------------|----------------|
| device_id | STRING | Primary key | Unique device UUID |
| device_type | STRING | Device category | First recorded type |
| first_ip_address | STRING | Initial IP | First seen IP |
| last_ip_address | STRING | Latest IP | Most recent IP |
| first_seen_date | TIMESTAMP | First use | Min transaction date |
| last_seen_date | TIMESTAMP | Last use | Max transaction date |
| transaction_count | INTEGER | Total transactions | Count of transactions |
| ip_changed | BOOLEAN | IP change flag | first_ip != last_ip |
| device_age_days | INTEGER | Usage span | last - first seen days |
| _updated_at | TIMESTAMP | Last update | Max load timestamp |

### si_transactions_fact

**Description**: Central fact table with enriched transaction data.

| Column | Data Type | Description | Business Logic |
|--------|-----------|-------------|----------------|
| transaction_id | STRING | Primary key | Unique identifier |
| user_id | STRING | Foreign key | References users dimension |
| device_id | STRING | Foreign key | References devices dimension |
| merchant_id | STRING | Foreign key | Merchant identifier |
| transaction_date | TIMESTAMP | Transaction time | Full timestamp |
| transaction_time | STRING | Time component | HH:MM:SS |
| transaction_amount | FLOAT | Amount USD | Dollar value |
| transaction_type | STRING | Type | Purchase/Refund/Transfer |
| currency | STRING | Currency | Currency code |
| transaction_status | STRING | Status | Current status |
| payment_method | STRING | Payment type | Payment method used |
| location_coordinates | STRING | Coordinates | Lat/Long |
| suspicious_flag | INTEGER | Suspicious | 0 or 1 |
| is_fraud | INTEGER | Fraud confirmed | 0 or 1 |
| anomaly_score | FLOAT | Risk score | 0.0 to 1.0 |
| risk_level | STRING | Risk category | Low/Moderate/High Risk |
| time_of_day | STRING | Time period | Late Night/Morning/Afternoon/Evening/Night |
| is_weekend | BOOLEAN | Weekend flag | Sat/Sun = true |
| amount_category | STRING | Amount bucket | Small/Medium/Large/Very Large |
| account_age_days | INTEGER | Account age | Days since creation |
| transaction_year | INTEGER | Year | Extracted year |
| transaction_month_num | INTEGER | Month | 1-12 |
| day_of_week | INTEGER | Day | 0-6 (Sun-Sat) |
| transaction_hour | INTEGER | Hour | 0-23 |
| _loaded_at | TIMESTAMP | Load time | System timestamp |
| _batch_id | STRING | Batch ID | dbt invocation |

---

## Gold Layer

### go_fraud_detection_metrics

**Description**: Executive-level KPIs for fraud detection dashboard.

| Column | Data Type | Description |
|--------|-----------|-------------|
| total_transactions | INTEGER | Total transaction count |
| unique_users | INTEGER | Distinct user count |
| unique_merchants | INTEGER | Distinct merchant count |
| unique_devices | INTEGER | Distinct device count |
| total_transaction_amount | FLOAT | Sum of all amounts |
| avg_transaction_amount | FLOAT | Mean amount |
| median_transaction_amount | FLOAT | Median amount |
| total_fraud_transactions | INTEGER | Confirmed fraud count |
| total_fraudulent_amount | FLOAT | Sum of fraud amounts |
| total_suspicious_transactions | INTEGER | Suspicious count |
| fraud_rate_percentage | FLOAT | Fraud % |
| suspicious_rate_percentage | FLOAT | Suspicious % |
| fraud_amount_percentage | FLOAT | Fraud amount % |
| avg_anomaly_score | FLOAT | Mean anomaly score |
| p95_anomaly_score | FLOAT | 95th percentile score |
| estimated_fraud_loss | FLOAT | Total fraud loss |
| avg_fraud_transaction_amount | FLOAT | Mean fraud amount |
| earliest_transaction | TIMESTAMP | Data start |
| latest_transaction | TIMESTAMP | Data end |
| data_span_days | INTEGER | Data range days |
| _generated_at | TIMESTAMP | Generation time |

### go_user_behavior_analytics

**Description**: Comprehensive user risk profiling and behavior metrics.

| Column | Data Type | Description |
|--------|-----------|-------------|
| user_id | STRING | Primary key |
| total_transactions | INTEGER | User transaction count |
| fraud_transactions | INTEGER | User fraud count |
| suspicious_transactions | INTEGER | Suspicious count |
| fraud_rate | FLOAT | User fraud % |
| total_amount | FLOAT | Total spend |
| avg_transaction_amount | FLOAT | Mean transaction |
| max_transaction_amount | FLOAT | Highest transaction |
| stddev_transaction_amount | FLOAT | Amount variability |
| unique_devices | INTEGER | Devices used |
| unique_ip_addresses | INTEGER | IPs used |
| device_velocity | FLOAT | Devices per transaction |
| ip_velocity | FLOAT | IPs per transaction |
| first_transaction_date | TIMESTAMP | First activity |
| last_transaction_date | TIMESTAMP | Last activity |
| active_days | INTEGER | Days with transactions |
| account_activity_span | INTEGER | First to last days |
| transactions_per_active_day | FLOAT | Activity rate |
| unique_locations | INTEGER | Locations used |
| payment_methods_used | INTEGER | Payment variety |
| unique_merchants | INTEGER | Merchant variety |
| weekend_transactions | INTEGER | Weekend activity |
| late_night_transactions | INTEGER | Late night count |
| very_large_transactions | INTEGER | Large transaction count |
| avg_anomaly_score | FLOAT | Mean risk score |
| max_anomaly_score | FLOAT | Highest risk score |
| behavioral_risk_score | FLOAT | Composite risk (0-100) |
| risk_category | STRING | Risk classification |
| _updated_at | TIMESTAMP | Last update |

### go_merchant_risk_scores

**Description**: Merchant risk assessment and performance metrics.

| Column | Data Type | Description |
|--------|-----------|-------------|
| merchant_id | STRING | Primary key |
| total_transactions | INTEGER | Transaction count |
| unique_customers | INTEGER | Customer count |
| active_days | INTEGER | Operating days |
| transactions_per_day | FLOAT | Daily volume |
| total_revenue | FLOAT | Total amount processed |
| avg_transaction_amount | FLOAT | Mean transaction |
| stddev_transaction_amount | FLOAT | Amount variability |
| revenue_per_day | FLOAT | Daily revenue |
| fraud_transactions | INTEGER | Fraud count |
| fraudulent_amount | FLOAT | Fraud amount |
| suspicious_transactions | INTEGER | Suspicious count |
| fraud_rate | FLOAT | Fraud % |
| fraud_revenue_percentage | FLOAT | Fraud amount % |
| suspicious_rate | FLOAT | Suspicious % |
| avg_anomaly_score | FLOAT | Mean anomaly |
| max_anomaly_score | FLOAT | Max anomaly |
| p95_anomaly_score | FLOAT | 95th percentile |
| merchant_risk_score | FLOAT | Composite risk (0-100) |
| risk_tier | STRING | Risk classification |
| first_transaction_date | TIMESTAMP | Started |
| last_transaction_date | TIMESTAMP | Latest |
| operational_days | INTEGER | Operating span |
| _updated_at | TIMESTAMP | Last update |

### go_realtime_fraud_alerts

**Description**: Priority-based fraud alerts for investigation.

| Column | Data Type | Description |
|--------|-----------|-------------|
| alert_id | STRING | Primary key (=transaction_id) |
| transaction_id | STRING | Transaction reference |
| alert_priority | STRING | P0-P4 classification |
| recommended_action | STRING | Suggested response |
| anomaly_score | FLOAT | Risk score |
| risk_level | STRING | Risk category |
| risk_factors | ARRAY | Contributing factors |
| transaction_date | TIMESTAMP | Transaction time |
| transaction_time | STRING | Time component |
| transaction_amount | FLOAT | Amount |
| transaction_type | STRING | Type |
| payment_method | STRING | Payment type |
| user_id | STRING | User reference |
| merchant_id | STRING | Merchant reference |
| device_id | STRING | Device reference |
| ip_address | STRING | IP address |
| user_location | STRING | Location |
| location_coordinates | STRING | Coordinates |
| user_age | INTEGER | User age |
| account_status | STRING | Account status |
| previous_fraud_attempts | INTEGER | Prior fraud |
| account_age_days | INTEGER | Account age |
| time_of_day | STRING | Time period |
| is_weekend | BOOLEAN | Weekend flag |
| suspicious_flag | INTEGER | Suspicious |
| is_fraud | INTEGER | Confirmed fraud |
| alert_generated_at | TIMESTAMP | Alert creation |
| transaction_loaded_at | TIMESTAMP | Data load time |

### go_ml_feature_store

**Description**: ML-ready features for fraud prediction models.

| Column | Data Type | Description |
|--------|-----------|-------------|
| transaction_id | STRING | Primary key |
| transaction_amount | FLOAT | Raw amount |
| amount_bucket | INTEGER | Amount category (1-4) |
| transaction_type_encoded | INTEGER | Type encoding (1-3) |
| payment_method_encoded | INTEGER | Payment encoding (1-4) |
| device_type_encoded | INTEGER | Device encoding (1-3) |
| time_of_day_encoded | INTEGER | Time encoding (1-5) |
| is_weekend_flag | INTEGER | Weekend (0/1) |
| anomaly_score | FLOAT | Risk score |
| suspicious_flag | INTEGER | Suspicious (0/1) |
| user_age | INTEGER | User age |
| previous_fraud_attempts | INTEGER | Prior fraud |
| account_age_days | INTEGER | Account age |
| user_total_transactions | INTEGER | User history |
| user_fraud_transactions | INTEGER | User fraud count |
| user_fraud_rate | FLOAT | User fraud % |
| user_avg_amount | FLOAT | User mean amount |
| user_stddev_amount | FLOAT | User amount variability |
| user_unique_devices | INTEGER | User devices |
| user_unique_ips | INTEGER | User IPs |
| user_risk_score | FLOAT | User risk |
| user_activity_rate | FLOAT | User activity |
| amount_zscore | FLOAT | Amount deviation |
| merchant_total_transactions | INTEGER | Merchant volume |
| merchant_fraud_transactions | INTEGER | Merchant fraud |
| merchant_fraud_rate | FLOAT | Merchant fraud % |
| merchant_avg_amount | FLOAT | Merchant mean |
| merchant_avg_anomaly | FLOAT | Merchant anomaly |
| merchant_risk_score | FLOAT | Merchant risk |
| combined_risk_score | FLOAT | Weighted risk |
| is_fraud | INTEGER | Target variable (0/1) |
| transaction_date | TIMESTAMP | Transaction time |
| user_id | STRING | User reference |
| merchant_id | STRING | Merchant reference |
| _feature_generated_at | TIMESTAMP | Feature creation |

---

*Author: Sai Santhosh V C | License: MIT 2026*
