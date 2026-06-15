-- ================================================
-- QUERY 1: Overall Business Performance
# ------------------------------------------------
-- Business Question : What is the overall health
--                     of the business?
-- Dimensions        : None (top-level summary)
-- Metrics           : Total Orders, Total Customers,
--                     Total Revenue, Total Profit,
--                     Profit Margin %, Avg Order Value
-- Technique         : Aggregation, COUNT DISTINCT
-- ================================================

select 
count(distinct order_id) as total_orders,
count(distinct customer_id) as total_customers,
sum(sales) as total_revenue,
sum(profit) as total_profit,
sum(profit)/sum(sales) * 100 as profit_margin,
sum(sales)/count(distinct order_id) as avg_order_value
from fact_sales

# Expected Answer
#---5111	800	2326534.52	292297.57	12.563646	455.201432------

-- ================================================
-- QUERY 2: Revenue and Profit by Category
-- ------------------------------------------------
-- Business Question : Which product category drives
--                     the most revenue and profit?
-- Dimensions        : Category
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %,
--                     Avg Order Value
-- Technique         : JOIN (fact → dim_product),
--                     GROUP BY, aggregation
-- ================================================

select p.category,
       count(distinct f.order_id) as total_orders,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin,
       round(sum(f.sales)/count(distinct f.order_id),2) as avg_order_value
from fact_sales f join dim_product p
on f.product_id = p.product_id
group by p.category

## Expected answer
#Furniture	        1819	754747.94	19729.94	2.61	414.92
#Office Supplies	3812	731893.23	126023.54	17.22	192.00
#Technology	        1560	839893.35	146544.09	17.45	538.39

-- ================================================
-- QUERY 3: Revenue and Profit by Region
-- ------------------------------------------------
-- Business Question : Which region drives
--                     the most revenue?
-- Dimensions        : Region (Central,East,South,West)
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %
-- Technique         : JOIN (fact → dim_location),
--                     GROUP BY, aggregation
-- ================================================

select l.region,
       count(distinct f.order_id) as total_orders,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin,
       round(sum(f.sales)/count(distinct f.order_id),2) as avg_order_value
from fact_sales f join dim_location l
on f.location_id = l.location_id
group by l.region

## Expected Answer
##Central	1179	503170.66	39865.40	7.92	426.78
##East	    1475	691828.25	94883.31	13.71	469.04
##South	     822	391721.90	46749.71	11.93	476.55
##West	    1635	739813.71	110799.15	14.98	452.49

-- ================================================
-- QUERY 4: Revenue and Profit by Segment
-- ------------------------------------------------
-- Business Question : Which customer segment
--                     is most valuable?
-- Dimensions        : Segment (Consumer, HomeOffice, Corporate)
-- Metrics           : Total Customers, Total Orders,
--                     Total Revenue, Total Profit,
--                     Profit Margin %, Avg Order Value
-- Technique         : JOIN (fact → dim_customer),
--                     GROUP BY, aggregation
-- ================================================

select c.segment,
       count(distinct f.order_id) as total_orders,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin,
       round(sum(f.sales)/count(distinct f.order_id),2) as avg_order_value
from fact_sales f join dim_customer c
on f.customer_id = c.customer_id
group by c.segment

## Expected Answer
##Consumer	    2628	1170659.75	136371.58	11.65	445.46
##Corporate	    1552	 715806.20	94249.91	13.17	461.22
##Home Office	931	     440068.57	61676.08	14.02	472.68

-- ==========================================
-- Section 2 : Regional Level Analysis
-- ==========================================

-- ================================================
-- QUERY 5: Revenue by State
-- ------------------------------------------------
-- Business Question : Which states drive the most
--                     revenue within each region?
-- Dimensions        : Region, State
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %
-- Technique         : JOIN (fact → dim_location),
--                     GROUP BY multiple columns
-- ================================================

select l.region,
       l.state,
       count(distinct f.order_id) as total_orders,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin,
       round(sum(f.sales)/count(distinct f.order_id),2) as avg_order_value
from fact_sales f join dim_location l
on f.location_id = l.location_id
group by l.region,l.state
order by l.region,total_revenue DESC

