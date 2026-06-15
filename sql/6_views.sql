-- ================================================
-- VIEW 1: v_monthly_revenue
-- ------------------------------------------------
-- Purpose  : Monthly revenue and profit summary
--            with MoM growth calculation
--            Used for: time series analysis,
--            trend reporting, executive dashboards
-- Replaces : Query 14 + Query 15 combined
-- Usage    : SELECT * FROM v_monthly_revenue
--            SELECT * FROM v_monthly_revenue
--            WHERE year = 2026
-- ================================================
CREATE OR REPLACE VIEW v_monthly_revenue AS
WITH monthly AS (
    SELECT
        d.year,
        d.month,
        d.month_name,
        COUNT(DISTINCT f.order_id)              AS total_orders,
        SUM(f.sales)                            AS total_revenue,
        SUM(f.profit)                           AS total_profit,
        ROUND(SUM(f.profit)/
              SUM(f.sales)*100, 2)              AS profit_margin_pct
    FROM fact_sales f
    JOIN dim_date d ON f.date_id = d.date_id
    GROUP BY d.year, d.month, d.month_name
)
SELECT
    year,
    month,
    month_name,
    total_orders,
    ROUND(total_revenue, 2)                     AS total_revenue,
    ROUND(total_profit, 2)                      AS total_profit,
    profit_margin_pct,
    ROUND(LAG(total_revenue) OVER (
        ORDER BY year, month
    ), 2)                                       AS prev_month_revenue,
    ROUND((total_revenue -
           LAG(total_revenue) OVER (
               ORDER BY year, month))
           / LAG(total_revenue) OVER (
               ORDER BY year, month) * 100
    , 2)                                        AS mom_growth_pct
FROM monthly;

-- ================================================
-- VIEW 2: v_category_performance
-- ------------------------------------------------
-- Purpose  : Category level revenue, profit and
--            discount summary in one place
--            Used for: product analysis,
--            discount impact, executive reporting
-- Replaces : Query 2 + Query 26 combined
-- Usage    : SELECT * FROM v_category_performance
--            SELECT * FROM v_category_performance
--            WHERE category = 'Furniture'
-- ================================================
CREATE OR REPLACE VIEW v_category_performance AS
SELECT
    p.category,
    p.sub_category,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    COUNT(*)                                AS total_line_items,
    SUM(f.sales)                            AS total_revenue,
    SUM(f.profit)                           AS total_profit,
    ROUND(SUM(f.profit)/
          SUM(f.sales)*100, 2)              AS profit_margin_pct,
    ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct,
    ROUND(SUM(f.sales)/
          COUNT(DISTINCT f.order_id), 2)    AS avg_order_value,
    SUM(CASE WHEN f.discount > 0.20
             THEN 1 ELSE 0 END)             AS heavy_discount_lines,
    ROUND(SUM(CASE WHEN f.discount > 0.20
             THEN 1 ELSE 0 END)*100.0/
          COUNT(*), 2)                      AS heavy_discount_pct
FROM fact_sales f
JOIN dim_product p ON f.product_id = p.product_id
GROUP BY p.category, p.sub_category;

-- ================================================
-- VIEW 3: v_regional_performance
-- ------------------------------------------------
-- Purpose  : Regional and state level revenue,
--            profit and discount summary
--            Used for: regional analysis,
--            identifying underperforming markets,
--            discount policy by geography
-- Replaces : Query 3, 5, 7, 27, 30 combined
-- Usage    : SELECT * FROM v_regional_performance
--            SELECT * FROM v_regional_performance
--            WHERE region = 'Central'
--            SELECT * FROM v_regional_performance
--            WHERE profit_margin_pct < 0
-- ================================================

