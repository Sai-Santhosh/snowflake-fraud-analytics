# Architecture Documentation

## System Architecture Overview

This document provides detailed technical architecture documentation for the Fraud Detection Data Pipeline.

## Data Architecture

### Medallion Architecture

The pipeline follows the Medallion Architecture pattern (also known as Delta Architecture), which organizes data into three distinct layers:

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           DATA LAYERS                                    │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│   ┌───────────────────────────────────────────────────────────────┐    │
│   │                        GOLD LAYER                              │    │
│   │   Business-Ready Analytics & ML Features                       │    │
│   │   • Aggregated metrics and KPIs                               │    │
│   │   • User risk profiles                                         │    │
│   │   • Merchant risk scores                                       │    │
│   │   • ML feature store                                           │    │
│   │   • Real-time fraud alerts                                     │    │
│   └───────────────────────────────────────────────────────────────┘    │
│                              ▲                                          │
│   ┌───────────────────────────────────────────────────────────────┐    │
│   │                       SILVER LAYER                             │    │
│   │   Cleaned, Conformed, and Enriched Data                        │    │
│   │   • Dimension tables (Users, Devices)                          │    │
│   │   • Fact table (Transactions)                                  │    │
│   │   • Derived fields and categorizations                         │    │
│   │   • Referential integrity maintained                           │    │
│   └───────────────────────────────────────────────────────────────┘    │
│                              ▲                                          │
│   ┌───────────────────────────────────────────────────────────────┐    │
│   │                       BRONZE LAYER                             │    │
│   │   Raw Data with Minimal Transformations                        │    │
│   │   • Type casting to appropriate data types                     │    │
│   │   • Column renaming (snake_case)                              │    │
│   │   • Deduplication                                              │    │
│   │   • Audit metadata (load timestamp, batch ID)                  │    │
│   └───────────────────────────────────────────────────────────────┘    │
│                              ▲                                          │
│   ┌───────────────────────────────────────────────────────────────┐    │
│   │                      SOURCE DATA                               │    │
│   │   AWS S3 → Snowflake Staging                                   │    │
│   └───────────────────────────────────────────────────────────────┘    │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

### Benefits of Medallion Architecture

1. **Data Quality Progression**: Each layer adds quality and business value
2. **Debugging**: Easy to trace issues back to source
3. **Reprocessing**: Can rebuild downstream layers from upstream
4. **Performance**: Gold layer optimized for query patterns
5. **Governance**: Clear data lineage and transformation logic

## Infrastructure Architecture

### Cloud Components

```
┌──────────────────────────────────────────────────────────────────────┐
│                        AWS + SNOWFLAKE INTEGRATION                    │
├──────────────────────────────────────────────────────────────────────┤
│                                                                       │
│    ┌─────────────┐         ┌─────────────┐         ┌─────────────┐  │
│    │   AWS S3    │◄───────▶│  Snowflake  │◄───────▶│   dbt       │  │
│    │             │         │   External  │         │   Cloud/    │  │
│    │ Raw JSON    │         │    Stage    │         │   Core      │  │
│    │ Partitioned │         │             │         │             │  │
│    │ by Year     │         │   COPY INTO │         │  Transform  │  │
│    └─────────────┘         └─────────────┘         └─────────────┘  │
│           │                       │                       │          │
│           │                       ▼                       │          │
│           │               ┌─────────────┐                │          │
│           │               │  Snowflake  │                │          │
│           └──────────────▶│  Warehouse  │◄───────────────┘          │
│                           │             │                            │
│                           │ DEV / PROD  │                            │
│                           │  Databases  │                            │
│                           └─────────────┘                            │
│                                  │                                    │
│                                  ▼                                    │
│                           ┌─────────────┐                            │
│                           │  Power BI   │                            │
│                           │  Dashboard  │                            │
│                           └─────────────┘                            │
│                                                                       │
└──────────────────────────────────────────────────────────────────────┘
```

### Data Flow Details

1. **Data Generation**: Python script generates synthetic fraud data
2. **S3 Storage**: Data partitioned by year (year=2022, year=2023, etc.)
3. **Snowflake Ingestion**: COPY INTO command loads data to staging
4. **dbt Transformation**: Models transform data through layers
5. **Visualization**: Power BI connects to Gold layer

## Security Architecture

### Authentication Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                    SECURITY ARCHITECTURE                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│    GitHub Secrets              Environment Variables             │
│    ┌──────────────┐           ┌──────────────────┐              │
│    │ SNOWFLAKE_   │──────────▶│ profiles.yml     │              │
│    │ ACCOUNT      │           │                  │              │
│    │ USER         │           │ {{ env_var() }} │              │
│    │ PASSWORD     │           │                  │              │
│    │ ROLE         │           └────────┬─────────┘              │
│    │ WAREHOUSE    │                    │                         │
│    └──────────────┘                    ▼                         │
│                               ┌──────────────────┐              │
│                               │    Snowflake     │              │
│                               │                  │              │
│                               │ Role-Based       │              │
│                               │ Access Control   │              │
│                               └──────────────────┘              │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### Access Control

| Role | Database | Permissions |
|------|----------|-------------|
| SYSADMIN | DEV_FRAUD_DETECTION | FULL |
| SYSADMIN | PROD_FRAUD_DETECTION | FULL |
| ANALYST | PROD_FRAUD_DETECTION.GOLD | SELECT |
| SERVICE | Both | READ/WRITE |

## CI/CD Architecture

### Pipeline Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                     CI/CD PIPELINE                               │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   PR to master          Push to dev           Push to master    │
│        │                     │                      │            │
│        ▼                     ▼                      ▼            │
│   ┌─────────┐          ┌─────────┐           ┌─────────┐       │
│   │  Lint   │          │  Lint   │           │  Lint   │       │
│   └────┬────┘          └────┬────┘           └────┬────┘       │
│        │                    │                     │             │
│        ▼                    ▼                     ▼             │
│   ┌─────────┐          ┌─────────┐           ┌─────────┐       │
│   │  Test   │          │  Test   │           │  Test   │       │
│   │  (Dev)  │          │  (Dev)  │           │  (Dev)  │       │
│   └────┬────┘          └─────────┘           └────┬────┘       │
│        │                                          │             │
│        ▼                                          ▼             │
│   [Wait for                                 ┌─────────┐        │
│    Approval]                                │ Deploy  │        │
│                                             │ (Prod)  │        │
│                                             └────┬────┘        │
│                                                  │              │
│                                                  ▼              │
│                                             ┌─────────┐        │
│                                             │  Docs   │        │
│                                             │ Publish │        │
│                                             └─────────┘        │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## Performance Considerations

### Snowflake Optimizations

1. **Clustering Keys**: Tables clustered on frequently filtered columns
2. **Incremental Models**: Only process new/changed data
3. **Warehouse Sizing**: Auto-scaling for variable workloads
4. **Query Optimization**: Proper use of window functions

### dbt Optimizations

1. **Incremental Materialization**: Reduces processing time
2. **Model Dependencies**: Proper DAG for parallel execution
3. **Caching**: Leverage Snowflake query result cache

---

*Author: Sai Santhosh V C | License: MIT 2026*
