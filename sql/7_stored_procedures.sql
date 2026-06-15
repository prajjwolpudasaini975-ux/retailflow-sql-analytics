-- ================================================
-- STORED PROCEDURE 1: sp_yearly_performance
-- ------------------------------------------------
-- Purpose  : Complete business performance report
--            for any given year
--            Returns 5 result sets:
--            1. Overall summary
--            2. Category breakdown
--            3. Regional breakdown
--            4. Monthly trend
--            5. Top 10 products
-- Parameters: p_year INT → the year to report on
-- Usage    : CALL sp_yearly_performance(2026);
--            CALL sp_yearly_performance(2025);
-- ================================================

DELIMITER //
CREATE PROCEDURE sp_yearly_performance(IN p_year INT)
BEGIN
-- ----------------------------------------
-- Result Set 1: Overall Summary
-- ----------------------------------------
select 
      p_year,
      count(distinct f.order_id) as total_orders,
      count(distinct f.customer_id) as total_customers,
      round(sum(f.sales),2) as total_sales,
      round(sum(f.profit),2) as total_profit,
      ROUND(SUM(f.profit)/
              SUM(f.sales)*100, 2)              AS profit_margin_pct,
	  ROUND(SUM(f.sales)/
              COUNT(DISTINCT f.order_id), 2)    AS avg_order_value,
	  ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct
from fact_sales f
join dim_date d on f.date_id = d.date_id
where d.year  = p_year ;
-- ----------------------------------------
-- Result Set 2: Category Breakdown
-- ----------------------------------------
select
      p.category,
      p.sub_category,
      COUNT(DISTINCT f.order_id)              AS total_orders,
	  ROUND(SUM(f.sales), 2)                  AS total_revenue,
      ROUND(SUM(f.profit), 2)                 AS total_profit,
	  ROUND(SUM(f.profit)/
	  SUM(f.sales)*100, 2)              AS profit_margin_pct,
	  ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct,
	  ROUND(SUM(CASE WHEN f.discount > 0.20
                       THEN 1 ELSE 0 END)*100.0/
	  COUNT(*), 2)                      AS heavy_discount_pct
from fact_sales f
join dim_product p on f.product_id = p.product_id
join dim_date d on f.date_id = d.date_id
where d.year = p_year
group by p.category,p.sub_category
order by total_revenue DESC ;
   
-- ----------------------------------------
-- Result Set 3: Regional Breakdown
-- ----------------------------------------
SELECT
        l.region,
        l.state,
        COUNT(DISTINCT f.order_id)              AS total_orders,
        ROUND(SUM(f.sales), 2)                  AS total_revenue,
        ROUND(SUM(f.profit), 2)                 AS total_profit,
        ROUND(SUM(f.profit)/
              SUM(f.sales)*100, 2)              AS profit_margin_pct,
        ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct
    FROM fact_sales f
    JOIN dim_date     d ON f.date_id     = d.date_id
    JOIN dim_location l ON f.location_id = l.location_id
    WHERE d.year = p_year
    GROUP BY l.region, l.state
    ORDER BY total_revenue DESC;

-- ----------------------------------------
-- Result Set 4: Monthly Trend
-- uses v_monthly_revenue (has year column)
-- ----------------------------------------
select
      month,
      month_name,
      total_orders,
      total_revenue,
      total_profit,
      profit_margin_pct,
      mom_growth_pct
from v_monthly_revenue
where year = p_year
order by month;

-- ----------------------------------------
-- Result Set 5: Top 10 Products
-- ----------------------------------------
    SELECT
        p.product_name,
        p.category,
        p.sub_category,
        COUNT(DISTINCT f.order_id)              AS total_orders,
        ROUND(SUM(f.sales), 2)                  AS total_revenue,
        ROUND(SUM(f.profit), 2)                 AS total_profit,
        ROUND(SUM(f.profit)/
              SUM(f.sales)*100, 2)              AS profit_margin_pct,
        ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct
    FROM fact_sales f
    JOIN dim_date    d ON f.date_id    = d.date_id
    JOIN dim_product p ON f.product_id = p.product_id
    WHERE d.year = p_year
    GROUP BY p.product_name, p.category,
             p.sub_category
    ORDER BY total_revenue DESC
    LIMIT 10;