CREATE OR REPLACE VIEW v_regional_performance AS
SELECT
	l.country,
    l.region,
    l.state,
    COUNT(DISTINCT f.order_id)              AS total_orders,
    COUNT(*)                                AS total_line_items,
    COUNT(DISTINCT f.customer_id)           AS unique_customers,
    ROUND(SUM(f.sales), 2)                  AS total_revenue,
    ROUND(SUM(f.profit), 2)                 AS total_profit,
    ROUND(SUM(f.profit)/
          SUM(f.sales)*100, 2)              AS profit_margin_pct,
    ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct,
    ROUND(SUM(f.sales)/
          COUNT(DISTINCT f.order_id), 2)    AS avg_order_value,
    SUM(CASE WHEN f.discount > 0.20
             THEN 1 ELSE 0 END)             AS heavy_discount_lines,
    ROUND(SUM(CASE WHEN f.discount > 0.20
             THEN 1 ELSE 0 END)*100.0 /
          COUNT(*), 2)                      AS heavy_discount_pct
FROM fact_sales f
JOIN dim_location l ON f.location_id = l.location_id
GROUP BY l.region, l.state, l.country;

-- ================================================
-- VIEW 4: v_customer_summary
-- ------------------------------------------------
-- Purpose  : Complete customer profile including
--            lifetime value, order frequency,
--            discount behaviour and profitability
--            classification (Losing Horse vs
--            Profitable)
-- Replaces : Query 19, 24a, 24b combined
-- Usage    : SELECT * FROM v_customer_summary
--            SELECT * FROM v_customer_summary
--            WHERE customer_label = 'Losing Horse'
--            SELECT * FROM v_customer_summary
--            WHERE segment = 'Corporate'
--            ORDER BY total_revenue DESC
-- ================================================
CREATE OR REPLACE VIEW v_customer_summary AS
WITH order_level AS (
    -- aggregate to order level first
    -- one row per order per customer
    SELECT
        f.customer_id,
        f.order_id,
        SUM(f.sales)    AS order_revenue,
        SUM(f.profit)   AS order_profit,
        AVG(f.discount) AS avg_discount,
        CASE
            WHEN SUM(f.profit) < 0 THEN 1
            ELSE 0
        END             AS is_loss_order
    FROM fact_sales f
    GROUP BY f.customer_id, f.order_id
),
customer_level AS (
    -- aggregate to customer level
    -- one row per customer
    SELECT
        customer_id,
        COUNT(order_id)                     AS total_orders,
        SUM(is_loss_order)                  AS loss_orders,
        ROUND(SUM(is_loss_order)*100.0/
              COUNT(order_id), 2)           AS loss_order_pct,
        ROUND(SUM(order_revenue), 2)        AS total_revenue,
        ROUND(SUM(order_profit), 2)         AS total_profit,
        ROUND(AVG(avg_discount)*100, 2)     AS avg_discount_pct,
        ROUND(SUM(order_revenue)/
              COUNT(order_id), 2)           AS avg_order_value,
        CASE
            WHEN SUM(is_loss_order)*1.0/
                 COUNT(order_id) > 0.50
            THEN 'Losing Horse'
            ELSE 'Profitable'
        END                                 AS customer_label
    FROM order_level
    GROUP BY customer_id
)
SELECT
    c.customer_id,
    c.customer_name,
    c.segment,
    cl.total_orders,
    cl.loss_orders,
    cl.loss_order_pct,
    cl.total_revenue,
    cl.total_profit,
    ROUND(cl.total_profit/
          cl.total_revenue*100, 2)          AS profit_margin_pct,
    cl.avg_discount_pct,
    cl.avg_order_value,
    cl.customer_label
FROM customer_level cl
JOIN dim_customer c ON cl.customer_id = c.customer_id;

SELECT
    customer_label,
    COUNT(*)                        AS customer_count,
    ROUND(AVG(avg_discount_pct), 2) AS avg_discount,
    ROUND(AVG(loss_order_pct), 2)   AS avg_loss_order_pct,
    ROUND(SUM(total_revenue), 2)    AS total_revenue,
    ROUND(SUM(total_profit), 2)     AS total_profit,
    ROUND(SUM(total_profit)/
          SUM(total_revenue)*100, 2) AS profit_margin_pct
FROM v_customer_summary
GROUP BY customer_label;

