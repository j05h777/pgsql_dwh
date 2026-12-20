# Gold Layer – Data Catalog

## 1. Overview

The Gold layer provides business-ready analytical datasets using a **Star Schema** data model.

It consists of three PostgreSQL views:

| View | Type | Description |
|---|---|---|
| `gold.dim_customers` | Dimension | Consolidated customer information from CRM and ERP |
| `gold.dim_products` | Dimension | Current product information enriched with ERP categories |
| `gold.fact_sales` | Fact | Sales transactions linked to customer and product dimensions |

### Data Lineage

```text
                    GOLD LAYER
                         |
          +--------------+--------------+
          |              |              |
     dim_customers  dim_products    fact_sales
          |              |              |
     +----+----+         |         +----+----+
     |         |         |         |         |
   CRM       ERP        CRM       Sales   Gold Dims
  Customer  Customer   Product    Details  (Lookups)
            Location     |
                        ERP
                      Category
```

---

## 2. Dimension: `gold.dim_customers`

**Description:** Provides a consolidated customer profile by combining CRM customer information with ERP customer and location data.

**Source tables:**
- `silver.crm_cust_info`
- `silver.erp_cust_az12`
- `silver.erp_loc_a101`

**Primary source:** `silver.crm_cust_info`

**Grain:** One row per customer (`customer_id`), assuming the ERP lookup keys are unique.

### Column Catalog

| Column | Data Type (Expected) | Source | Description |
|---|---|---|---|
| `customer_key` | BIGINT | Generated | Surrogate key generated using `ROW_NUMBER()` |
| `customer_id` | INTEGER | CRM | Original customer identifier |
| `customer_number` | VARCHAR | CRM | Customer business/natural key |
| `first_name` | VARCHAR | CRM | Customer first name |
| `last_name` | VARCHAR | CRM | Customer last name |
| `country` | VARCHAR | ERP Location | Customer country |
| `marital_status` | VARCHAR | CRM | Customer marital status |
| `gender` | VARCHAR | CRM / ERP | Gender, with ERP fallback |
| `birthdate` | DATE | ERP Customer | Customer birth date |

### Business Rules

| Rule | Implementation |
|---|---|
| Customer surrogate key | `ROW_NUMBER() OVER (ORDER BY cst_id)` |
| Customer master source | CRM |
| Customer country | ERP location |
| Customer birthdate | ERP customer |
| Gender priority | CRM takes priority over ERP |
| Gender fallback | ERP gender used when CRM contains `N/A` |
| Missing gender fallback | `COALESCE(ca.gen, 'N/A')` |
| Join strategy | LEFT JOIN |

### Source Relationships

| Source | Join Condition |
|---|---|
| `silver.erp_cust_az12` | `crm_cust_info.cst_key = erp_cust_az12.cid` |
| `silver.erp_loc_a101` | `crm_cust_info.cst_key = erp_loc_a101.cid` |

**Notes:**
- NULL customer IDs and duplicate customer records are handled in Silver.
- Four NULL customer IDs and six excess duplicate records were excluded during Silver processing.
- `N/A` is retained as a meaningful unknown/unavailable category.
- Customer creation dates are not part of the intended Gold output.

---

## 3. Dimension: `gold.dim_products`

**Description:** Provides current product information by combining CRM product records with ERP product category details.

**Source tables:**
- `silver.crm_prd_info`
- `silver.erp_px_cat_g1v2`

**Primary source:** `silver.crm_prd_info`

**Grain:** One row per current product (`product_number`), assuming product numbers are unique among current records.

### Column Catalog

| Column | Data Type (Expected) | Source | Description |
|---|---|---|---|
| `product_key` | BIGINT | Generated | Surrogate key generated using `ROW_NUMBER()` |
| `product_id` | INTEGER | CRM | Original product identifier |
| `product_number` | VARCHAR | CRM | Product business/natural key |
| `product_name` | VARCHAR | CRM | Product name |
| `category_id` | VARCHAR | CRM | Product category identifier |
| `category_name` | VARCHAR | ERP Category | Product category name |
| `subcategory` | VARCHAR | ERP Category | Product subcategory |
| `maintenance` | VARCHAR | ERP Category | Maintenance classification |
| `cost` | NUMERIC | CRM | Product cost |
| `product_line` | VARCHAR | CRM | Product line classification |
| `start_date` | DATE | CRM | Product start date |

### Business Rules

| Rule | Implementation |
|---|---|
| Product surrogate key | `ROW_NUMBER() OVER (ORDER BY prd_start_dt, prd_key)` |
| Product category enrichment | ERP category lookup |
| Current product filtering | `prd_end_dt IS NULL` |
| Join strategy | LEFT JOIN |
| Historical tracking | Not implemented |

### Source Relationships

| Source | Join Condition |
|---|---|
| `silver.erp_px_cat_g1v2` | `crm_prd_info.cat_id = erp_px_cat_g1v2.id` |

**Notes:**
- Only current product records are included.
- Previous product versions are excluded.
- The dimension represents current product attributes rather than historically effective product attributes.
- SCD Type 2 is not implemented.

---

## 4. Fact: `gold.fact_sales`

**Description:** Provides sales transaction data enriched with customer and product surrogate keys.

**Source tables:**
- `silver.crm_sales_details`
- `gold.dim_customers`
- `gold.dim_products`

**Primary source:** `silver.crm_sales_details`

**Grain:** One row per sales transaction line. An order can contain multiple product lines.

### Column Catalog

