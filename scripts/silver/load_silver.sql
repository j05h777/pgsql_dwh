
-- =========================================
-- Silver Layer: Data Cleaning, Transformation and Loading
-- Database: dwh_1
-- =========================================
\timing ON

\echo ''
\echo '========================================'
\echo '       SILVER LAYER DATA LOADING'
\echo '========================================'



-- Start transaction
BEGIN;
\echo 'Transaction started.'

\echo ''
\echo '----------------------------------------'
\echo 'Truncating Silver layer tables...'
\echo '----------------------------------------'

truncate table 
    silver.crm_cust_info,
    silver.crm_prd_info,
    silver.crm_sales_details,
    silver.erp_cust_az12,
    silver.erp_loc_a101,
    silver.erp_px_cat_g1v2; 

\echo ''
\echo '----------------------------------------'
\echo 'Loading Silver layer tables...'
\echo '----------------------------------------'



-- crm_cust_info table
\echo 'Loading: crm_cust_info'
insert into silver.crm_cust_info(
    cst_id,
    cst_key,
    cst_first_name,
    cst_last_name,
    cst_marital_status,
    cst_gndr,
    cst_create_date
)
with dedup_cte as(
    select *,
        row_number() over(
            partition by cst_id 
            order by cst_create_date desc nulls last
        ) as flag_last
    from bronze.crm_cust_info
    where cst_id is not null
)
select 
    cst_id,
    cst_key,
    trim(cst_first_name) as cst_first_name,
    trim(cst_last_name) as cst_last_name,
    case upper(trim(cst_marital_status))
        when 'M' then 'Married'
        when 'S' then 'Single'
        else 'N/A'
    end as cst_marital_status,
    case upper(trim(cst_gndr)) 
        when 'M' then 'Male'
        when 'F' then 'Female'
        else 'N/A'
    end as cst_gndr,
    cst_create_date
from dedup_cte
where flag_last=1;
\echo ''

-- crm_prd_info table
\echo 'Loading: crm_prd_info'
insert into silver.crm_prd_info(
    prd_id,
    cat_id,
    prd_key,
    prd_nm,
    prd_cost,
    prd_line,
    prd_start_dt,
    prd_end_dt
)
select
    prd_id,   
    replace(substring(prd_key from 1 for 5),'-','_') as cat_id,
    substring(prd_key from 7 for length(prd_key)) as prd_key,
    trim(prd_nm) as prd_nm,
    coalesce(prd_cost,0) as prd_cost,    
    case upper(trim(prd_line))
        when 'M' then 'Mountain'
        when 'R' then 'Road'
        when 'S' then 'Other sales'
        when 'T' then 'Touring'
        else 'N/A'
    end as prd_line,      
    prd_start_dt,                         
    lead(prd_start_dt) over(
        partition by prd_key
        order by prd_start_dt ASC
        )-1 as prd_end_dt
from bronze.crm_prd_info;

\echo ''

--- crm_sales_details table
\echo 'Loading: crm_sales_details'
insert into silver.crm_sales_details(
    sls_ord_num,
    sls_prd_key,
    sls_cust_id,
    sls_order_dt,
    sls_ship_dt,
    sls_due_dt,
    sls_sales,
    sls_quantity,
    sls_price
)
with price_stage as( --calculate corrected price  
    select
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        sls_order_dt,
        sls_ship_dt,
        sls_due_dt,
        sls_sales,
        sls_quantity,

        case
            when sls_price>0 
                then sls_price
            when sls_sales>0 and sls_quantity>0
                then round(
                    sls_sales::numeric/nullif(sls_quantity,0),
                    2
                )
            else null
        end as clean_sls_price
    from bronze.crm_sales_details
),
sales_stage as( -- calculates correct sales
    select
        *,
        case
            when sls_quantity is null
                or sls_quantity<=0
                or clean_sls_price is null
                then null
            
            when sls_sales is null
               or sls_sales<=0
               or sls_sales != sls_quantity*clean_sls_price
               then sls_quantity*clean_sls_price 
            
            else sls_sales
        end as clean_sls_sales
    from price_stage
)
select 
    sls_ord_num,
    sls_prd_key,
    sls_cust_id,

    case 
        when sls_order_dt is null
             or sls_order_dt ='0'
             or sls_order_dt !~'^[0-9]{8}$' --or length(sls_order_dt)!=8
        then null::date

        when to_char(
            to_date(sls_order_dt,'YYYYMMDD'),
            'YYYYMMDD'
        )!= sls_order_dt
        then null::date

        else to_date(sls_order_dt, 'YYYYMMDD') 
    end as sls_order_dt,
    
    case 
        when sls_ship_dt is null
             or sls_ship_dt ='0'
             or sls_ship_dt !~'^[0-9]{8}$'
        then null::date

        when to_char(
            to_date(sls_ship_dt,'YYYYMMDD'),
            'YYYYMMDD'
        )!= sls_ship_dt 
        then null::date

        else to_date(sls_ship_dt, 'YYYYMMDD') 
    end as sls_ship_dt,

    case 
        when sls_due_dt is null
             or sls_due_dt ='0'
             or sls_due_dt !~'^[0-9]{8}$'
        then null::date

        when to_char(
            to_date(sls_due_dt,'YYYYMMDD'),
            'YYYYMMDD'
        )!= sls_due_dt
        then null::date
        
        else to_date(sls_due_dt, 'YYYYMMDD') 
    end as sls_due_dt,

    clean_sls_sales as sls_sales,
    sls_quantity,
    clean_sls_price as sls_price
from sales_stage;

/*
    case 
        when sls_sales is null 
            or sls_sales <=0 
            or sls_sales != sls_quantity*abs(sls_price)
        then sls_quantity*abs(sls_price)
        else sls_sales
    end as sls_sales,
    sls_quantity,
    case
        when sls_price is null 
            or sls_price <=0
        then round(sls_sales/nullif(sls_quantity,0), 2)
        else sls_price
    end as sls_price
from bronze.crm_sales_details;
*/

\echo ''
-- erp_cust_az12 table
\echo 'Loading: erp_cust_az12'
insert into silver.erp_cust_az12(
    cid,
    bdate,
    gen
)
select
    case 
        when cid like 'NAS%' 
        then substring(cid from 4 for length(cid))
        else cid 
    end as cid,

    case 
        when bdate>current_date
        then null::date
        else bdate
    end as bdate,

    case 
        when upper(trim(gen)) in ('F','FEMALE') then 'Female'
        when upper(trim(gen)) in ('M','MALE') then 'Male'
        else 'N/A'
    end as gen
from bronze.erp_cust_az12;

\echo ''
-- erp_loc_a101 table
\echo 'Loading: erp_loc_a101'
insert into silver.erp_loc_a101(
    cid,
    cntry
)
select 
    replace(cid,'-','') as cid,
    case
        when trim(cntry) ='DE' then 'Germany'
        when trim(cntry) in ('US','USA') then 'United States'
        when trim(cntry)='' or cntry is null then 'N/A'
        else trim(cntry)
    end as cntry
from bronze.erp_loc_a101;

\echo ''
-- erp_px_cat_g1v2 table
\echo 'Loading: erp_px_cat_g1v2'
insert into silver.erp_px_cat_g1v2(
    id,
    cat,
    subcat,
    maintenance
)
select
    id,
    cat,
    subcat,
    maintenance
from bronze.erp_px_cat_g1v2;

\echo ''
COMMIT;
\echo 'Transaction committed successfully.'

\echo ''
\echo '========================================'
\echo 'Silver layer loading completed!'
\echo '========================================'