Central	Texas	487	170187.98	-25729.29	-15.12	349.46
Central	Illinois	276	80166.16	-12607.89	-15.73	290.46
Central	Michigan	117	76269.61	24463.15	32.07	651.88
Central	Indiana	73	53555.36	18382.97	34.33	733.64
Central	Wisconsin	53	32114.61	8401.78	26.16	605.94
Central	Minnesota	44	29863.15	10823.22	36.24	678.71
Central	Missouri	30	22205.15	6436.19	28.99	740.17
Central	Oklahoma	34	19683.39	4853.98	24.66	578.92
Central	Nebraska	23	7464.93	2037.10	27.29	324.56
Central	Iowa	17	4579.76	1183.81	25.85	269.40
Central	Kansas	14	2914.31	836.45	28.70	208.17
Central	Manitoba	4	1930.78	158.95	8.23	482.70
Central	South Dakota	5	1315.56	394.84	30.01	263.11
Central	North Dakota	2	919.91	230.14	25.02	459.96
East	New York	562	310876.20	74038.64	23.82	553.16
East	Pennsylvania	288	116512.02	-15560.04	-13.35	404.56
East	Ohio	236	78258.21	-16971.37	-21.69	331.60
East	New Jersey	61	35764.32	9772.91	27.33	586.30
East	Massachusetts	62	28634.44	6785.55	23.70	461.85
East	Delaware	44	27451.07	9977.37	36.35	623.89
East	Maryland	46	23705.52	7031.20	29.66	515.34
East	Rhode Island	25	22627.96	7285.64	32.20	905.12
East	Connecticut	45	13384.36	3511.44	26.24	297.43
East	Vermont	6	8929.37	2244.98	25.14	1488.23
East	New Hampshire	17	7292.52	1706.50	23.40	428.97
East	Ontario	17	7009.01	1880.40	26.83	412.29
East	Quebec	35	3826.96	1090.94	28.51	109.34
East	District of Columbia	4	2865.02	1059.59	36.98	716.26
East	Maine	3	1270.53	454.50	35.77	423.51
East	West Virginia	2	1209.82	185.93	15.37	604.91
East	Prince Edward Island	4	1087.90	329.36	30.27	271.98
East	Newfoundland and Labrador	5	515.20	186.65	36.23	103.04
East	Nova Scotia	6	382.14	-52.72	-13.80	63.69
East	New Brunswick	7	225.68	-74.16	-32.86	32.24
South	Florida	200	89473.73	-3399.25	-3.80	447.37
South	Virginia	115	70636.72	18598.00	26.33	614.23
South	North Carolina	136	55603.09	-7490.81	-13.47	408.85
South	Georgia	91	49095.84	16250.08	33.10	539.51
South	Kentucky	61	36591.75	11199.70	30.61	599.86
South	Tennessee	91	30661.92	-5341.66	-17.42	336.94
South	Alabama	34	19510.64	5786.85	29.66	573.84
South	Arkansas	27	11678.13	4008.65	34.33	432.52
South	Mississippi	26	10771.34	3172.98	29.46	414.28
South	Louisiana	21	9217.03	2196.09	23.83	438.91
South	South Carolina	20	8481.71	1769.08	20.86	424.09
West	California	1021	457687.68	76381.60	16.69	448.27
West	Washington	256	138641.29	33402.70	24.09	541.57
West	Arizona	108	35282.02	-3427.87	-9.72	326.69
West	Colorado	79	32108.12	-6527.86	-20.33	406.43
West	Oregon	56	17431.14	-1190.48	-6.83	311.27
West	Nevada	23	16729.10	3316.76	19.83	727.35
West	Alberta	8	11460.19	2236.15	19.51	1432.52
West	Utah	26	11220.06	2546.56	22.70	431.54
West	Montana	8	5589.35	1833.32	32.80	698.67
West	New Mexico	22	4783.54	1157.13	24.19	217.43
West	Idaho	11	4382.49	826.73	18.86	398.41
West	British Columbia	14	2763.19	115.67	4.19	197.37
West	Wyoming	1	1603.14	100.20	6.25	1603.14
West	Saskatchewan	2	132.40	28.54	21.56	66.20



-- ================================================
-- QUERY 6: Top 10 Cities by Revenue
-- ------------------------------------------------
-- Business Question : Which cities generate
--                     the most revenue?
-- Dimensions        : City, State
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %
-- Technique         : JOIN (fact → dim_location),
--                     GROUP BY, LIMIT for top-N
-- ================================================

select 
       l.region,
       l.state,
       l.city,
	   count(distinct f.order_id) as total_orders,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin,
       round(sum(f.sales)/count(distinct f.order_id),2) as avg_order_value   
from fact_sales f join dim_location l
on f.location_id = l.location_id
group by l.city,l.state,l.region
order by total_revenue DESC
limit 10

## Expected Answer
East	New York	New York City	450	256368.12	62037.08	24.20	569.71
West	California	Los Angeles	384	175851.33	30440.94	17.31	457.95
West	Washington	Seattle	212	119540.74	29156.13	24.39	563.87
West	California	San Francisco	265	112669.09	17507.39	15.54	425.17
East	Pennsylvania	Philadelphia	265	109077.09	-13837.83	-12.69	411.61
Central	Texas	Houston	188	64504.71	-10153.48	-15.74	343.11
Central	Illinois	Chicago	171	48539.59	-6654.55	-13.71	283.86
West	California	San Diego	88	47521.05	6377.24	13.42	540.01
Central	Michigan	Detroit	53	42446.94	13181.79	31.05	800.89
South	Florida	Jacksonville	38	39133.36	-2445.63	-6.25	1029.83


