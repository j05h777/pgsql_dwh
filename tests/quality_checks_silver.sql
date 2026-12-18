-- crm_cust_info quality checks

SELECT COUNT(*)
FROM bronze.crm_cust_info
WHERE cst_id IS NULL;

SELECT
    cst_id,
    count(*) as cnt
from bronze.crm_cust_info
group by cst_id
having count(*)>1 or cst_id is null;

-- number of records to be dropped from silver.crm_cust_info to silver.crm_cust_info
WITH dup_cte AS (
    SELECT
        cst_id,
        COUNT(*) AS cnt
    FROM bronze.crm_cust_info
    WHERE cst_id IS NOT NULL
    GROUP BY cst_id
    HAVING COUNT(*) > 1
),
drop_cte AS (
    SELECT
        (
            SELECT COUNT(*)
            FROM bronze.crm_cust_info
            WHERE cst_id IS NULL
        ) AS null_rows,

        COALESCE(SUM(cnt - 1), 0) AS duplicate_rows
    FROM dup_cte
)
SELECT
    null_rows,
    duplicate_rows,
    null_rows + duplicate_rows AS total_rows_to_drop
FROM drop_cte;

-- expected number of rows in silver.crm_cust_info after removing null cst_id and duplicates
select(
    (select count(*)
    from silver.crm_cust_info)
    -
    (
        (select count(*)
        from silver.crm_cust_info
        where cst_id is null)
        +
        (select coalesce(sum(cnt-1),0)
            from (
                select
                    cst_id,
                    count(*) as cnt
                from silver.crm_cust_info
                where cst_id is not null
                group by cst_id
                having count(*)>1        
            ) dup_cte
        )
    )
) as expected_silver_rows;

-- check for unwanted whitespaces
select 
    cst_first_name
from silver.crm_cust_info
where cst_first_name != trim(cst_first_name);

select 
    cst_last_name
from silver.crm_cust_info
where cst_last_name != trim(cst_last_name);

select 
    cst_marital_status
from silver.crm_cust_info
where cst_marital_status != trim(cst_marital_status);

select 
    cst_gndr
from silver.crm_cust_info
where cst_gndr != trim(cst_gndr);

select DISTINCT cst_gndr
from silver.crm_cust_info;

select DISTINCT cst_marital_status
from silver.crm_cust_info;

with dedup_cte as(
    select *,
        row_number() over(
            partition by cst_id 
            order by cst_create_date desc
        ) as flag_last
    from silver.crm_cust_info
    where cst_id is not null
)
select *
from dedup_cte
where flag_last=1;


with dedup_cte as(
    select *,
        row_number() over(
            partition by cst_id 
            order by cst_create_date desc
        ) as flag_last
    from silver.crm_cust_info
    where cst_id is not null
)
select 
    cst_id,
    cst_key,
    trim(cst_first_name) as cst_first_name,
    trim(cst_last_name) as cst_last_name,
    case when upper(trim(cst_marital_status)) ='M' then 'Married'
            when upper(trim(cst_marital_status)) ='S' then 'Single'
            else 'N/A'
    end as cst_marital_status_desc,
    case when upper(trim(cst_gndr)) ='M' then 'Male'
            when upper(trim(cst_gndr)) ='F' then 'Female'
            else 'N/A'
    end as cst_gndr_desc,
    cst_create_date
from dedup_cte
where flag_last=1;

SELECT
    cst_id,
    count(*) as cnt
from silver.crm_cust_info
group by cst_id
having count(*)>1 or cst_id is null;

SELECT *
FROM silver.crm_cust_info
WHERE cst_id IS NULL;

select 
    cst_first_name
from silver.crm_cust_info
where cst_first_name != trim(cst_first_name);

select 
    cst_last_name
from silver.crm_cust_info
where cst_last_name != trim(cst_last_name);

select DISTINCT cst_gndr
from silver.crm_cust_info;

select DISTINCT cst_marital_status
from silver.crm_cust_info;

-- crm_prd_info quality checks

SELECT
    prd_id,
    count(*) as cnt
from silver.crm_prd_info
group by prd_id
having count(*)>1 or prd_id is null;

-- 
select
    prd_id,   
    prd_key,
    replace(substring(prd_key from 1 for 5),'-','_') as cat_id,
    prd_nm,      
    prd_cost,     
    prd_line,      
    prd_start_dt,                         
    prd_end_dt
from bronze.crm_prd_info
where replace(substring(prd_key from 1 for 5),'-','_') not in(
    select distinct id from bronze.erp_px_cat_g1v2
);

select id from silver.erp_px_cat_g1v2;

select
    prd_id,   
    prd_key,
    replace(substring(prd_key from 1 for 5),'-','_') as cat_id,
    substring(prd_key from 7 for length(prd_key)) as cat_sub_id,
    prd_nm,      
    prd_cost,     
    prd_line,      
    prd_start_dt,                         
    prd_end_dt
from bronze.crm_prd_info
where substring(prd_key from 7 for length(prd_key)) in (
    select sls_prd_key from bronze.crm_sales_details
);

