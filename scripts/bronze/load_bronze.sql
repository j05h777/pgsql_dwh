
-- =========================================
-- Bronze Layer: Full Data Load
-- Database: dwh_1
-- =========================================
\timing ON

\echo ''
\echo '========================================'
\echo '       BRONZE LAYER DATA LOADING'
\echo '========================================'

BEGIN;
\echo 'Transaction started.'


\echo ''
\echo '----------------------------------------'
\echo 'Truncating Bronze layer tables...'
\echo '----------------------------------------'
TRUNCATE TABLE
    bronze.crm_cust_info,
    bronze.crm_prd_info,
    bronze.crm_sales_details,
    bronze.erp_cust_az12,
    bronze.erp_loc_a101,
    bronze.erp_px_cat_g1v2;

\echo ''
\echo '----------------------------------------'
\echo 'Loading Bronze layer tables...'
\echo '----------------------------------------'

-- CRM SOURCE
\echo 'Loading: crm_cust_info'
\copy bronze.crm_cust_info FROM 'datasets/source_crm/cust_info.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');
\echo ''

\echo 'Loading: crm_prd_info'
\copy bronze.crm_prd_info FROM 'datasets/source_crm/prd_info.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');
\echo ''

\echo 'Loading: crm_sales_details'
\copy bronze.crm_sales_details FROM 'datasets/source_crm/sales_details.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');
\echo ''


-- ERP SOURCE
\echo 'Loading: erp_cust_az12'
\copy bronze.erp_cust_az12 FROM 'datasets/source_erp/cust_az12.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');
\echo ''

\echo 'Loading: erp_loc_a101'
\copy bronze.erp_loc_a101 FROM 'datasets/source_erp/loc_a101.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');
\echo ''

\echo 'Loading: erp_px_cat_g1v2'
\copy bronze.erp_px_cat_g1v2 FROM 'datasets/source_erp/px_cat_g1v2.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');
\echo ''

-- Verify Bronze layer records

SELECT 'crm_cust_info' AS table_name, COUNT(*) AS total_records
FROM bronze.crm_cust_info

UNION ALL

SELECT 'crm_prd_info', COUNT(*)
FROM bronze.crm_prd_info

UNION ALL

SELECT 'crm_sales_details', COUNT(*)
FROM bronze.crm_sales_details

UNION ALL

SELECT 'erp_cust_az12', COUNT(*)
FROM bronze.erp_cust_az12

UNION ALL

SELECT 'erp_loc_a101', COUNT(*)
FROM bronze.erp_loc_a101

UNION ALL

SELECT 'erp_px_cat_g1v2', COUNT(*)
FROM bronze.erp_px_cat_g1v2

ORDER BY table_name;

COMMIT;

\echo ''
\echo '========================================'
\echo 'Bronze layer loading completed!'
\echo '========================================'