sql-- ================================================
-- RetailFlow SQL Analytics Project
-- File: 02_cleaning.sql
-- Purpose: Type correction and data quality fixes
-- Run after: 01_staging.sql + load_staging_retail.sql
-- ================================================

USE retail;

-- ================================================
-- SECTION 1: Create cleaned_tbl
-- Convert all VARCHAR columns to correct types
-- Use CREATE TABLE AS SELECT to preserve staging_retail
-- Date format in source: MM/DD/YYYY → converted to DATE
-- ================================================

DROP TABLE IF EXISTS cleaned_tbl;
CREATE TABLE cleaned_tbl AS
SELECT
    CAST(row_id      AS UNSIGNED)               AS row_id,
    order_id,
    STR_TO_DATE(order_date, '%m/%d/%Y')         AS order_date,
    STR_TO_DATE(ship_date,  '%m/%d/%Y')         AS ship_date,
    ship_mode,
    customer_id,
    customer_name,
    segment,
    country,
    city,
    state,
    postal_code,
    region,
    product_id,
    category,
    sub_category,
    product_name,
    CAST(sales    AS DECIMAL(10,2))             AS sales,
    CAST(quantity AS UNSIGNED)                  AS quantity,
    CAST(discount AS DECIMAL(4,2))              AS discount,
    CAST(profit   AS DECIMAL(10,2))             AS profit
FROM staging_retail;

-- ================================================
-- SECTION 2: Data Quality Issue 1
-- Duplicate Customer IDs — Harry Olson
-- Problem: Same customer assigned 4 different IDs
-- Detection: GROUP_CONCAT(DISTINCT customer_id)
-- Fix: Remap 3 incorrect IDs to canonical ID
-- Canonical logic: earliest order date = original ID
-- ================================================

-- Detection query
SELECT
    customer_name,
    city,
    state,
    postal_code,
    COUNT(DISTINCT customer_id)         AS id_count,
    GROUP_CONCAT(DISTINCT customer_id)  AS all_ids
FROM cleaned_tbl
GROUP BY customer_name, city, state, postal_code
HAVING id_count > 1;

-- Fix: remap incorrect IDs to canonical
SET SQL_SAFE_UPDATES = 0;
UPDATE cleaned_tbl
SET customer_id = 'HO-14635'
WHERE customer_name = 'Harry Olson'
AND customer_id IN ('HO-14636', 'HO-14637', 'HO-14638');
SET SQL_SAFE_UPDATES = 1;

-- Verification: expect 1
SELECT COUNT(DISTINCT customer_id) AS should_be_1
FROM cleaned_tbl
WHERE customer_name = 'Harry Olson';

-- ================================================
-- SECTION 3: Data Quality Issue 2
-- Duplicate Product IDs — Same product, multiple IDs
-- Problem: 17 products had multiple product_ids
-- Detection: COUNT(DISTINCT product_id) per product_name
-- Fix: ROW_NUMBER() to identify canonical ID (most orders)
-- ================================================

-- Detection query
SELECT
    product_name,
    COUNT(DISTINCT product_id)        AS id_count,
    GROUP_CONCAT(DISTINCT product_id) AS all_ids
FROM cleaned_tbl
GROUP BY product_name
HAVING id_count > 1
ORDER BY id_count DESC;

-- Build canonical ID mapping table
DROP TABLE IF EXISTS product_id_mapping;
CREATE TABLE product_id_mapping AS
SELECT product_name, product_id AS canonical_id
FROM (
    SELECT
        product_name,
        product_id,
        ROW_NUMBER() OVER (
            PARTITION BY product_name
            ORDER BY COUNT(DISTINCT order_id) DESC
        ) AS rn
    FROM cleaned_tbl
    GROUP BY product_name, product_id
) ranked
WHERE rn = 1;

-- Verify mapping: all three counts must be equal
SELECT
    COUNT(*)                     AS total_rows,
    COUNT(DISTINCT product_name) AS unique_products,
    COUNT(DISTINCT canonical_id) AS unique_ids
FROM product_id_mapping;