-- ================================================
-- QUERY 7: Region and Category Cross Analysis
-- ------------------------------------------------
-- Business Question : How does category performance
--                     vary across regions?
--                     Does Furniture underperform
--                     in all regions or just some?
-- Dimensions        : Region, Category
-- Metrics           : Total Revenue, Total Profit,
--                     Profit Margin %
-- Technique         : JOIN (fact → dim_location
--                     + dim_product), multi-dim
--                     GROUP BY
-- ================================================

select 
       l.region,
       p.category,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin
from fact_sales f
join dim_product p on f.product_id = p.product_id
join dim_location l on f.location_id = l.location_id
group by l.region,p.category
order by region,total_revenue DESC

## Expected Answer
Central	Technology	170416.29	33697.60	19.77
Central	Office Supplies	168216.62	8970.06	5.33
Central	Furniture	164537.75	-2802.26	-1.70
East	Technology	267938.13	48441.86	18.08
East	Furniture	212231.66	3444.76	1.62
East	Office Supplies	211658.46	42996.69	20.31
South	Technology	148771.91	19991.96	13.44
South	Office Supplies	125651.31	19986.52	15.91
South	Furniture	117298.68	6771.23	5.77
West	Furniture	260679.85	12316.21	4.72
West	Technology	252767.02	44412.67	17.57
West	Office Supplies	226366.84	54070.27	23.89

-- ================================================
-- QUERY 8: States with Negative Profit
-- ------------------------------------------------
-- Business Question : Are there any states where
--                     the business is losing money?
-- Dimensions        : State, Region
-- Metrics           : Total Revenue, Total Profit,
--                     Profit Margin %
-- Technique         : JOIN (fact → dim_location),
--                     HAVING to filter negatives
-- ================================================
select 
       l.region,
       l.state,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin
from fact_sales f
join dim_location l on f.location_id = l.location_id
group by l.state,l.region
having total_profit < 0
order by total_profit

## Expected Answer
Central	Texas	170187.98	-25729.29	-15.12
East	Ohio	78258.21	-16971.37	-21.69
East	Pennsylvania	116512.02	-15560.04	-13.35
Central	Illinois	80166.16	-12607.89	-15.73
South	North Carolina	55603.09	-7490.81	-13.47
West	Colorado	32108.12	-6527.86	-20.33
South	Tennessee	30661.92	-5341.66	-17.42
West	Arizona	35282.02	-3427.87	-9.72
South	Florida	89473.73	-3399.25	-3.80
West	Oregon	17431.14	-1190.48	-6.83
East	New Brunswick	225.68	-74.16	-32.86
East	Nova Scotia	382.14	-52.72	-13.80

-- ========================================
-- Section 3 : Product Level Analysis
-- ========================================
-- ================================================
-- QUERY 9: Top 10 Products by Revenue
-- ------------------------------------------------
-- Business Question : Which individual products
--                     generate the most revenue?
-- Dimensions        : Product Name, Category,
--                     Sub-Category
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %
-- Technique         : JOIN (fact → dim_product),
--                     GROUP BY, ORDER BY, LIMIT
-- ================================================

select       
       p.category,
       p.sub_category,
       p.product_name,
       count(distinct f.order_id) as total_orders,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin
from fact_sales f
join dim_product p on f.product_id = p.product_id
group by p.category,p.sub_category,p.product_name
order by total_revenue DESC
limit 10



-- ================================================
-- QUERY 10: Top 3 Products per Category
-- ------------------------------------------------
-- Business Question : Which products lead each
--                     category by revenue?
-- Dimensions        : Category, Product Name
-- Metrics           : Total Revenue, Total Profit,
--                     Profit Margin %
-- Technique         : Window function ROW_NUMBER()
--                     PARTITION BY category
--                     CTE for clean filtering
-- ================================================

 with ranking_tbl as 
 (select       
       p.category,
       p.product_name,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin,
       row_number() over (partition by p.category order by sum(f.sales) DESC) as rankings
from fact_sales f
join dim_product p on f.product_id = p.product_id
group by p.category,p.product_name
order by category,total_revenue DESC)
select * from ranking_tbl
where rankings in (1,2,3)

-- ================================================
-- QUERY 11: Sub-Category Performance
-- ------------------------------------------------
-- Business Question : Which sub-categories are
--                     most and least profitable within each category?
-- Dimensions        : Category, Sub-Category
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %
-- Technique         : JOIN (fact → dim_product),
--                     GROUP BY, ORDER BY margin
-- ================================================

