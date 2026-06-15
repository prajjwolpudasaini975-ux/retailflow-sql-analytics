-- ================================================
-- RetailFlow SQL Analytics Project
-- File: 03_schema.sql
-- Purpose: Star schema creation and population
-- Run after: 02_cleaning.sql
-- Tables: dim_customer, dim_product, dim_location,
--         dim_date, fact_sales
-- ================================================

USE retail;

-- ================================================
-- SECTION 1: dim_customer
-- Columns: customer_id (PK), customer_name, segment
-- Dependency: customer_id → customer_name, segment
-- Confirmed: segment is fixed per customer (exploration)
-- ================================================


DROP TABLE IF EXISTS dim_customer
CREATE TABLE dim_customer 
(
customer_id VARCHAR(20) PRIMARY KEY,
customer_name VARCHAR(50),
segment VARCHAR(50)
)
INSERT INTO dim_customer(customer_id, customer_name,segment)
SELECT
distinct customer_id, customer_name,segment
from cleaned_tbl

-- ================================================
-- SECTION 2: dim_product
-- Columns: product_id (PK), product_name, 
--          category, sub_category
-- Dependency: product_id → product_name, 
--             category, sub_category
-- Note: sub_category → category is a 3NF violation
--       deliberately kept flat (star schema decision)
--       only 3 categories, 17 sub-categories
--       splitting adds joins with no analytical benefit
-- ================================================

DROP TABLE IF EXISTS dim_product
CREATE TABLE dim_product
(product_id VARCHAR(20) PRIMARY KEY,
 product_name VARCAHR(20) NOT NULL,
 category VARCHAR(20) NOT NULL,
 sub_category VARCHAR(20) NOT NULL)

INSERT INTO dim_product (proudct_id,product_name,category,sub_category)
SELECT 
DISTINCT product_id,
product_name,
category,
sub_category
from cleaned_tbl

-- ================================================
-- SECTION 3: dim_location
-- Columns: location_id (PK AUTO_INCREMENT),
--          postal_code, city, state, region, country
-- Dependency: postal_code → city → state → region
-- Surrogate key used: city alone not unique
--   (50+ cities appear in multiple states)
--   Vancouver exists in both US and Canada
-- JOIN to fact_sales uses postal_code + city + state
-- ================================================

DROP TABLE IF EXISTS dim_location
CREATE TABLE dim_location
(location_ID INT UNSIGNED PRIMARY KEY AUTO INCREMENT,
 postal_code   VARCHAR(20)   NOT NULL,
 city          VARCHAR(50)   NOT NULL,
 state         VARCHAR(50)   NOT NULL,
 region        VARCHAR(20)   NOT NULL,
 country       VARCHAR(50)   NOT NULL);
INSERT INTO dim_location (postal_code, city, state, region, country)
SELECT DISTINCT
postal_code,
city,
state,
region,
country
from cleaned_tbl

-- ================================================
-- SECTION 4: dim_date
-- Columns: date_id PK (YYYYMMDD integer),
--          full_date, day, month, month_name,
--          quarter, year, day_name, is_weekend
-- date_id format: YYYYMMDD integer
--   → human readable + fast integer range queries
--   → industry standard for date dimensions
-- is_weekend: 1 = Saturday/Sunday, 0 = weekday
-- ================================================

DROP TABLE IF EXISTS dim_date
CREATE TABLE dim_date 
(date_id      INT UNSIGNED PRIMARY KEY , 
 full_date    DATE         NOT NULL, 
 day          TINYINT      NOT NULL, 
 month        TINYINT      NOT NULL, 
 month_name   VARCHAR(10)  NOT NULL, 
 quarter      TINYINT      NOT NULL, 
 year         SMALLINT     NOT NULL,
 day_name     VARCHAR(10)  NOT NULL, 
 is_weekend   TINYINT      NOT NULL)