select sls_prd_key from bronze.crm_sales_details;

select prd_nm
from silver.crm_prd_info
where prd_nm!= trim(prd_nm);

select prd_cost
from silver.crm_prd_info
where prd_cost<0 or prd_cost is null;

select distinct prd_line from silver.crm_prd_info;
select prd_line,count(*)
from silver.crm_prd_info
group by prd_line;

select * from silver.crm_prd_info
where prd_end_dt< prd_start_dt;

select
    prd_id,
    prd_key,
    prd_nm,
    prd_start_dt,
    lead(prd_start_dt) over(
        partition by prd_key
        order by prd_start_dt ASC
        )-1 as prd_end_dt_test
from silver.crm_prd_info
where prd_key in ('AC-HE-HL-U509','AC-HE-HL-U509-R');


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
from silver.crm_prd_info;

--- crm_sales_details quality checks

select
    coalesce(cast(sls_order_dt as int), 0) as sls_order_dt
from bronze.crm_sales_details
where sls_order_dt ='0'
    or sls_order_dt = ''
    or length(sls_order_dt)!=8
    or cast(sls_order_dt as int)>20500101
    or cast(sls_order_dt as int)<19900101;

select
    coalesce(cast(sls_ship_dt as int), 0) as sls_ship_dt
from bronze.crm_sales_details
where sls_ship_dt ='0'
    or sls_ship_dt = ''
    or length(sls_ship_dt)!=8
    or cast(sls_ship_dt as int)>20500101
    or cast(sls_ship_dt as int)<19900101;

select
    coalesce(cast(sls_due_dt as int), 0) as sls_due_dt
from bronze.crm_sales_details
where sls_due_dt ='0'
    or sls_due_dt = ''
    or length(sls_due_dt)!=8
    or cast(sls_due_dt as int)>20500101
    or cast(sls_due_dt as int)<19900101;

--- date type checks

SELECT
    sls_order_dt AS original_value,
    TO_DATE(sls_order_dt, 'YYYYMMDD') AS converted_value,
    PG_TYPEOF(TO_DATE(sls_order_dt, 'YYYYMMDD')) AS data_type
FROM bronze.crm_sales_details
WHERE sls_order_dt <> '0'
LIMIT 10;


SELECT
    CASE
        WHEN sls_order_dt IS NULL
             OR sls_order_dt = '0'
             OR LENGTH(sls_order_dt) != 8
        THEN NULL::DATE
        ELSE TO_DATE(sls_order_dt, 'YYYYMMDD')
    END AS converted_date,

    PG_TYPEOF(
        CASE
            WHEN sls_order_dt IS NULL
                 OR sls_order_dt = '0'
                 OR LENGTH(sls_order_dt) != 8
            THEN NULL::DATE
            ELSE TO_DATE(sls_order_dt, 'YYYYMMDD')
        END
    ) AS data_type -- editor showing wrong metadata for date columns as varchar, should be date
FROM bronze.crm_sales_details
LIMIT 10; 

select *
from bronze.crm_sales_details
where sls_order_dt>sls_ship_dt
    or sls_order_dt>sls_due_dt;

SELECT
    sls_ord_num,
    sls_prd_key,
    sls_order_dt,
    sls_ship_dt,
    sls_due_dt
FROM bronze.crm_sales_details
WHERE LENGTH(sls_order_dt) != 8;

SELECT
    COUNT(*) FILTER (WHERE sls_order_dt = '0') AS zero_values,
    COUNT(*) FILTER (
        WHERE sls_order_dt IS NOT NULL
          AND sls_order_dt != '0'
          AND LENGTH(sls_order_dt) != 8
    ) AS malformed_values
FROM bronze.crm_sales_details;


SELECT
    sls_ord_num,
    sls_order_dt
FROM bronze.crm_sales_details
WHERE sls_order_dt ~ '^[0-9]{8}$'
  AND TO_CHAR(
        TO_DATE(sls_order_dt, 'YYYYMMDD'),
        'YYYYMMDD'
      ) <> sls_order_dt;

SELECT
    sls_ord_num,
    sls_order_dt,
    CASE
        WHEN sls_order_dt IS NULL OR sls_order_dt = '0'
            THEN 'Missing date'
        WHEN sls_order_dt !~ '^[0-9]{8}$'
            THEN 'Invalid format'
        WHEN TO_CHAR(TO_DATE(sls_order_dt, 'YYYYMMDD'), 'YYYYMMDD')
             <> sls_order_dt
            THEN 'Invalid calendar date'
        ELSE 'Valid'
    END AS validation_status
FROM bronze.crm_sales_details;

select distinct
    sls_sales,
    sls_quantity,
    sls_price
from bronze.crm_sales_details
where sls_sales is null
    or sls_quantity is null 
    or sls_price is null
    or sls_sales <= 0 
    or sls_quantity <=0 
    or sls_price <=0