with ranking_tbl as
(select       
       p.category,
       p.sub_category,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin,
       row_number() over(partition by category order by round(sum(f.profit)/sum(f.sales)*100,2) DESC) as high_ranking,
       count(*) over(partition by category) as categorycount
from fact_sales f
join dim_product p on f.product_id = p.product_id
group by p.category, p.sub_category
order by category,profit_margin DESC)

select
      category,
      sub_category,
      total_revenue,
      total_profit,
      profit_margin,
      case when high_ranking = 1 then "Best"
           when high_ranking = categorycount then "Worst"
           else "Middle" end as performance_label
from ranking_tbl

-- ================================================
-- QUERY 12: Products Sold at a Loss
-- ------------------------------------------------
-- Business Question : Which products are losing
--                     money — sold below cost?
-- Dimensions        : Product Name, Category,
--                     Sub-Category
-- Metrics           : Total Revenue, Total Profit,
--                     Profit Margin %
-- Technique         : JOIN (fact → dim_product),
--                     HAVING to filter negatives,
--                     ORDER BY worst margin first
-- ================================================

select       
       p.category,
       p.sub_category,
       p.product_name,
       sum(f.sales) as total_revenue,
	   sum(f.profit) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin
from fact_sales f join dim_product p
on f.product_id = p.product_id
group by p.product_name,p.sub_category,p.category
having total_profit < 0
order by total_profit
limit 10       

-- ================================================
-- QUERY 13: Discount Impact on Profit Margin
-- ------------------------------------------------
-- Business Question : How does discounting affect
--                     profitability? Is heavy
--                     discounting hurting margins?
-- Dimensions        : Discount Band
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %
-- Technique         : CASE statement to bucket
--                     discounts into bands,
--                     GROUP BY computed column
-- ================================================

select
      (case when discount = 0  then 'no discount'
		   when discount between 0 and 0.10 then '1.low(1-10%)'
           when discount between 0.11 and 0.20 then '2.medium(11-20%)'
           when discount between 0.21 and 0.30 then '3.high(21-30%)'
           else '4.very high (>30%)' end) as discount_bands,
       round(sum(profit)/sum(sales)*100,2) as profit_margin,
       count(distinct order_id) as total_orders,
       round(sum(sales),2) as total_revenue,
       round(sum(profit),2) as total_profit
from fact_sales       
group by discount_bands
order by profit_margin
           
           
-- ========================================
-- Section 4 : Time Series Analysis
-- ========================================           
-- ================================================
-- QUERY 14: Monthly Revenue Trend
-- ------------------------------------------------
-- Business Question : How has revenue trended
--                     month by month over time?
-- Dimensions        : Year, Month
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %
-- Technique         : JOIN (fact → dim_date),
--                     GROUP BY year + month
-- ================================================

select 
      d.year,
      d.month_name,
	  d.month,
      count(distinct f.order_id) as total_orders,
      round(sum(f.sales),2) as total_revenue,
      round(sum(f.profit),2) as total_profit,
      round(sum(profit)/sum(sales)*100,2) as profit_margin
from fact_sales f
join dim_date d on f.date_id = d.date_id
group by d.year,d.month,d.month_name

-- ================================================
-- QUERY 15: Monthly Revenue with
--           Month-over-Month Growth
-- ------------------------------------------------
-- Business Question : Is revenue growing or
--                     declining month over month?
-- Dimensions        : Year, Month
-- Metrics           : Total Revenue, Previous Month
--                     Revenue, MoM Growth %
-- Technique         : CTE + LAG() window function
--                     to access previous row value
-- ===============================================

with tbl_1 as
(
select 
      d.year,
      d.month_name,
	  d.month,
      round(sum(f.sales),2) as total_revenue,
      lag(round(sum(f.sales),2))over(order by d.year,d.month) as prev_month_revenue
from fact_sales f
join dim_date d on f.date_id = d.date_id
group by d.year,d.month,d.month_name
)
select *,
       round((total_revenue - prev_month_revenue)/prev_month_revenue*100,2) as MOM_growth
	   from tbl_1

-- ================================================
-- QUERY 16: Quarterly Performance
-- ------------------------------------------------
-- Business Question : Which quarter consistently
--                     performs best?
-- Dimensions        : Year, Quarter
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %
-- Technique         : JOIN (fact → dim_date),
--                     GROUP BY year + quarter
-- ================================================

select 
      d.year,
      concat("Q",d.quarter) as qtr_label,
      count(distinct f.order_id) as total_orders,
      round(sum(f.sales),2) as total_revenue,
      round(sum(f.profit),2) as total_profit,
      round(sum(profit)/sum(sales)*100,2) as profit_margin
from fact_sales f
join dim_date d on f.date_id = d.date_id
group by d.year,d.quarter