| Column | Data Type (Expected) | Source | Description |
|---|---|---|---|
| `order_number` | VARCHAR | CRM Sales | Sales order identifier |
| `product_key` | BIGINT | Gold Product Dimension | Product surrogate key |
| `customer_key` | BIGINT | Gold Customer Dimension | Customer surrogate key |
| `order_date` | DATE | CRM Sales | Sales order date |
| `ship_date` | DATE | CRM Sales | Shipping date |
| `due_date` | DATE | CRM Sales | Due date |
| `sales_amount` | NUMERIC | CRM Sales | Sales amount |
| `quantity` | INTEGER | CRM Sales | Quantity sold |
| `price` | NUMERIC | CRM Sales | Unit selling price |

### Measures

| Measure | Description | Analytical Usage |
|---|---|---|
| `sales_amount` | Revenue generated by a sales line | Revenue analysis |
| `quantity` | Number of units sold | Sales volume analysis |
| `price` | Selling price per unit | Price analysis |

### Dimension Relationships

| Dimension | Join Condition | Retrieved Column |
|---|---|---|
| `gold.dim_products` | `sls_prd_key = product_number` | `product_key` |
| `gold.dim_customers` | `sls_cust_id = customer_id` | `customer_key` |

### Business Rules

- Silver sales records are retained using LEFT JOINs.
- Natural keys from Silver are used to look up Gold surrogate keys.
- Surrogate keys are included in the fact dataset to establish dimensional relationships.
- The fact grain is a sales transaction line, not an individual order.
- Sales measures are sourced from the cleaned Silver sales table.

**Notes:**
- Missing dimension lookups would result in NULL surrogate keys.
- Dimension lookup columns must be unique to avoid multiplying fact rows.
- The fact view dynamically retrieves the current dimension keys.

---

## 5. Relationships and Star Schema

The Gold layer follows a Star Schema with `fact_sales` at the center.

| Fact Column | Dimension | Dimension Column | Relationship |
|---|---|---|---|
| `customer_key` | `dim_customers` | `customer_key` | Many-to-one |
| `product_key` | `dim_products` | `product_key` | Many-to-one |

### Logical Schema

```text
              dim_customers
                    |
               customer_key
                    |
                    |
dim_products -- fact_sales
 product_key     customer_key
                 order_number
                 order_date
                 sales_amount
                 quantity
                 price
```

The fact view uses surrogate keys obtained through natural-key lookups against the dimension views.

---

## 6. Data Quality and Validation

The following queries can be used to validate the Gold layer.

### 6.1 Customer uniqueness

```sql
SELECT customer_id, COUNT(*)
FROM gold.dim_customers
GROUP BY customer_id
HAVING COUNT(*) > 1;
```

Expected: Zero rows.

### 6.2 Product uniqueness

```sql
SELECT product_number, COUNT(*)
FROM gold.dim_products
GROUP BY product_number
HAVING COUNT(*) > 1;
```

Expected: Zero rows.

### 6.3 Missing surrogate keys

```sql
SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (
        WHERE customer_key IS NULL
    ) AS missing_customer_keys,
    COUNT(*) FILTER (
        WHERE product_key IS NULL
    ) AS missing_product_keys
FROM gold.fact_sales;
```

Expected: Zero missing customer and product keys.

### 6.4 Fact row count validation

```sql
SELECT
    (SELECT COUNT(*)
     FROM silver.crm_sales_details) AS silver_rows,

    (SELECT COUNT(*)
     FROM gold.fact_sales) AS gold_rows;
```

Expected: Both counts should match, assuming unique dimension lookup keys.

### 6.5 Product category uniqueness

```sql
SELECT id, COUNT(*)
FROM silver.erp_px_cat_g1v2
GROUP BY id
HAVING COUNT(*) > 1;
```

Expected: Zero rows.

---

## 7. Implementation Limitations

### Dynamic Surrogate Keys

The dimension views use `ROW_NUMBER()` to generate surrogate keys.

Since PostgreSQL views do not store their query results, these keys are recalculated whenever the views are queried.

Consequences:
- Adding a new customer or product can change existing key assignments.
- Removing records can also change key assignments.
- Keys are not guaranteed to remain stable across independent executions.
- The current approach is not suitable when persistent fact records depend on stable dimension keys.

The fact view dynamically looks up the dimension keys, keeping the current view-based relationships consistent against the same underlying data.

### View-Based Architecture

The Gold views do not store separate physical datasets.

Advantages:
- No separate Gold loading process.
- No additional Gold data duplication.
- Changes in Silver are reflected when the views are queried.
- Simpler pipeline orchestration.

Limitations:
- Complex joins and window functions are executed at query time.
- No independently stored Gold snapshots.
- Dynamic surrogate keys are not persistent.

### Future Enhancement: Persistent Gold

A separate `gold_persistent` schema is planned.

It will contain:

- Physical customer and product dimension tables.
- Persistent surrogate keys using PostgreSQL IDENTITY columns or sequences.
- Initial and incremental dimension loading.
- A physical sales fact table.
- Controlled fact loading and duplicate prevention.
- Foreign-key relationships between facts and dimensions.

The existing `gold` views will remain available for comparison.

---

## 8. Summary

| Object | Type | Grain | Primary Function |
|---|---|---|---|
| `gold.dim_customers` | View | One row per customer | Consolidated customer attributes |
| `gold.dim_products` | View | One row per current product | Current product attributes |
| `gold.fact_sales` | View | One row per sales line | Sales measures and dimension lookups |

The Gold layer provides a business-ready Star Schema using CRM and ERP data integrated in Silver.

The current implementation prioritizes simplicity and demonstrates dimensional modelling through SQL views. Persistent surrogate-key management and incremental loading are planned as a separate enhancement.