-- ================================================
-- RetailFlow SQL Analytics Project
-- File: 04_indexes.sql
-- Purpose: Index creation for query optimization
-- Run after: 03_schema.sql
-- ================================================

USE retail; ---> pointing to our database

CREATE INDEX product_idx
on dim_proudct(proudct_id)

CREATE INDEX customer_idx
on dim_customer(customer_id)

CREATE INDEX location_idx
on dim_customer(location_id)

------------------------------------
---- For date related queries ------
------------------------------------

CREATE INDEX date_idx
on dim_date(date_id)

------------------------------------------------------------------
-----Composite Index for the one using order_id and prouduct_id---
------------------------------------------------------------------

CREATE INDEX order_product_idx
on fact_sales(customer_id,product_id)