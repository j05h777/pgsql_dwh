-- Quality checks for crm_cust_info

-- duplicate check
select cst_id, count(*) from(
    select
        ci.cst_id,
        ci.cst_key,
        ci.cst_first_name,
        ci.cst_last_name,
        ci.cst_marital_status,
        ci.cst_gndr,
        ci.cst_create_date,
        ca.bdate,
        ca.gen,
        la.cntry
    from silver.crm_cust_info ci
    left join silver.erp_cust_az12 ca
        on ci.cst_key=ca.cid
    left join silver.erp_loc_a101 la
        on ci.cst_key=la.cid
)
group by cst_id
having count(*)>1;

select distinct
    ci.cst_gndr,
    ca.gen,
    case 
        when ci.cst_gndr != 'N/A' then  ci.cst_gndr -- crm is master for gender info
        else coalesce(ca.gen,'N/A')  
    end as gen_final
from silver.crm_cust_info ci
left join silver.erp_cust_az12 ca
    on ci.cst_key=ca.cid
left join silver.erp_loc_a101 la
    on ci.cst_key=la.cid
order by 1,2;


-- data loader for gold layer, customer dimension view

select
    row_number() over(
        order by cst_id
    ) as customer_key, --surrogate key
    ci.cst_id as customer_id,
    ci.cst_key as customer_number,
    ci.cst_first_name as first_name,
    ci.cst_last_name as last_name,
    la.cntry as country,
    ci.cst_marital_status as marital_status,
    case 
        when ci.cst_gndr != 'N/A' then  ci.cst_gndr -- crm is master for gender info
        else coalesce(ca.gen,'N/A')  
    end as gender,
    ca.bdate as birthdate,
    ci.cst_create_date as create_date
from silver.crm_cust_info ci
left join silver.erp_cust_az12 ca
    on ci.cst_key=ca.cid
left join silver.erp_loc_a101 la
    on ci.cst_key=la.cid

select * from gold.dim_customers;

select distinct gender from gold.dim_customers;


-- Quality checks for crm_prd_info

-- filtering out historical records (end date is null)
select
    pi.prd_id,
    pi.cat_id,
    pi.prd_key,
    pi.prd_nm,
    pi.prd_cost,
    pi.prd_line,
    pi.prd_start_dt,
    pi.prd_end_dt
from silver.crm_prd_info pi
where prd_end_dt is null;

-- check duplicates in product dimension
select prd_id,count(*) from(
    select
        pi.prd_id,
        pi.cat_id,
        pi.prd_key,
        pi.prd_nm,
        pi.prd_cost,
        pi.prd_line,
        pi.prd_start_dt,
        pi.prd_end_dt,
        pc.cat,
        pc.subcat,
        pc.maintenance
    from silver.crm_prd_info pi
    left join silver.erp_px_cat_g1v2 pc
        on pi.cat_id=pc.id
    where pi.prd_end_dt is null
) group by prd_id
having count (*)>1;

-- data loader for gold layer, product dimension view
select
    row_number() over(
        order by pi.prd_start_dt,pi.prd_key
    ) as product_key, --surrogate key
    pi.prd_id as product_id,
    pi.prd_key as product_number,
    pi.prd_nm as product_name,
    pi.cat_id as category_id,
    pc.cat as category_name,
    pc.subcat as subcategory,
    pc.maintenance,
    pi.prd_cost as cost,
    pi.prd_line as product_line,
    pi.prd_start_dt as start_date
from silver.crm_prd_info pi
left join silver.erp_px_cat_g1v2 pc
    on pi.cat_id=pc.id
where pi.prd_end_dt is null;



-- data loader for gold layer, sales fact view
select
    sd.sls_ord_num as order_number,
    pr.product_key,
    cu.customer_key,
    sd.sls_order_dt as order_date,
    sd.sls_ship_dt as ship_date,
    sd.sls_due_dt as due_date,
    sd.sls_sales as sales_amount,
    sd.sls_quantity as quantity,
    sd.sls_price as price
from silver.crm_sales_details sd
left join gold.dim_products pr       --join using data lookup on surrogate keys
    on sd.sls_prd_key=pr.product_number
left join gold.dim_customers cu
    on sd.sls_cust_id=cu.customer_id;

select * from gold.fact_sales;


-- check foreign key integrity for dimenions by joining
select * 
from gold.fact_sales f
left join gold.dim_customers c
    on f.customer_key=c.customer_key
left join gold.dim_products p
    on f.product_key=p.product_key
where c.customer_key is null 
    or p.product_key is null;

SELECT
    COUNT(*) AS total_rows,
    COUNT(*) FILTER (WHERE product_key IS NULL) AS missing_product_keys,
    COUNT(*) FILTER (WHERE customer_key IS NULL) AS missing_customer_keys
FROM gold.fact_sales;

-- Check customer dimension natural keys
SELECT customer_id, COUNT(*)
FROM gold.dim_customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- Check product dimension natural keys
SELECT product_number, COUNT(*)
FROM gold.dim_products
GROUP BY product_number
HAVING COUNT(*) > 1;