END //
DELIMITER ;

call sp_yearly_performance(2026)

-- ================================================
-- STORED PROCEDURE 2: sp_regional_deep_dive
-- ------------------------------------------------
-- Purpose  : Complete performance deep dive
--            for any given region
-- Returns  : 4 result sets:
--            1. Region overview vs other regions
--            2. State breakdown within region
--            3. Category performance in region
--            4. Discount analysis in region
-- Parameters: p_region VARCHAR(20) → region name
-- Usage    : CALL sp_regional_deep_dive('Central');
--            CALL sp_regional_deep_dive('West');
--            CALL sp_regional_deep_dive('East');
--            CALL sp_regional_deep_dive('South');
-- ================================================

DELIMITER //
CREATE procedure sp_regional_deep_dive (IN p_region varchar(50))
BEGIN
-- ----------------------------------------
-- Result Set 1: Region Overview
-- how does this region compare to others?
-- ----------------------------------------
SELECT
      l.region,
	  COUNT(DISTINCT f.order_id)              AS total_orders,
	  ROUND(SUM(f.sales), 2)                  AS total_revenue,
	  ROUND(SUM(f.profit), 2)                 AS total_profit,
	  ROUND(SUM(f.profit)/
	  SUM(f.sales)*100, 2)                    AS profit_margin_pct,
	  ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct,
      CASE WHEN l.region = p_region then "Selected"
                                    else "--" end AS selected
from fact_sales f
join dim_location l on f.location_id = l.location_id
group by l.region
order by total_revenue DESC;

-- ----------------------------------------
-- Result Set 2: State Breakdown
-- which states drive the region?
-- ----------------------------------------
SELECT
        l.state,
        COUNT(DISTINCT f.order_id)              AS total_orders,
        ROUND(SUM(f.sales), 2)                  AS total_revenue,
        ROUND(SUM(f.profit), 2)                 AS total_profit,
        ROUND(SUM(f.profit)/
              SUM(f.sales)*100, 2)              AS profit_margin_pct,
        ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct,
        ROUND(SUM(CASE WHEN f.discount > 0.20
                       THEN 1 ELSE 0 END)*100.0/
              COUNT(*), 2)                      AS heavy_discount_pct
from fact_sales f
join dim_location l on f.location_id = l.location_id
where l.region = p_region
group by l.state
order by total_revenue DESC;
-- ----------------------------------------
-- Result Set 3: Category Performance
-- what sells best in this region?
-- ----------------------------------------

select 
      p.category,
      p.sub_category,
	    COUNT(DISTINCT f.order_id)              AS total_orders,
        ROUND(SUM(f.sales), 2)                  AS total_revenue,
        ROUND(SUM(f.profit), 2)                 AS total_profit,
        ROUND(SUM(f.profit)/
              SUM(f.sales)*100, 2)              AS profit_margin_pct,
        ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct
from fact_sales f
join dim_product p on f.product_id = p.product_id
join dim_location l on f.location_id = l.location_id
where l.region = p_region
group by p.category,p.sub_category
order by total_revenue DESC;

-- ----------------------------------------
-- Result Set 4: Discount Analysis
-- is discounting hurting this region?
-- ----------------------------------------
    SELECT
        CASE
            WHEN f.discount = 0             THEN '1. No Discount'
            WHEN f.discount <= 0.10         THEN '2. Low (1-10%)'
            WHEN f.discount <= 0.20         THEN '3. Medium (11-20%)'
            WHEN f.discount <= 0.30         THEN '4. High (21-30%)'
            ELSE                                 '5. Very High (>30%)'
        END                                 AS discount_band,
        COUNT(DISTINCT f.order_id)          AS total_orders,
        ROUND(SUM(f.sales), 2)              AS total_revenue,
        ROUND(SUM(f.profit), 2)             AS total_profit,
        ROUND(SUM(f.profit)/
              SUM(f.sales)*100, 2)          AS profit_margin_pct
    FROM fact_sales f
    JOIN dim_location l ON f.location_id = l.location_id
    WHERE l.region = p_region
    GROUP BY discount_band
    ORDER BY discount_band;