INSERT INTO dim_date (date_id, full_date,day,month,month_name,quarter,year,day_name,is_weekend)
SELECT
DATE_FORMAT(order_date,'%Y%m%d') as date_id,
order_date as full_date,
day(order_date) as day,
month(order_date) as month,
monthname(order_date) as month_name,
quarter(order_date) as quarter,
year(order_date) as year,
dayname(order_date) as day_name,
case when dayofweek(order_date) in (0,7) then 1 else 0 end as is_weekend

from cleaned_tbl


-- ================================================
-- SECTION 5: fact_sales
-- Central fact table of the star schema
-- Grain: one row = one line item (one product 
--        within one order)
-- Note: (order_id + product_id) is NOT enforced
--       as unique — same product can appear twice
--       in one order with different quantities
--       sale_id is the only reliable PK
-- FK constraints enforce referential integrity
-- INSERT uses 3-column JOIN on dim_location
--   (postal_code + city + state) because postal
--   code 92024 maps to two different cities
-- ================================================

DROP TABLE IF EXISTS fact_sales;
CREATE TABLE fact_sales (
    sale_id      INT UNSIGNED   AUTO_INCREMENT PRIMARY KEY,
    order_id     VARCHAR(20)    NOT NULL,
    customer_id  VARCHAR(20)    NOT NULL,
    product_id   VARCHAR(20)    NOT NULL,
    location_id  INT UNSIGNED   NOT NULL,
    date_id      INT UNSIGNED   NOT NULL,
    ship_date    DATE           NOT NULL,
    ship_mode    VARCHAR(50)    NOT NULL,
    sales        DECIMAL(10,2)  NOT NULL,
    quantity     INT UNSIGNED   NOT NULL,
    discount     DECIMAL(4,2)   NOT NULL,
    profit       DECIMAL(10,2)  NOT NULL,

ALTER TABLE fact_sales
ADD CONSTRAINT fk_customer
FOREIGN KEY (customer_id)
REFERENCES dim_customer(customer_id),

ADD CONSTRAINT fk_location
FOREIGN KEY (location_id)
REFERENCES dim_location(location_id),

ADD CONSTRAINT fk_product
FOREIGN KEY (product_id)
REFERENCES dim_proudct(product_id)

ADD CONSTRAINT fk_date
FOREIGN KEY (date_id)
REFERENCES dim_date(date_id)  
        
INSERT INTO fact_sales (
    order_id, customer_id, product_id,
    location_id, date_id, ship_date, ship_mode,
    sales, quantity, discount, profit
)
SELECT
    c.order_id,
    c.customer_id,
    c.product_id,
    l.location_id,
    DATE_FORMAT(c.order_date, '%Y%m%d'),
    c.ship_date,
    c.ship_mode,
    c.sales,
    c.quantity,
    c.discount,
    c.profit
FROM cleaned_tbl c
JOIN dim_location l ON c.postal_code = l.postal_code
                   AND c.city        = l.city
                   AND c.state       = l.state;
      


-- ================================================
-- FINAL VERIFICATION
-- ================================================

-- Row counts
SELECT COUNT(*) AS fact_rows      FROM fact_sales;     -- expect 10194
SELECT COUNT(*) AS customer_rows  FROM dim_customer;
SELECT COUNT(*) AS product_rows   FROM dim_product;
SELECT COUNT(*) AS location_rows  FROM dim_location;
SELECT COUNT(*) AS date_rows      FROM dim_date;

-- FK integrity: no orphan rows in fact_sales
SELECT COUNT(*) AS orphan_customers
FROM fact_sales f
LEFT JOIN dim_customer c ON f.customer_id = c.customer_id
WHERE c.customer_id IS NULL;                            -- expect 0

SELECT COUNT(*) AS orphan_products
FROM fact_sales f
LEFT JOIN dim_product p ON f.product_id = p.product_id
WHERE p.product_id IS NULL;                             -- expect 0

-- Sales totals match between cleaned_tbl and fact_sales
SELECT SUM(sales) FROM fact_sales;
SELECT SUM(sales) FROM cleaned_tbl;                    -- must match exactly