-- ================================================
-- QUERY 17: Best and Worst Month by Revenue
-- ------------------------------------------------
-- Business Question : Which specific month and
--                     year had highest and lowest
--                     revenue?
-- Dimensions        : Year, Month
-- Metrics           : Total Revenue, Total Profit,
--                     Rank (best to worst)
-- Technique         : CTE + RANK() window function
--                     across all months
-- ================================================
with ranking_tbl as (
select 
      d.year,
      d.month_name,
	  d.month,
      round(sum(f.sales),2) as total_revenue,
      round(sum(f.profit),2) as total_profit,
      row_number() over(order by round(sum(f.sales),2)DESC) as rankings
from fact_sales f
join dim_date d on f.date_id = d.date_id
group by d.year,d.month_name,d.month
)
select year,
       month_name,
       total_revenue,
       total_profit,
       rankings
from ranking_tbl
order by rankings

-- ================================================
-- QUERY 18: Weekday vs Weekend Orders
-- ------------------------------------------------
-- Business Question : Do weekend orders differ
--                     from weekday orders in
--                     value or volume?
-- Dimensions        : is_weekend flag
-- Metrics           : Total Orders, Total Revenue,
--                     Avg Order Value,
--                     Profit Margin %
-- Technique         : JOIN (fact → dim_date),
--                     GROUP BY is_weekend flag,
--                     CASE for readable label
-- ================================================

select
      (case when d.is_weekend = 0 then "Weekend" else "Weekday" end) as day_type,
       count(distinct f.order_id) as total_orders,
       sum(f.sales) as total_revenue,
       round(sum(f.sales)/count(distinct f.order_id)*100,2) as avg_order_value
from fact_sales f 
join dim_date d on f.date_id = d.date_id
group by day_type

-- ================================================
-- QUERY 19: Top 10 Customers by Lifetime Value
-- ------------------------------------------------
-- Business Question : Who are our most valuable
--                     customers by total revenue?
-- Dimensions        : Customer Name, Segment
--                     (context)
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %,
--                     Avg Order Value
-- Technique         : JOIN (fact → dim_customer),
--                     GROUP BY, ORDER BY, LIMIT
-- ================================================


select 
	   c.customer_name,
       c.segment,
       count(distinct f.order_id) as total_orders,
       round(sum(f.sales),2) as total_revenue,
       round(sum(f.profit),2) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin,
       round(sum(f.sales)/count(distinct f.order_id)*100,2) as avg_order_value
from fact_sales f
join dim_customer c on f.customer_id = c.customer_id
group by c.customer_name,c.segment
order by total_revenue DESC
limit 10
           
-- ================================================
-- QUERY 20: Customer Segment Revenue Over Time
-- ------------------------------------------------
-- Business Question : How has each segment
--                     performed year over year?
--                     Is any segment growing
--                     faster than others?
-- Dimensions        : Year, Segment
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %
-- Technique         : JOIN (fact → dim_customer
--                     + dim_date), GROUP BY
--                     multiple dimensions
-- ================================================

select 
	   c.segment,
	   d.year,
	   count(distinct f.order_id) as total_orders,
       round(sum(f.sales),2) as total_revenue,
       round(sum(f.profit),2) as total_profit,
       round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin
from fact_sales f
join dim_customer c on f.customer_id = c.customer_id
join dim_date d on f.date_id = d.date_id
group by c.segment,d.year
order by d.year, total_revenue DESC

-- ================================================
-- QUERY 21: Customer Order Frequency
-- ------------------------------------------------
-- Business Question : How many customers are
--                     one-time buyers vs repeat
--                     customers?
-- Dimensions        : Order Frequency Band
-- Metrics           : Customer Count,
--                     % of Total Customers,
--                     Total Revenue
-- Technique         : Two CTEs — first counts
--                     orders per customer, second
--                     buckets into frequency bands
-- ================================================

with tbl_1 as (
select customer_id,
       count(distinct order_id) order_per_customer,
       round(sum(sales),2) as total_revenue,
	  (case WHEN count(distinct order_id) = 1  THEN '1. One-time buyer'
            WHEN count(distinct order_id) <= 3 THEN '2. Occasional (2-3)'
            WHEN count(distinct order_id) <= 6 THEN '3. Regular (4-6)'
            WHEN count(distinct order_id) <= 10 THEN '4. Loyal (7-10)'
            ELSE                        '5. Champion (10+)' end) as customer_loyalty
from fact_sales
group by customer_id
order by order_per_customer
),
tbl_2 as (
select 
      customer_loyalty,
      count(customer_id) as customer_count,
      sum(total_revenue) as total_revenue
from tbl_1
group by customer_loyalty
)
select *,
      round(customer_count/sum(customer_count) over() ,2) as customer_percentage from tbl_2