-- ================================================
-- VIEW 5: v_discount_impact
-- ------------------------------------------------
-- Purpose  : Discount band analysis showing
--            revenue, profit and simulated profit
--            if discounts were capped at 20%
--            Used for: discount policy analysis,
--            profit opportunity reporting,
--            executive decision making
-- Replaces : Query 25 + Query 28 combined
-- Usage    : SELECT * FROM v_discount_impact
--            SELECT * FROM v_discount_impact
--            WHERE discount_band = '4.Very High'
-- ================================================
CREATE OR REPLACE VIEW v_discount_impact AS
SELECT
    CASE
        WHEN discount = 0                   THEN '1. No Discount'
        WHEN discount BETWEEN 0.01
             AND 0.10                       THEN '2. Low (1-10%)'
        WHEN discount BETWEEN 0.11
             AND 0.20                       THEN '3. Medium (11-20%)'
        WHEN discount BETWEEN 0.21
             AND 0.30                       THEN '4. High (21-30%)'
        ELSE                                     '5. Very High (>30%)'
    END                                     AS discount_band,
    COUNT(*)                                AS line_items,
    COUNT(DISTINCT order_id)                AS total_orders,
    ROUND(COUNT(DISTINCT order_id)*100.0/
          SUM(COUNT(DISTINCT order_id))
          OVER(), 2)                        AS order_pct,
    ROUND(SUM(sales), 2)                    AS total_revenue,
    ROUND(SUM(profit), 2)                   AS actual_profit,
    ROUND(SUM(profit)/SUM(sales)*100, 2)    AS actual_margin_pct,
    -- simulated profit if discount capped at 20%
    ROUND(SUM(
        CASE
            WHEN discount > 0.20
            THEN (sales/(1-discount))*(1-0.20)
                 -(sales-profit)
            ELSE profit
        END
    ), 2)                                   AS simulated_profit,
    -- profit opportunity per band
    ROUND(SUM(
        CASE
            WHEN discount > 0.20
            THEN (sales/(1-discount))*(1-0.20)
                 -(sales-profit)
            ELSE profit
        END
    ) - SUM(profit), 2)                     AS profit_opportunity
FROM fact_sales
GROUP BY discount_band;

SELECT
    SUM(actual_profit)      AS total_actual_profit,
    SUM(simulated_profit)   AS total_simulated_profit,
    SUM(profit_opportunity) AS total_opportunity,
    ROUND(SUM(profit_opportunity)/
          ABS(SUM(actual_profit))*100, 2) AS pct_improvement
FROM v_discount_impact;

-- ================================================
-- VIEW 6: v_product_ranking
-- ------------------------------------------------
-- Purpose  : Product level performance with
--            ranking within each category
--            Flags loss-making products
--            Used for: product analysis,
--            portfolio decisions, pricing review
-- Replaces : Query 9, 10, 12 combined
-- Usage    : SELECT * FROM v_product_ranking
--            WHERE category_rank <= 3
--            SELECT * FROM v_product_ranking
--            WHERE is_loss_maker = 1
--            SELECT * FROM v_product_ranking
--            WHERE category = 'Furniture'
--            ORDER BY category_rank
-- ================================================
create or replace view v_product_ranking as
WITH product_metrics AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        p.sub_category,
        COUNT(DISTINCT f.order_id)              AS total_orders,
        SUM(f.sales)                            AS total_revenue,
        SUM(f.profit)                           AS total_profit,
        ROUND(SUM(f.profit)/
              SUM(f.sales)*100, 2)              AS profit_margin_pct,
        ROUND(AVG(f.discount)*100, 2)           AS avg_discount_pct,
        ROUND(SUM(f.sales)/
              COUNT(DISTINCT f.order_id), 2)    AS avg_order_value
    FROM fact_sales f
    JOIN dim_product p ON f.product_id = p.product_id
    GROUP BY p.product_id, p.product_name,
             p.category, p.sub_category
)
SELECT
    product_id,
    product_name,
    category,
    sub_category,
    total_orders,
    ROUND(total_revenue, 2)                     AS total_revenue,
    ROUND(total_profit, 2)                      AS total_profit,
    profit_margin_pct,
    avg_discount_pct,
    avg_order_value,
    -- rank within category by revenue
    ROW_NUMBER() OVER (
        PARTITION BY category
        ORDER BY total_revenue DESC
    )                                           AS category_rank,
    -- rank within sub-category by revenue
    ROW_NUMBER() OVER (
        PARTITION BY sub_category
        ORDER BY total_revenue DESC
    )                                           AS sub_category_rank,
    -- overall rank across all products
    ROW_NUMBER() OVER (
        ORDER BY total_revenue DESC
    )                                           AS overall_rank,
    -- flag loss makers
    CASE
        WHEN total_profit < 0 THEN 1
        ELSE 0
    END                                         AS is_loss_maker,
    -- performance label
    CASE
        WHEN total_profit < 0      THEN 'Loss Maker'
        WHEN profit_margin_pct < 5 THEN 'Low Margin'
        WHEN profit_margin_pct < 15 THEN 'Moderate'
        ELSE                            'Strong'
    END                                         AS performance_label