order by sls_sales, sls_quantity, sls_price;  
-- have to consult expert to check if these values are valid or not; they might fix it in source system, if not then fix in dwh.
--if sales if negative,null,zero, derive from quantity and price and vv

/*
If Sales is negative, zero, or null, derive it using Quantity and Price.
If Price is zero or null, calculate it using Sales and Quantity.
If Price is negative, convert it to a positive value
*/

select distinct
    sls_sales as old_sls_sales,
    sls_quantity,
    sls_price as old_sls_price,

    case 
        when sls_sales is null 
            or sls_sales <=0 
            or sls_sales != sls_quantity*abs(sls_price)
        then sls_quantity*abs(sls_price)
        else sls_sales
    end as sls_sales,

    case
        when sls_price is null 
            or sls_price <=0
        then round(sls_sales/coalesce(sls_quantity,0), 2)
        else sls_price
    end as sls_price

from bronze.crm_sales_details
where sls_sales is null
    or sls_quantity is null 
    or sls_price is null
    or sls_sales <= 0 
    or sls_quantity <=0 
    or sls_price <=0;  

-- test loader script for crm_sales_details in silver layer
select 
    sls_ord_num,
    sls_prd_key,
    sls_cust_id,

    case 
        when sls_order_dt is null
             or sls_order_dt ='0'
             or sls_order_dt !~'^[0-9]{8}$' --or length(sls_order_dt)!=8
             or to_char(to_date(sls_order_dt,'YYYYMMDD'),'YYYYMMDD')!= sls_order_dt
        then null::date
        else to_date(sls_order_dt, 'YYYYMMDD') 
    end as sls_order_dt,
    
    case 
        when sls_ship_dt is null
             or sls_ship_dt ='0'
             or sls_ship_dt !~'^[0-9]{8}$'
             or to_char(to_date(sls_ship_dt,'YYYYMMDD'),'YYYYMMDD')!= sls_ship_dt 
        then null::date
        else to_date(sls_ship_dt, 'YYYYMMDD') 
    end as sls_ship_dt,

    case 
        when sls_due_dt is null
             or sls_due_dt ='0'
             or sls_due_dt !~'^[0-9]{8}$'
             or to_char(to_date(sls_due_dt,'YYYYMMDD'),'YYYYMMDD')!= sls_due_dt
        then null::date
        else to_date(sls_due_dt, 'YYYYMMDD') 
    end as sls_due_dt,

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
        then round(sls_sales/coalesce(sls_quantity,0), 2)
        else sls_price
    end as sls_price
from bronze.crm_sales_details;

select * from bronze.crm_sales_details;
select * from silver.crm_prd_info;

select * from silver.crm_sales_details;

-- quality check for silver.erp_cust_az12 table

select
    case 
        when cid like 'NAS%' 
        then substring(cid from 4 for length(cid))
        else cid 
    end as cid,
    bdate,
    gen
from bronze.erp_cust_az12
where case 
        when cid like 'NAS%' 
        then substring(cid from 4 for length(cid))
        else cid
      end not in (
        select distinct cst_key
        from silver.crm_cust_info
      );

select
    bdate
from bronze.erp_cust_az12
where bdate>current_date; --or bdate<'1924-01-01' 

select 
    distinct gen,
    case 
        when upper(trim(gen)) in ('F','FEMALE') then 'Female'
        when upper(trim(gen)) in ('M','MALE') then 'Male'
        else 'N/A'
    end as gen
from bronze.erp_cust_az12;

-- test loader script for erp_cust_az12 in silver layer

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

select * from bronze.erp_cust_az12;
select * from silver.crm_cust_info;

-- quality check for silver.erp_loc_a101 table
select
    replace(cid,'-','') as cid,
    cntry
from bronze.erp_loc_a101
where replace(cid,'-','') not in(
    select cst_key 
    from silver.crm_cust_info
);

select distinct cntry
from bronze.erp_loc_a101;

-- test loader script for erp_cust_az12 in silver layer
select 
    replace(cid,'-','') as cid,
    case
        when trim(cntry) ='DE' then 'Germany'
        when trim(cntry) in ('US','USA') then 'United States'
        when trim(cntry)='' or cntry is null then 'N/A'
        else trim(cntry)
    end as cntry
from bronze.erp_loc_a101;


-- quality check for silver.erp_px_cat_g1v2 table
select id
from bronze.erp_px_cat_g1v2
where id not in(
    select distinct cat_id
    from silver.crm_prd_info
);

select * 
from bronze.erp_px_cat_g1v2
where 
    cat!=trim(cat)
    or subcat!=trim(subcat)
    or maintenance!=trim(maintenance);

select distinct cat
from bronze.erp_px_cat_g1v2;

select distinct subcat
from bronze.erp_px_cat_g1v2;

select distinct maintenance
from bronze.erp_px_cat_g1v2;

-- test loader script for erp_px_cat_g1v2 in silver layer
select
    id,
    cat,
    subcat,
    maintenance
from bronze.erp_px_cat_g1v2;

select * from silver.crm_prd_info;
select * from silver.erp_px_cat_g1v2;