-- ================================================
-- QUERY 22: Cumulative Revenue Distribution
--           (Pareto / 80-20 Analysis)
-- ------------------------------------------------
-- Business Question : How is revenue concentrated
--                     across customers? At what
--                     point do we reach 80% of
--                     total revenue and how many
--                     customers does that represent?
-- Dimensions        : Customer ranked by revenue
-- Metrics           : Individual Revenue,
--                     Running Total,
--                     Cumulative Revenue %
-- Technique         : CTE + ROW_NUMBER() for ranking
--                     + SUM() OVER (ORDER BY) for
--                     running total
--                     Read cumulative_pct to find
--                     the 80% threshold row
-- ================================================


with tbl_1 as 
(select
      c.customer_name,
      c.segment,
      sum(f.sales) as total_revenue,
      rank() over (order by sum(f.sales) DESC) as customer_rankings 
from fact_sales f
join dim_customer c on f.customer_id = c.customer_id
group by c.customer_name,c.segment
order by total_revenue
),
tbl_2 as (
select *,
      sum(total_revenue) over(order by total_revenue DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) as cumulative_revenue,
      sum(total_revenue) over() as grand_total
      from tbl_1
)
select customer_name,
       segment,
       customer_rankings,
       total_revenue,
       cumulative_revenue,
       round(cumulative_revenue/grand_total*100,2) as cumulative_pct 
from tbl_2
limit 25


-- ================================================
-- QUERY 23: Unprofitable Customer Detection
-- ------------------------------------------------
-- Business Question : Which customers are
--                     "Losing Horses" — where more
--                     than 50% of their orders
--                     generate a loss?
-- Dimensions        : Customer Name, Segment
-- Metrics           : Total Orders, Loss Orders,
--                     Loss Order %, Total Revenue,
--                     Total Profit, Customer Label
-- Technique         : Three CTEs:
--                     1. order_profit: aggregates
--                        to order level
--                     2. order_flags: flags each
--                        order as profit/loss
--                     3. customer_summary: counts
--                        per customer, applies
--                        50% threshold label
-- ================================================

with tbl_1 as 
(
select 
      customer_id,
      order_id,
      round(sum(profit),2) as order_profit,
      SUM(sales)  AS order_revenue,
      (case when round(sum(profit),2) < 0 then 1 else 0 end) as is_loss_order 
from fact_sales
group by customer_id,order_id
),
customer_summary as (
select customer_id,
       count(order_id) as total_orders,
       sum(is_loss_order) as loss_orders,
       ROUND(SUM(is_loss_order) * 100.0 /
              COUNT(order_id), 2)           AS loss_order_pct,
	   ROUND(SUM(order_revenue), 2)        AS total_revenue,
       ROUND(SUM(order_profit), 2)         AS total_profit,
       CASE
            WHEN SUM(is_loss_order) * 1.0 /
                 COUNT(order_id) > 0.5
            THEN 'Losing Horse'
            ELSE 'Profitable'
        END                                 AS customer_label
from tbl_1
group by customer_id
)
select 
    c.customer_name,
    c.segment,
    cs.total_orders,
    cs.loss_orders,
    cs.loss_order_pct,
    cs.total_revenue,
    cs.total_profit,
    cs.customer_label

from customer_summary cs
join dim_customer c on cs.customer_id = c.customer_id
where customer_label = "Losing Horse"
order by loss_order_pct 

-- ================================================
-- QUERY 24a: Losing Horse Customers vs
--           Discount Behaviour
-- ------------------------------------------------
-- Business Question : Do "Losing Horse" customers
--                     receive significantly higher
--                     discounts than profitable
--                     customers? Is heavy discounting
--                     the root cause of customer
--                     level losses?
-- Dimensions        : Customer Label
--                     (Losing Horse vs Profitable)
-- Metrics           : Customer Count, Avg Discount,
--                     Avg Loss Order %,
--                     Total Revenue, Total Profit,
--                     Avg Order Value,
--                     Profit Margin %
-- Technique         : Four CTEs building on
--                     Query 23 logic + AVG discount
--                     aggregation per customer,
--                     final GROUP BY label
--                     to compare two segments
-- ================================================

with tbl_1 as 
(
select 
      customer_id,
      order_id,
      round(sum(profit),2) as order_profit,
      SUM(sales)  AS order_revenue,
      avg(discount) as avg_discount,
      (case when round(sum(profit),2) < 0 then 1 else 0 end) as is_loss_order 
from fact_sales
group by customer_id,order_id
),
customer_summary as (
select customer_id,
       count(order_id) as total_orders,
       sum(is_loss_order) as loss_orders,
       ROUND(SUM(is_loss_order) * 100.0 /
              COUNT(order_id), 2)           AS loss_order_pct,
	   ROUND(SUM(order_revenue), 2)        AS total_revenue,
       ROUND(SUM(order_profit), 2)         AS total_profit,
       ROUND(AVG(avg_discount) * 100, 2)   AS avg_discount_pct,
       CASE
            WHEN SUM(is_loss_order) * 1.0 /
                 COUNT(order_id) > 0.5
            THEN 'Losing Horse'
            ELSE 'Profitable'
        END                                 AS customer_label
from tbl_1
group by customer_id
)
SELECT
    customer_label,
    COUNT(*)                                AS customer_count,
    ROUND(AVG(loss_order_pct), 2)           AS avg_loss_order_pct,
    ROUND(AVG(avg_discount_pct), 2)         AS avg_discount_pct,
    ROUND(SUM(total_revenue), 2)            AS total_revenue,
    ROUND(SUM(total_profit), 2)             AS total_profit,
    ROUND(SUM(total_profit) /
          SUM(total_revenue) * 100, 2)      AS profit_margin_pct
