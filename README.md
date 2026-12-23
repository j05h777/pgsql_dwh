# PostgreSQL Data Warehouse – End-to-End ETL Pipeline

## Overview

An end-to-end Data Warehouse project built using **PostgreSQL and PowerShell**, implementing a Medallion Architecture to integrate CRM and ERP source data into a business-ready analytical model.

The project follows a **Bronze → Silver → Gold** architecture, covering data ingestion, cleansing, transformation, dimensional modelling and workflow orchestration.

The final Gold layer implements a Star Schema consisting of customer and product dimensions and a sales fact view.

## Architecture

```text
                 SOURCE SYSTEMS
                 +-------------+
                 |             |
                CRM           ERP
                 |             |
                 +------+------+
                        |
                        ▼
                BRONZE LAYER
              Raw Data Ingestion
                (6 CSV files)
                        |
                        ▼
                 SILVER LAYER
              Data Cleansing &
                Transformation
                        |
                        ▼
                  GOLD LAYER
                Dimensional Model
                        |
               +--------+--------+
               |        |        |
             dim_    dim_      fact_
           customers products   sales
               |        |        |
               +--------+--------+
                        |
                        ▼
                BI / ANALYTICS
```

## Technology Stack

| Category | Technologies |
|---|---|
| Database | PostgreSQL 18 |
| Query Language | SQL, PL/pgSQL |
| Orchestration | PowerShell |
| Database CLI | psql |
| Development | VS Code, pgAdmin |
| Version Control | Git, GitHub |
| Data Modelling | Star Schema |
| Architecture | Medallion Architecture |

## Project Structure

```text
pgsql_dwh/
│
├── datasets/
│   ├── source_crm/
│   │   ├── cust_info.csv
│   │   ├── prd_info.csv
│   │   └── sales_details.csv
│   │
│   └── source_erp/
│       ├── cust_az12.csv
│       ├── loc_a101.csv
│       └── px_cat_g1v2.csv
│
├── scripts/
│   ├── bronze/
│   │   └── load_bronze.sql
│   │
│   ├── silver/
│   │   ├── load_silver.sql
│   │   └── silver_procedure.sql
│   │
│   └── gold/
│       └── ddl_gold.sql
│
├── docs/
│   ├── GOLD_DATA_CATALOG.md
│   └── ...
│
├── run_bronze.ps1
├── run_silver.ps1
├── run_gold.ps1
└── run_pipeline.ps1
```

## Data Architecture

### 1. Bronze Layer – Raw Data Ingestion

**Purpose:** Ingest source data from CRM and ERP systems with minimal transformation.

- Loads six CSV files into PostgreSQL.
- Maintains separate CRM and ERP source tables.
- Uses PostgreSQL `\copy` for client-side CSV ingestion.
- Uses transactional loading with `BEGIN` and `COMMIT`.
- Implements table truncation and full reloads.

**Tables:**

| Source | Tables |
|---|---|
| CRM | `crm_cust_info` |
| CRM | `crm_prd_info` |
| CRM | `crm_sales_details` |
| ERP | `erp_cust_az12` |
| ERP | `erp_loc_a101` |
| ERP | `erp_px_cat_g1v2` |

### 2. Silver Layer – Data Cleansing and Transformation

**Purpose:** Clean, standardize and integrate raw source data into structured datasets.

Key transformations include:

- Removing NULL business keys and duplicate customer records.
- Standardizing customer names and categorical attributes.
- Extracting product category identifiers and processing product keys.
- Handling invalid dates and converting date strings into PostgreSQL DATE types.
- Cleaning customer identifiers and standardizing country values.
- Applying business rules for missing and inconsistent values.
- Deriving sales price and sales amount using conditional logic.
- Integrating CRM and ERP data.

**Data quality handling:**

- Four customer records with NULL IDs were excluded.
- Six excess duplicate customer records were removed.
- Total excluded customer records: 10.
- Invalid date values are handled during Silver transformations.

Silver tables are populated using SQL scripts, with a separate stored procedure implementation also maintained.

### 3. Gold Layer – Dimensional Modelling

**Purpose:** Transform cleaned Silver data into business-ready analytical datasets.

Implements a **Star Schema** using three PostgreSQL views.

| Object | Type | Description |
|---|---|---|
| `gold.dim_customers` | View | Consolidated customer information from CRM and ERP |
| `gold.dim_products` | View | Current product information enriched with ERP categories |
| `gold.fact_sales` | View | Sales transactions linked to customer and product dimensions |