-- ================================================
-- SECTION 4: Data Quality Issue 3
-- Conflicting Product IDs — Same ID, different products
-- Problem: 32 IDs shared across completely different products
-- Detection: canonical_id count mismatch in mapping table
-- Fix: CTE + ROW_NUMBER to assign synthetic -2 suffix IDs
-- ================================================

-- Find conflicting IDs
DROP TABLE IF EXISTS conflicting_ids;
CREATE TABLE conflicting_ids AS
SELECT canonical_id
FROM product_id_mapping
GROUP BY canonical_id
HAVING COUNT(DISTINCT product_name) > 1;

-- Verify: should return 32 rows
SELECT COUNT(*) AS conflicting_id_count
FROM conflicting_ids;

-- Step 3: fix non-conflicting duplicates first
-- LEFT JOIN IS NULL is faster than NOT IN for large tables
SET SQL_SAFE_UPDATES = 0;
UPDATE cleaned_tbl c
JOIN product_id_mapping m ON c.product_name = m.product_name
LEFT JOIN conflicting_ids ci ON m.canonical_id = ci.canonical_id
SET c.product_id = m.canonical_id
WHERE ci.canonical_id IS NULL;
SET SQL_SAFE_UPDATES = 1;

-- Step 4: resolve conflicting IDs with synthetic suffix
-- Rank 1 product (most orders) keeps original ID
-- All others get original ID + '-2' suffix
DROP TABLE IF EXISTS conflict_resolution;
CREATE TABLE conflict_resolution AS
WITH ranked AS (
    SELECT
        product_name,
        product_id,
        COUNT(DISTINCT order_id) AS order_count,
        ROW_NUMBER() OVER (
            PARTITION BY product_id
            ORDER BY COUNT(DISTINCT order_id) DESC
        ) AS rn
    FROM cleaned_tbl
    WHERE product_id IN (SELECT canonical_id FROM conflicting_ids)
    GROUP BY product_name, product_id
)
SELECT
    product_name,
    product_id   AS old_id,
    CASE
        WHEN rn = 1 THEN product_id
        ELSE CONCAT(product_id, '-2')
    END          AS new_id
FROM ranked;

-- Verify: all three counts must be equal
SELECT
    COUNT(*)                     AS total_rows,
    COUNT(DISTINCT product_name) AS unique_products,
    COUNT(DISTINCT new_id)       AS unique_new_ids
FROM conflict_resolution;

-- Apply conflict resolution
SET SQL_SAFE_UPDATES = 0;
UPDATE cleaned_tbl c
JOIN conflict_resolution r
    ON c.product_name = r.product_name
    AND c.product_id  = r.old_id
SET c.product_id = r.new_id;
SET SQL_SAFE_UPDATES = 1;

-- Manual fix: DAX Wood Document Frame outlier
SET SQL_SAFE_UPDATES = 0;
UPDATE cleaned_tbl
SET product_id = 'FUR-FU-10001473'
WHERE product_name = 'DAX Wood Document Frame'
AND product_id != 'FUR-FU-10001473';
SET SQL_SAFE_UPDATES = 1;

-- ================================================
-- FINAL VERIFICATION
-- All checks must pass before moving to 03_schema.sql
-- ================================================

-- 1. Row count intact?
SELECT COUNT(*) AS total_rows FROM cleaned_tbl;   -- expect 10194

-- 2. Same product, multiple IDs? expect 0 rows
SELECT product_name, COUNT(DISTINCT product_id) AS id_count
FROM cleaned_tbl
GROUP BY product_name
HAVING id_count > 1;

-- 3. Same ID, different products? expect 0 rows
SELECT product_id, COUNT(DISTINCT product_name) AS name_count
FROM cleaned_tbl
GROUP BY product_id
HAVING name_count > 1;

-- 4. Product counts match?
SELECT
    COUNT(DISTINCT product_name) AS unique_names,
    COUNT(DISTINCT product_id)   AS unique_ids
FROM cleaned_tbl;

-- 5. Harry Olson resolved?
SELECT COUNT(DISTINCT customer_id) AS should_be_1
FROM cleaned_tbl
WHERE customer_name = 'Harry Olson';