END //
DELIMITER ;   

-- ================================================
-- STORED PROCEDURE 3: sp_customer_profile
-- ------------------------------------------------
-- Purpose  : Complete customer profile for
--            any given customer_id
-- Returns  : 4 result sets:
--            1. Customer summary + classification
--            2. Order history
--            3. Top products purchased
--            4. Discount behaviour
-- Parameters: p_customer_id VARCHAR(20)
-- Usage    : CALL sp_customer_profile('CG-12520');
--            CALL sp_customer_profile('SM-20320');
-- Views used: v_customer_summary (Result Set 1)
-- ================================================
DELIMITER //
CREATE PROCEDURE sp_customer_profile (IN p_customer_id varchar(20))
BEGIN	
    -- ----------------------------------------
    -- Result Set 1: Customer Summary
    -- uses v_customer_summary (view has all
    -- classification logic built in)
    -- ----------------------------------------
SELECT * from v_customer_summary
where customer_id  = p_customer_id;
    -- ----------------------------------------
    -- Result Set 2: Order History
    -- every order this customer placed
    -- ----------------------------------------
SELECT f.order_id,
       d.full_date as order_date,
       count(*) as line_items,
       ROUND(SUM(f.sales), 2)                  AS order_revenue,
	   ROUND(SUM(f.profit), 2)                 AS order_profit,
	   ROUND(SUM(f.profit)/
	   SUM(f.sales)*100, 2)              AS order_margin_pct,
	   ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct,
       case when sum(f.profit) > 0 then 'Profit' else 'Loss' end as order_status
from fact_sales f
join dim_customer c on f.customer_id = c.customer_id
join dim_date d on f.date_id = d.date_id
where c.customer_id = p_customer_id
group by f.order_id,order_date;

    -- ----------------------------------------
    -- Result Set 3: Top Products Purchased
    -- what does this customer buy most?
    -- ----------------------------------------
SELECT
        p.category,
        p.sub_category,
        p.product_name,
        COUNT(DISTINCT f.order_id)              AS times_ordered,
        ROUND(SUM(f.sales), 2)                  AS total_spent,
        ROUND(SUM(f.profit), 2)                 AS total_profit,
        ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct
FROM fact_sales f
JOIN dim_product p ON f.product_id = p.product_id
WHERE f.customer_id = p_customer_id
GROUP BY p.category, p.sub_category, p.product_name
ORDER BY total_spent DESC
LIMIT 10;
-- ----------------------------------------
-- Result Set 4: Discount Behaviour
-- what discount pattern does this customer have?
-- ---------------------------------------- 
select
      case when f.discount = 0  then '1.No discount'
           when f.discount <= 0.10 then '2.Low (1-10)%'
           WHEN f.discount <= 0.20 THEN '3. Medium (11-20%)'
		   WHEN f.discount <= 0.30 THEN '4. High (21-30%)'
		   ELSE                         '5. Very High (>30%)'
        END                             AS discount_band,
        count(*)  as line_items,
        ROUND(SUM(f.sales), 2)          AS total_revenue,
        ROUND(SUM(f.profit), 2)         AS total_profit,
        ROUND(SUM(f.profit)/
		SUM(f.sales)*100, 2)      AS profit_margin_pct
from fact_sales f
where f.customer_id = p_customer_id
group by discount_band
order by discount_band;

end //
delimiter ;