FROM customer_summary
GROUP BY customer_label
ORDER BY customer_label

-- ================================================
-- QUERY 24b: Losing Horse Customer Detail
-- ------------------------------------------------
-- Business Question : Who specifically are the
--                     losing horse customers and
--                     what does their order
--                     behaviour look like?
-- Dimensions        : Customer Name, Segment
-- Metrics           : Total Orders, Loss Orders,
--                     Loss %, Avg Discount,
--                     Total Revenue, Total Profit
-- Technique         : Same CTEs as Query 24,
--                     filter to Losing Horse only,
--                     order by worst loss % first
-- ================================================
WITH order_profit AS (
    SELECT
        f.order_id,
        f.customer_id,
        SUM(f.sales)    AS order_revenue,
        SUM(f.profit)   AS order_profit,
        AVG(f.discount) AS avg_discount
    FROM fact_sales f
    GROUP BY f.order_id, f.customer_id
),
order_flags AS (
    SELECT
        customer_id,
        order_revenue,
        order_profit,
        avg_discount,
        CASE
            WHEN order_profit < 0 THEN 1
            ELSE 0
        END             AS is_loss_order
    FROM order_profit
),
customer_summary AS (
    SELECT
        customer_id,
        COUNT(*)                            AS total_orders,
        SUM(is_loss_order)                  AS loss_orders,
        ROUND(SUM(is_loss_order) * 100.0 /
              COUNT(*), 2)                  AS loss_order_pct,
        ROUND(SUM(order_revenue), 2)        AS total_revenue,
        ROUND(SUM(order_profit), 2)         AS total_profit,
        ROUND(AVG(avg_discount) * 100, 2)   AS avg_discount_pct,
        CASE
            WHEN SUM(is_loss_order) * 1.0 /
                 COUNT(*) > 0.5
            THEN 'Losing Horse'
            ELSE 'Profitable'
        END                                 AS customer_label
    FROM order_flags
    GROUP BY customer_id
)
SELECT
    c.customer_name,
    c.segment,
    cs.total_orders,
    cs.loss_orders,
    cs.loss_order_pct,
    cs.avg_discount_pct,
    cs.total_revenue,
    cs.total_profit
FROM customer_summary cs
JOIN dim_customer c ON cs.customer_id = c.customer_id
WHERE cs.customer_label = 'Losing Horse'
ORDER BY cs.loss_order_pct DESC
limit 25

-- ================================================
-- Section 6 : Discount Impact Analysis
-- ================================================
-- ================================================
-- QUERY 25: Discount Distribution Overview
-- ------------------------------------------------
-- Business Question : How are discounts distributed
--                     across orders? What proportion
--                     of orders carry heavy discounts?
-- Dimensions        : Discount Band
-- Metrics           : Order Count, Order %,
--                     Total Revenue, Total Profit,
--                     Profit Margin %
-- Technique         : CASE to bucket discounts,
--                     COUNT DISTINCT orders,
--                     window function for % of total
-- ==================================================
select
	 (case when discount = 0  then 'no discount'
		   when discount between 0 and 0.10 then '1.low(1-10%)'
           when discount between 0.11 and 0.20 then '2.medium(11-20%)'
           when discount between 0.21 and 0.30 then '3.high(21-30%)'
           else '4.very high (>30%)' end) as discount_bands,
	 count(distinct order_id) as order_count,
     count(*) as line_items,
     round(count(distinct order_id)/sum(count(distinct order_id)) over()*100,2) as order_percentage,
	  round(sum(sales),2) as total_revenue,
	  round(sum(profit),2) as total_profit,
	  round(sum(profit)/sum(sales)*100,2) as profit_margin
from fact_sales
group by discount_bands

