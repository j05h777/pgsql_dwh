/*
===============================================================================
DDL Script: Create Bronze Tables
===============================================================================
Script Purpose:
    This script creates tables in the 'bronze' schema, 
    dropping existing tables if they already exist.
    Run this script to re-define the DDL structure of 'bronze' Tables
===============================================================================
*/

DROP TABLE IF EXISTS dwh_1.bronze.crm_cust_info;

CREATE  Table dwh_1.bronze.crm_cust_info(
    cst_id INT,
    cst_key varchar(50),
    cst_first_name varchar(50),
    cst_last_name varchar(50),
	cst_marital_status varchar(50),
    cst_gndr varchar(50),	
    cst_create_date date
);

DROP TABLE IF EXISTS dwh_1.bronze.crm_prd_info;

CREATE Table dwh_1.bronze.crm_prd_info(
    prd_id INT,
    prd_key VARCHAR(50),
    prd_nm VARCHAR(50),
    prd_cost DECIMAL(10, 2),
    prd_line VARCHAR(50),
    prd_start_dt DATE,
    prd_end_dt DATE
);

DROP TABLE IF EXISTS dwh_1.bronze.crm_sales_details;

CREATE Table dwh_1.bronze.crm_sales_details(
    sls_ord_num varchar(50),
    sls_prd_key varchar(50),
    sls_cust_id INT,
    sls_order_dt varchar(50),
    sls_ship_dt varchar(50),
    sls_due_dt varchar(50),
    sls_sales DECIMAL(10,2),
    sls_quantity INT,
    sls_price DECIMAL(10,2)
);

DROP TABLE IF EXISTS dwh_1.bronze.erp_cust_az12;

CREATE table dwh_1.bronze.erp_cust_az12(
    CID varchar(50),
    BDATE date,
    GEN varchar(50)
);

DROP TABLE IF EXISTS dwh_1.bronze.crm_loc_a101;

CREATE table dwh_1.bronze.erp_loc_a101(
    CID VARCHAR(50),
    CNTRY VARCHAR(50)
);

DROP TABLE IF EXISTS dwh_1.bronze.erp_px_cat_g1v2;

CREATE table dwh_1.bronze.erp_px_cat_g1v2(
    ID VARCHAR(50),
    CAT VARCHAR(50),
    SUBCAT VARCHAR(50),
    MAINTENANCE VARCHAR(50)
);