FROM product_metrics;

-- ================================================
-- VIEW 4 (updated): v_customer_summary
-- ------------------------------------------------
-- Change: Added 'Net Loss Customer' label
-- Reason: Original two-tier classification missed
--         high-revenue customers with negative
--         total profit caused by one heavily
--         discounted order (e.g. Sean Miller)
-- Three-tier classification:
--   Losing Horse      → >50% of orders are losses
--   Net Loss Customer → total profit negative
--                       but <50% orders are losses
--   Profitable        → positive total profit
-- ================================================
CREATE OR REPLACE VIEW v_customer_summary AS
WITH order_level AS (
    SELECT
        f.customer_id,
        f.order_id,
        SUM(f.sales)    AS order_revenue,
        SUM(f.profit)   AS order_profit,
        AVG(f.discount) AS avg_discount,
        CASE
            WHEN SUM(f.profit) < 0 THEN 1
            ELSE 0
        END             AS is_loss_order
    FROM fact_sales f
    GROUP BY f.customer_id, f.order_id
),
customer_level AS (
    SELECT
        customer_id,
        COUNT(order_id)                     AS total_orders,
        SUM(is_loss_order)                  AS loss_orders,
        ROUND(SUM(is_loss_order)*100.0/
              COUNT(order_id), 2)           AS loss_order_pct,
        ROUND(SUM(order_revenue), 2)        AS total_revenue,
        ROUND(SUM(order_profit), 2)         AS total_profit,
        ROUND(AVG(avg_discount)*100, 2)     AS avg_discount_pct,
        ROUND(SUM(order_revenue)/
              COUNT(order_id), 2)           AS avg_order_value,
        CASE
            WHEN SUM(is_loss_order)*1.0/
                 COUNT(order_id) > 0.50
            THEN 'Losing Horse'
            WHEN SUM(order_profit) < 0
            THEN 'Net Loss Customer'        -- ← new label
            ELSE 'Profitable'
        END                                 AS customer_label
    FROM order_level
    GROUP BY customer_id
)
SELECT
    c.customer_id,
    c.customer_name,
    c.segment,
    cl.total_orders,
    cl.loss_orders,
    cl.loss_order_pct,
    cl.total_revenue,
    cl.total_profit,
    ROUND(cl.total_profit/
          cl.total_revenue*100, 2)          AS profit_margin_pct,
    cl.avg_discount_pct,
    cl.avg_order_value,
    cl.customer_label
FROM customer_level cl
JOIN dim_customer c ON cl.customer_id = c.customer_id;

SELECT
    customer_label,
    COUNT(*)                        AS customer_count,
    ROUND(AVG(avg_discount_pct), 2) AS avg_discount,
    ROUND(SUM(total_revenue), 2)    AS total_revenue,
    ROUND(SUM(total_profit), 2)     AS total_profit
FROM v_customer_summary
GROUP BY customer_label
ORDER BY customer_label;