**Key implementation features:**

- Surrogate key generation using `ROW_NUMBER()`.
- Natural-key-based dimension lookups.
- Customer and product data enrichment.
- Current product filtering using `prd_end_dt IS NULL`.
- Sales fact modelling with customer and product surrogate keys.

**Design decision:** The Gold layer currently uses views instead of physical tables. This provides a virtual analytical layer without a separate Gold data-loading process.

Dynamic surrogate key generation is a known limitation. Persistent surrogate keys and incremental Gold loading are planned as a future enhancement.

## ETL Orchestration

PowerShell scripts orchestrate the execution of the individual data warehouse layers.

| Script | Responsibility |
|---|---|
| `run_bronze.ps1` | Executes Bronze ingestion |
| `run_silver.ps1` | Executes Silver transformations |
| `run_gold.ps1` | Creates or replaces Gold views |
| `run_pipeline.ps1` | Executes the complete pipeline |

### Pipeline Execution

```text
run_pipeline.ps1
       |
       ▼
run_bronze.ps1
       |
       ▼
run_silver.ps1
       |
       ▼
run_gold.ps1
       |
       ▼
 Pipeline Complete
```

The orchestration scripts include:

- Execution status validation.
- Error handling using `try`, `catch` and `finally`.
- PostgreSQL error propagation through `ON_ERROR_STOP`.
- Sequential layer execution.
- Pipeline termination when a layer fails.

### Running the Pipeline

**Prerequisites:**
- PostgreSQL installed and running.
- Database `dwh_1` created.
- Required schemas and source datasets available.
- `psql` accessible through the system PATH.
- PowerShell available.

Execute individual layers:

```powershell
.\run_bronze.ps1
.\run_silver.ps1
.\run_gold.ps1
```

Execute the complete pipeline:

```powershell
.\run_pipeline.ps1
```

If PowerShell execution policy prevents script execution:

```powershell
powershell -ExecutionPolicy Bypass -File .\run_pipeline.ps1
```

## Data Validation

Data quality and transformation results are validated through SQL queries.

Key validation checks include:

- Customer and product key uniqueness.
- Duplicate record detection.
- NULL and missing surrogate key checks.
- Fact-to-dimension lookup validation.
- Silver-to-Gold fact row count reconciliation.
- Product category lookup uniqueness.
- Transaction and transformation execution timings.

## Current Implementation and Limitations

| Area | Current Implementation |
|---|---|
| Bronze loading | Full refresh |
| Silver loading | Full refresh |
| Gold dimensions | Views |
| Gold fact | View |
| Surrogate keys | Dynamic `ROW_NUMBER()` |
| Incremental loading | Not implemented |
| Historical tracking | Not implemented |
| Orchestration | PowerShell |

The current implementation focuses on batch ETL processing and current-state analytical modelling.

## Future Enhancements

- Implement persistent Gold dimension and fact tables.
- Introduce PostgreSQL IDENTITY columns or sequences for stable surrogate keys.
- Implement incremental dimension and fact loading.
- Introduce SCD Type 1 for current-state dimension updates.
- Improve pipeline logging and execution monitoring.
- Add automated data quality checks.
- Integrate Power BI for analytical reporting.
- Explore advanced orchestration using Apache Airflow or cloud-based workflow services.

## Documentation

Additional documentation is maintained under the `docs/` directory.

| Document | Description |
|---|---|
| Gold Layer Data Catalog | Gold views, columns, source lineage, relationships and business rules |
| Data Flow ||
| Data Integration ||
| Data Model ||

## Key Learning Outcomes

- Designing and implementing a PostgreSQL Data Warehouse.
- Understanding Medallion Architecture and layered ETL processing.
- Integrating data from multiple source systems.
- Implementing data cleansing and transformation using SQL.
- Building dimensional models using Star Schema.
- Generating surrogate keys and performing dimension lookups.
- Automating database workflows using PowerShell.
- Handling SQL execution errors and transaction management.
- Understanding the trade-offs between virtual views and persistent dimensional tables.

---

**Project:** PostgreSQL Data Warehouse

**Database:** `dwh_1`

**Architecture:** Bronze → Silver → Gold

**Focus:** SQL-based ETL, Data Quality, Dimensional Modelling and Workflow Orchestration