-- ================================================
-- QUERY 26: Discount Impact by Category
-- ------------------------------------------------
-- Business Question : Which category is most
--                     damaged by discounting?
--                     Does Furniture's poor margin
--                     come from heavy discounting?
-- Dimensions        : Category, Discount Band
-- Metrics           : Total Orders, Total Revenue,
--                     Total Profit, Profit Margin %
-- Technique         : JOIN (fact → dim_product),
--                     CASE for discount bands,
--                     GROUP BY two dimensions
-- ================================================
select
	  p.category, 
	 (case when discount = 0  then 'no discount'
		   when discount between 0 and 0.10 then '1.low(1-10%)'
           when discount between 0.11 and 0.20 then '2.medium(11-20%)'
           when discount between 0.21 and 0.30 then '3.high(21-30%)'
           else '4.very high (>30%)' end) as discount_bands,		
	  count(distinct f.order_id) as total_orders,
      round(sum(f.sales),2) as total_revenue,
      round(sum(f.profit),2) as total_profit,
      round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin	
from fact_sales f
join dim_product p on f.product_id = p.product_id
group by p.category,discount_bands

-- ================================================
-- QUERY 27: Discount Impact by Region
-- ------------------------------------------------
-- Business Question : Which regions apply the
--                     heaviest discounts? Does
--                     this explain the negative
--                     margins in Texas, Ohio,
--                     and Pennsylvania?
-- Dimensions        : Region, Discount Band
-- Metrics           : Total Orders, Avg Discount %,
--                     Total Revenue, Profit Margin %
-- Technique         : JOIN (fact → dim_location),
--                     GROUP BY region + discount band,
--                     AVG discount per region
-- ================================================

select
	  l.region, 
	  sum(case when f.discount > 0.2  then 1 else 0 end) as heavy_discount_lines,
      round(sum(case when f.discount > 0.2  then 1 else 0 end)*100/count(*),2) as heavy_discount_pct,
	  count(distinct f.order_id) as total_orders,
      round(sum(f.sales),2) as total_revenue,
      round(sum(f.profit),2) as total_profit,
      round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin
from fact_sales f
join dim_location l on f.location_id = l.location_id
group by l.region

-- ================================================
-- QUERY 28: Profitability Without Discounting
-- ------------------------------------------------
-- Business Question : What would total profit
--                     look like if we eliminated
--                     all discounts above 20%?
--                     What is the cost of heavy
--                     discounting to the business?
-- Dimensions        : Scenario comparison
-- Metrics           : Actual profit vs
--                     simulated profit,
--                     profit opportunity lost
-- Technique         : CASE to simulate scenarios,
--                     SUM across conditions
-- ================================================
with tbl_1 as (
select profit,
       (case when discount > 0.2 then "high" else "normal" end) as discount_label,
       (case when discount > 0.20 then ROUND(
            (sales / (1 - discount)) * (1 - 0.20)
            - (sales - profit)
        , 2)else profit end) as simulated_profit
from fact_sales
)
select 
       discount_label,
       sum(profit) as actual_profit,
	   sum(simulated_profit) as total_simulated_profit,
       sum(simulated_profit) - sum(profit) as profit_opportunity_cost,
       round((sum(simulated_profit) - sum(profit))*100/abs(sum(profit))) as pct_improvement
       
from tbl_1
group by discount_label

-- ================================================
-- QUERY 29: Discount vs Profit Margin
--           Correlation by Sub-Category
-- ------------------------------------------------
-- Business Question : Across sub-categories,
--                     does higher average discount
--                     consistently lead to lower
--                     profit margin?
-- Dimensions        : Category, Sub-Category
-- Metrics           : Avg Discount %, Profit Margin %,
--                     Total Revenue
-- Technique         : JOIN (fact → dim_product),
--                     GROUP BY sub-category,
--                     ORDER BY avg discount DESC
--                     to show correlation visually
-- ================================================

select 
       p.category,
       p.sub_category,
       round(avg(f.discount)*100,2) as avg_discount,
       sum(f.sales) as total_revenue,
       round(sum(f.profit),2) as total_profit
from fact_sales f
join dim_product p on f.product_id = p.product_id
group by p.category,p.sub_category
limit 25       

-- ================================================
-- QUERY 30: Top States by Heavy Discount Usage
-- ------------------------------------------------
-- Business Question : Which specific states apply
--                     the most heavy discounts?
--                     Does this match our negative
--                     profit states from Section 2?
-- Dimensions        : State, Region
-- Metrics           : Total Orders, Avg Discount %,
--                     Heavy Discount Line %,
--                     Profit Margin %
-- Technique         : JOIN (fact → dim_location),
--                     HAVING to filter states with
--                     meaningful order volume,
--                     ORDER BY avg discount DESC
-- ================================================

select
      l.region,
      l.state,
      count(distinct f.order_id) as total_orders,
      round(avg(f.discount)*100,2) as avg_discount_pct,
      round(sum(case when f.discount > 0.2 then 1 else 0 end)/count(*)*100,2) as heavy_discount_line,
      round(sum(f.profit)/sum(f.sales)*100,2) as profit_margin
from fact_sales f
join dim_location l on f.location_id = l.location_id
group by l.region,l.state
having total_orders >=20
order by avg_discount_pct DESC
limit 25