/*
===============================================================================
DDL Script: Create silver Tables
===============================================================================
Script Purpose:
    This script creates tables in the 'silver' schema, 
    dropping existing tables if they already exist.
    Run this script to re-define the DDL structure of 'silver' Tables
    Each table has an additional column 'dwh_create_date' which is a timestamp,
    that defaults to the current timestamp.
===============================================================================
*/

DROP TABLE IF EXISTS dwh_1.silver.crm_cust_info;

CREATE  Table dwh_1.silver.crm_cust_info(
    cst_id INT,
    cst_key varchar(50),
    cst_first_name varchar(50),
    cst_last_name varchar(50),
	cst_marital_status varchar(50),
    cst_gndr varchar(50),	
    cst_create_date date,
    dwh_create_date timestamp default current_timestamp
);

DROP TABLE IF EXISTS dwh_1.silver.crm_prd_info;

CREATE Table dwh_1.silver.crm_prd_info(
    prd_id INT,
    cat_id VARCHAR(50),
    prd_key VARCHAR(50),
    prd_nm VARCHAR(50),
    prd_cost DECIMAL(10, 2),
    prd_line VARCHAR(50),
    prd_start_dt DATE,
    prd_end_dt DATE,
    dwh_create_date timestamp default current_timestamp
);

DROP TABLE IF EXISTS dwh_1.silver.crm_sales_details;

CREATE Table dwh_1.silver.crm_sales_details(
    sls_ord_num varchar(50),
    sls_prd_key varchar(50),
    sls_cust_id INT,
    sls_order_dt date,
    sls_ship_dt date,
    sls_due_dt date,
    sls_sales DECIMAL(10,2),
    sls_quantity INT,
    sls_price DECIMAL(10,2),
    dwh_create_date timestamp default current_timestamp
);

DROP TABLE IF EXISTS dwh_1.silver.erp_cust_az12;

CREATE table dwh_1.silver.erp_cust_az12(
    CID varchar(50),
    BDATE date,
    GEN varchar(50),
    dwh_create_date timestamp default current_timestamp
);

DROP TABLE IF EXISTS dwh_1.silver.erp_loc_a101;

CREATE table dwh_1.silver.erp_loc_a101(
    CID VARCHAR(50),
    CNTRY VARCHAR(50),
    dwh_create_date timestamp default current_timestamp
);

DROP TABLE IF EXISTS dwh_1.silver.erp_px_cat_g1v2;

CREATE table dwh_1.silver.erp_px_cat_g1v2(
    ID VARCHAR(50),
    CAT VARCHAR(50),
    SUBCAT VARCHAR(50),
    MAINTENANCE VARCHAR(50),
    dwh_create_date timestamp default current_timestamp
);