# RetailFlow — End-to-End SQL Data Modelling and Analytics Project

> A complete data modelling and analytics project built from scratch on a US retail sales dataset. From a raw, untyped CSV to a normalized star schema — with analytical queries, reusable views, parameterized stored procedures, and custom functions designed for long-term business use.

![MySQL](https://img.shields.io/badge/MySQL-8.0-blue)
![Status](https://img.shields.io/badge/Status-Complete-green)
![Schema](https://img.shields.io/badge/Schema-Star-orange)
![Rows](https://img.shields.io/badge/Rows-10%2C194-lightgrey)
![Tables](https://img.shields.io/badge/Fact%20+%20Dims-5%20Tables-purple)

---

## What This Project Is — And What It Isn't

Most SQL portfolio projects import a clean dataset and write SELECT queries against it.
**This project does not do that.**

RetailFlow was built the way an analyst would approach it in a real organisation:

- The raw data arrived as a **single flat CSV** — untyped, with duplicate IDs, conflicting product codes, and postal code anomalies
- Every schema design decision was **justified by evidence from the data**, not convention
- The database was built not just to answer today's questions, but to serve as a **sustainable analytical foundation** — with views, stored procedures, and functions that the next person can use immediately without rebuilding anything from scratch
- The analysis went beyond standard dimensional reporting to **uncover a hidden business problem** — a discount policy silently destroying profitability across specific regions, customers, and products

---

## Problem Statement

> *"As an analyst at RetailFlow, I need to understand which customers, products, and regions drive revenue and profit — and how performance trends over time — so I can make informed decisions about where to focus sales and marketing effort."*

---

## Dataset

| Attribute | Detail |
|---|---|
| Source | US Retail Sales — flat CSV export |
| Rows | 10,194 |
| Columns | 21 |
| Date Range | 2023 to 2026 |
| Geography | United States and Canada |
| Format on arrival | All 21 columns as VARCHAR — completely flat and denormalized |

---

## KPIs Defined Before Schema Design

> **Design principle:** KPIs were defined *before* any table was created. This ensured every dimension and measure in the schema had a direct analytical purpose.

| KPI | Definition | Grain |
|---|---|---|
| Total Revenue | SUM(sales) | Month, Region, Category |
| Total Profit | SUM(profit) | Month, Region, Category |
| Profit Margin % | SUM(profit) / SUM(sales) x 100 | Category, Sub-Category |
| Average Order Value | SUM(sales) / COUNT(DISTINCT order_id) | Month, Segment |
| Customer Lifetime Value | Total revenue per customer | Customer |
| Top Products | Ranked by revenue within category | Quarter |
| Regional Performance | Revenue and profit by region and state | Region, State |
| Discount Impact | Profit simulation at different discount thresholds | Discount Band |

---

## Pipeline Architecture

```
raw CSV (us_retail.csv)
        ↓
staging_retail          ← all VARCHAR, no constraints, permanent raw backup
        ↓  CAST + STR_TO_DATE
cleaned_tbl             ← correct types, dates fixed, data quality resolved
        ↓  INSERT ... SELECT DISTINCT
dim_customer            ← customer_id, customer_name, segment
dim_product             ← product_id, product_name, category, sub_category
dim_location            ← location_id, postal_code, city, state, region, country
dim_date                ← date_id (YYYYMMDD), full_date, month, quarter, year
        ↓  INSERT with FK constraints
fact_sales              ← measures + FK pointers, indexed
        ↓
Views (6)               ← reusable reporting layer
Stored Procedures (4)   ← parameterized reporting
Functions (3)           ← reusable business logic
        ↓
Analysis (30 queries)   ← KPI answers across 6 business dimensions
```

---

## Schema

![Star Schema](diagrams/star_schema.png)

```
                    dim_date
                       │
dim_customer ───── fact_sales ───── dim_product
                       │
                  dim_location
```

| Table | Rows | Purpose |
|---|---|---|
| fact_sales | 10,194 | One row per line item — measures and FK pointers |
| dim_customer | 800 | Customer name and segment |
| dim_product | 1,849 | Product name, category, sub-category |
| dim_location | 655 | City, state, region, country |
| dim_date | 1,242 | Date attributes — month, quarter, year, weekend flag |

**Key design decisions:**

| Decision | Rationale |
|---|---|
| Star over snowflake | category and sub_category kept flat in dim_product — only 3 categories, an extra join adds no analytical value |
| Surrogate key for dim_location | City name alone is not unique — 50+ US cities appear in multiple states; Vancouver exists in both the US and Canada |
| date_id as YYYYMMDD integer | Human-readable and enables fast integer range queries without date functions |
| sale_id as sole primary key | Composite key assumption (order_id + product_id) was disproved — the same product can appear twice in one order |
| 3-column JOIN on location | Postal code 92024 maps to two cities — joining on postal_code, city, and state together prevents row duplication |
| ship_mode as a column not a dimension | Only 4 unique values — a separate table would add a join to every query with no analytical benefit |

---

## Data Modelling and Preparation: What Was Resolved Before Analysis

> No analytical query was written until the data was trusted.

### Import Strategy and Challenges
The Workbench Import Wizard crashed on product names containing special characters. Additional blockers included Error 2068 (LOCAL INFILE restriction), Error 1290 (secure_file_priv set to NULL), and an IPv6 binding issue. **Resolution:** a Python script generated a pre-escaped SQL INSERT file batching all 10,194 rows — bypassing all import tooling and loading cleanly through the SQL editor.

### Wrong Data Types and Silent Date Failures
All 21 columns arrived as VARCHAR. An initial `STR_TO_DATE` attempt with the wrong format string silently produced NULL for every date without raising an error. **Resolution:** corrected format string to `'%m/%d/%Y'`. Created `cleaned_tbl` using `CREATE TABLE AS SELECT ... CAST() + STR_TO_DATE()`, keeping staging intact as a permanent backup.

### Duplicate Customer IDs
Customer Harry Olson was assigned 4 different `customer_id` values in the source system, all with identical address details. **Resolution:** canonical ID identified by earliest order date. Three incorrect IDs remapped via `UPDATE ... WHERE customer_id IN (...)`.

### Same Product, Multiple IDs (17 products)
Seventeen products had multiple `product_id` values — Staples alone had 10 different IDs. **Resolution:** `ROW_NUMBER() OVER (PARTITION BY product_name ORDER BY COUNT(DISTINCT order_id) DESC)` identified the canonical ID (most used equals most stable). Applied via bulk `UPDATE JOIN` with `LEFT JOIN ... IS NULL`, which is faster than `NOT IN` on large tables.

### Same ID, Different Products (32 IDs)
Mapping table verification revealed 32 product IDs shared across completely different products (for example, Samsung Galaxy Note 2 and Aastra VoIP phone sharing `TEC-PH-10002200`). **Resolution:** CTE plus `ROW_NUMBER()` two-pass strategy — rank 1 product keeps the original ID, others receive a synthetic `-2` suffix. Flagged as `is_synthetic_id` in dim_product for transparency.

### Postal Code Fan-Out
Postal code 92024 mapped to two cities in dim_location, causing 39 duplicate rows in fact_sales during the INSERT. **Resolution:** tightened the JOIN condition to match on `postal_code + city + state`, guaranteeing exactly one location match per row.

### Composite Key Assumption Disproved
Initial assumption: `(order_id + product_id)` uniquely identifies every row. Disproved when a UNIQUE index failed — 11 cases exist where the same product appears twice in one order with different quantities. **Resolution:** `sale_id` confirmed as the sole reliable primary key. `COUNT(DISTINCT order_id)` used throughout for order counts rather than `COUNT(*)`.

---

## Key Business Findings

### Overall Performance
- **$2,326,534** total revenue across 5,111 orders and 800 customers
- **12.56%** overall profit margin — **$292,297** total profit
- **$455** average order value

### Category Performance
| Category | Revenue | Profit | Margin |
|---|---|---|---|
| Technology | $839,893 | $146,544 | 17.45% |
| Office Supplies | $731,893 | $126,023 | 17.22% |
| Furniture | $754,747 | $19,729 | 2.61% |

> Furniture appears to underperform — but the discount analysis below reveals this is entirely caused by discount policy, not the product category itself.

### Regional Performance
| Region | Revenue | Margin | Avg Discount |
|---|---|---|---|
| West | $739,813 | 14.98% | 7.28% |
| East | $691,828 | 13.71% | moderate |
| South | $391,721 | 11.93% | moderate |
| Central | $503,170 | 7.92% | 39% and above in top states |

- 12 states are operating at a loss. Texas alone lost $25,729 despite generating $170,187 in revenue
- Every negative-profit state appears in the top 10 heaviest-discounting states

### Time Series
- Q4 dominates every year, averaging 2.4 times more revenue than Q1
- Business is growing: Q4 revenue increased 56% from 2023 to 2026
- January consistently loses 54 to 75% of December revenue, every year without exception
- 2026 November is the best single month on record at $118,454

### Customer Analysis

Two customer classification labels were initially defined. A **Losing Horse** customer is one where more than 50% of their individual orders generated a net loss, regardless of total revenue. This distinguishes customers with a consistent pattern of unprofitable orders from those with occasional losses on otherwise healthy accounts.

During stored procedure testing, a gap was discovered: Sean Miller, the top revenue customer at $25,043, was classified as Profitable despite a net loss of $1,980. His loss came from two heavily discounted orders rather than a majority of bad orders, so the rule missed him. A third label was added — **Net Loss Customer** — for any customer whose total profit is negative regardless of order frequency.

| Label | Count | Avg Discount | Total Profit |
|---|---|---|---|
| Profitable | 641 | 13.91% | +$362,550 |
| Net Loss Customer | 121 | 19.84% | -$59,037 |
| Losing Horse | 38 | 32.47% | -$11,215 |

The discount gradient across all three tiers is perfectly linear — every step up in average discount corresponds to a worse profitability outcome.

---

## The Central Finding: Discount Policy is the Hidden Problem

> Standard dimensional analysis showed *what* was underperforming. Discount impact analysis revealed *why*.

| Discount Band | Orders | Margin |
|---|---|---|
| No Discount | 2,714 | 29.56% |
| Low (1 to 10%) | 91 | 16.56% |
| Medium (11 to 20%) | 2,469 | 11.54% |
| High (21 to 30%) | 214 | -10.06% |
| Very High (above 30%) | 904 | -48.22% |

**Profit simulation at different discount thresholds:**

| Cap | Opportunity | Improvement |
|---|---|---|
| 20% | $220,214 | +75.34% |
| 15% (recommended) | $305,147 | +104.40% |

A 15% discount ceiling is the optimal recommendation. Profit more than doubles while affecting only 11.5% of order lines.

**The evidence chain:**

```
Texas, Illinois, Ohio, Pennsylvania (highest discount states)
        ↓
All four appear in the top 5 negative-profit states
        ↓
Furniture without discounts: 22.86% margin
Furniture with heavy discounts: -45.90% margin
        ↓
Losing Horse customers: 32.47% avg discount
Net Loss customers:     19.84% avg discount
Profitable customers:   13.91% avg discount
        ↓
The business does not have a product, regional, or customer problem.
It has a discount policy problem. Cap at 15%. Profit improves by 104%.
```

---

## Reusable Analytical Foundation

> One of the explicit goals of this project was to build something the next analyst can use immediately, without rebuilding anything from scratch.

### Views (6)

| View | Purpose |
|---|---|
| `v_monthly_revenue` | Monthly revenue and MoM growth pre-calculated |
| `v_category_performance` | Category and sub-category metrics including discount behaviour |
| `v_regional_performance` | State and region revenue, profit, and discount aggregation |
| `v_customer_summary` | Full customer profile with three-tier classification embedded |
| `v_discount_impact` | Discount band analysis with profit simulation at 20% cap |
| `v_product_ranking` | Products ranked within category and overall, with loss maker flags |

```sql
SELECT * FROM v_monthly_revenue WHERE year = 2026;
SELECT * FROM v_customer_summary WHERE customer_label = 'Losing Horse';
SELECT * FROM v_product_ranking WHERE is_loss_maker = 1;
SELECT * FROM v_regional_performance WHERE profit_margin_pct < 0;
```

### Stored Procedures (4)

| Procedure | Parameter | Returns |
|---|---|---|
| `sp_yearly_performance` | p_year INT | 5 result sets: summary, category, region, monthly trend, top products |
| `sp_regional_deep_dive` | p_region VARCHAR | 4 result sets: overview vs others, state breakdown, category, discount analysis |
| `sp_customer_profile` | p_customer_id VARCHAR | 4 result sets: summary, order history, top products, discount behaviour |
| `sp_discount_report` | p_threshold DECIMAL | 3 result sets: distribution, profit simulation, most impacted products |

```sql
CALL sp_yearly_performance(2026);
CALL sp_regional_deep_dive('Central');
CALL sp_customer_profile('SM-20320');
CALL sp_discount_report(0.15);
```

### Functions (3)

| Function | Returns | Purpose |
|---|---|---|
| `fn_profit_margin(profit, sales)` | DECIMAL | Profit margin percentage with division-by-zero protection |
| `fn_discount_band(discount)` | VARCHAR | Converts raw discount to readable band label |
| `fn_customer_label(loss_pct, profit)` | VARCHAR | Three-tier customer classification logic |

```sql
SELECT fn_profit_margin(292297, 2326534);     -- returns 12.56
SELECT fn_discount_band(0.35);                -- returns '5. Very High (>30%)'
SELECT fn_customer_label(72.45, -1980);       -- returns 'Losing Horse'
```

---

## SQL Concepts Demonstrated

| Concept | Where Applied |
|---|---|
| Normalization (1NF, 2NF, 3NF) | cleaned_tbl to star schema design |
| Star schema design | All five tables |
| `CAST` and `STR_TO_DATE` | Type correction pipeline |
| `GROUP_CONCAT(DISTINCT ...)` | Detecting ID conflicts across customers and products |
| `ROW_NUMBER() OVER (PARTITION BY ...)` | Product deduplication and top-N rankings |
| `LAG() OVER (ORDER BY ...)` | Month-over-month revenue growth |
| `SUM() OVER (ORDER BY ...)` | Cumulative revenue for Pareto analysis |
| `COUNT(*) OVER (PARTITION BY ...)` | Best and worst labelling within categories |
| Common Table Expressions | Multi-step logic and window function staging |
| `UPDATE ... JOIN` | Bulk ID remapping from mapping tables |
| `LEFT JOIN ... IS NULL` | Faster alternative to NOT IN |
| Foreign keys with ON UPDATE CASCADE | Referential integrity in fact_sales |
| `EXPLAIN` | Index verification and query plan review |
| Profit simulation with CASE WHEN | Discount impact modelling at any threshold |
| Stored procedures with IN parameters | Parameterized annual, regional, customer reports |
| Custom DETERMINISTIC functions | Reusable margin, band, and classification logic |

---

## Project File Structure

```
retailflow-sql-analytics/
├── README.md
├── data/
│   └── us_retail.csv
├── sql/
│   ├── 01_staging.sql           ← database setup and staging table
│   ├── 02_cleaning.sql          ← type correction and data quality fixes
│   ├── 03_schema.sql            ← star schema creation and population
│   ├── 04_indexes.sql           ← index strategy and EXPLAIN verification
│   ├── 05_analysis.sql          ← 30 KPI queries across 6 sections
│   ├── 06_views.sql             ← 6 reusable views
│   ├── 07_stored_procedures.sql ← 4 parameterized procedures
│   └── 08_functions.sql         ← 3 custom functions
├── docs/
│   └── portfolio_project.pdf
└── diagrams/
    └── star_schema.png
```

**Run order:** 01 through 08 sequentially. Each file depends on the previous.

---

## What I Would Do Next

- **Type 2 Slowly Changing Dimensions:** track historical changes to customer segments and product categories over time
- **Partitioning:** partition fact_sales by year for query performance as transaction volume grows
- **Summary tables:** pre-aggregated monthly and quarterly tables to serve dashboards without hitting the fact table directly
- **BI Dashboard:** connect the star schema to Tableau or Power BI for visual KPI reporting accessible to non-SQL users
- **Cohort analysis:** track customer retention by signup month using the date dimension
- **RFM segmentation:** Recency, Frequency, and Monetary scoring for marketing targeting built on top of v_customer_summary
- **Automated data quality checks:** a scheduled stored procedure to flag anomalies on each new data load before they reach the star schema

---

## Tools Used

- **MySQL 8.0** — database engine
- **MySQL Workbench** — query development and schema design
- **Python (pandas)** — pre-escaped SQL INSERT script generation for import
- **VS Code** — SQL file organisation

---

*Built by Prajjwol — Business Data Analytics Student*
*RetailFlow: from raw CSV to analytical foundation — every decision documented.*