-- ================================================
-- STORED PROCEDURE 4: sp_discount_report
-- ------------------------------------------------
-- Purpose  : Discount impact analysis and profit
--            simulation at any discount threshold
--            Allows testing different discount
--            cap scenarios dynamically
-- Returns  : 3 result sets:
--            1. Current discount distribution
--            2. Profit simulation at threshold
--            3. Most impacted products
-- Parameters: p_threshold DECIMAL(4,2)
--             → discount cap to simulate
--             e.g. 0.20 = 20% cap
--                  0.15 = 15% cap
--                  0.10 = 10% cap
-- Usage    : CALL sp_discount_report(0.20);
--            CALL sp_discount_report(0.15);
--            CALL sp_discount_report(0.10);
-- ================================================
DROP PROCEDURE IF EXISTS sp_discount_report
DELIMITER //
create procedure sp_discount_report(IN p_threshold decimal(4,2))
BEGIN
    -- ----------------------------------------
    -- Result Set 1: Current Discount Distribution
    -- shows existing discount landscape
    -- before any simulation
    -- ----------------------------------------
SELECT 
      CASE WHEN discount = 0 then '1. No Discount'
           when discount <= 0.10 then '2. Low(1-10)%'
           when discount <= 0.20 then '3. Medium (11-20)%'
           when discount <= 0.30 then '4. High(21-30)%'
           else                       '5. Very high (>30%)' end as discount_band,
	  count(distinct order_id) as total_orders,
      count(*) as line_items,
      ROUND(SUM(sales), 2)                AS total_revenue,
	  ROUND(SUM(profit), 2)               AS actual_profit,
	  ROUND(SUM(profit)/
	  SUM(sales)*100, 2)                  AS profit_margin_pct,
      case when discount > p_threshold then 'affected by cap' else 'unaffected by cap' end as cap_impact
      from fact_sales
      group by discount_band,cap_impact
      order by discount_band;
    -- ----------------------------------------
    -- Result Set 2: Profit Simulation
    -- compares actual vs simulated profit
    -- at the given threshold
    -- ----------------------------------------
select
      count(*) as total_line_items,
      sum(case when discount > p_threshold then 1 else 0 end) as affected_lines,
      round(sum(case when discount > p_threshold then 1 else 0 end)*100/count(*),2) as affected_lines_pct,
      round(sum(profit),2) as actual_profit,
	  ROUND(SUM(
            CASE
                WHEN discount > p_threshold
                THEN (sales/(1-discount))*(1-p_threshold)
                     -(sales-profit)
                ELSE profit
            END
        ), 2)                               AS simulated_profit,
       ROUND(SUM(
            CASE
                WHEN discount > p_threshold
                THEN (sales/(1-discount))*(1-p_threshold)
                     -(sales-profit)
                ELSE profit
            END
        )- sum(profit), 2)  as profit_opportunity,
        ROUND((SUM(
            CASE
                WHEN discount > p_threshold
                THEN (sales/(1-discount))*(1-p_threshold)
                     -(sales-profit)
                ELSE profit
            END
        ) - SUM(profit))*100/
        ABS(SUM(profit)), 2)                AS pct_improvement
FROM fact_sales;

-- ----------------------------------------
-- Result Set 3: Most Impacted Products
-- which products would benefit most
-- from the discount cap?
-- ----------------------------------------        
SELECT  p.category,
        p.sub_category,
        p.product_name,
        COUNT(DISTINCT f.order_id)          AS total_orders,
        ROUND(AVG(f.discount)*100, 2)       AS avg_discount_pct,
        ROUND(SUM(f.profit), 2)             AS actual_profit,
        ROUND(SUM(
            CASE
                WHEN f.discount > p_threshold
                THEN (f.sales/(1-f.discount))*(1-p_threshold)
                     -(f.sales-f.profit)
                ELSE f.profit
            END
        ), 2)                               AS simulated_profit,
        ROUND(SUM(
            CASE
                WHEN f.discount > p_threshold
                THEN (f.sales/(1-f.discount))*(1-p_threshold)
                     -(f.sales-f.profit)
                ELSE f.profit
            END
        ) - SUM(f.profit), 2)               AS profit_opportunity
from fact_sales f
join dim_product p on f.product_id = p.product_id
where f.discount  > p_threshold
group by p.category,p.sub_category,p.product_name
order by profit_opportunity DESC
limit 10;

end //
delimiter ;	
        
call sp_discount_report(0.10)
call sp_discount_report(0.15)      
