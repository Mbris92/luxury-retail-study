-- =============================================================================
-- LUXURY RETAIL STUDY · SQL CONCEPTS & METRICS
-- Repository: luxury-retail-study
-- Scenario: Maison Verre — Fictional Luxury Atelier
-- Analyst: Mikal Brisbon
--
-- This file documents structured SQL study work completed alongside
-- The Atelier Ledger (1837–1880), a Hermès-inspired analytics project.
--
-- Every concept and metric here was written, executed, and verified
-- in PostgreSQL via DB Fiddle. Queries are organized in the order they
-- were studied, from foundational joins through window functions,
-- chained CTEs, and core luxury retail KPIs.
--
-- Two sections:
--   I.  SQL Concepts  — 12 core techniques with annotated examples
--   II. SQL Metrics   — 10 luxury retail KPIs with executable queries
-- =============================================================================


-- =============================================================================
-- SECTION I · SQL CONCEPTS
-- =============================================================================


-- -----------------------------------------------------------------------------
-- SHARED SCHEMA · CONCEPTS 1–5
-- Used across INNER JOIN, three-table JOIN, GROUP BY, ROUND, and Aliases
-- -----------------------------------------------------------------------------

CREATE TABLE clients (
  client_id   INT,
  client_name VARCHAR(50),
  city        VARCHAR(50)
);

CREATE TABLE purchases (
  purchase_id     INT,
  client_id       INT,
  purchase_amount NUMERIC,
  purchase_date   DATE
);

INSERT INTO clients VALUES
  (1, 'Isabelle Fontaine', 'Paris'),
  (2, 'Nikolai Voss',      'Vienna'),
  (3, 'Amara Osei',        'London'),
  (4, 'Céleste Moreau',    'Paris');

INSERT INTO purchases VALUES
  (101, 1, 4200, '1838-03-10'),
  (102, 1, 1800, '1838-07-22'),
  (103, 2, 6500, '1838-04-15'),
  (104, 2, 3200, '1839-01-08'),
  (105, 3, 2900, '1839-05-30'),
  (106, 3, 4100, '1839-09-14'),
  (107, 4, 780,  '1838-11-02'),
  (108, 4, 1200, '1839-03-17');


-- -----------------------------------------------------------------------------
-- CONCEPT 1 · INNER JOIN
-- Connects two tables on a shared key.
-- Excludes any row that does not find a match in the other table.
-- In luxury retail: links client records to their purchase history.
-- -----------------------------------------------------------------------------

SELECT
  c.client_name,
  c.city,
  p.purchase_amount
FROM clients AS c
INNER JOIN purchases AS p
  ON c.client_id = p.client_id;


-- -----------------------------------------------------------------------------
-- CONCEPT 2 · THREE-TABLE JOIN
-- Chains joins through a bridge (junction) table.
-- Used when two tables have no direct shared key — they connect through a middle table.
-- In luxury retail: connects clients → commissions → commissioned pieces.
-- -----------------------------------------------------------------------------

-- Additional schema for this concept
CREATE TABLE commissions (
  commission_id INT,
  client_id     INT
);

CREATE TABLE commission_items (
  item_id        INT,
  commission_id  INT,
  piece_name     VARCHAR(50),
  atelier_price  NUMERIC
);

INSERT INTO commissions VALUES
  (1, 1), (2, 2), (3, 3);

INSERT INTO commission_items VALUES
  (10, 1, 'Silk Evening Gown',    8500),
  (11, 1, 'Embroidered Shawl',    2200),
  (12, 2, 'Leather Travel Case',  6200),
  (13, 3, 'Gold Cuff Bracelet',  12000);

SELECT
  c.client_name,
  coi.piece_name,
  coi.atelier_price
FROM clients AS c
INNER JOIN commissions AS co
  ON co.client_id = c.client_id
INNER JOIN commission_items AS coi
  ON co.commission_id = coi.commission_id;


-- -----------------------------------------------------------------------------
-- CONCEPT 3 · GROUP BY WITH AGGREGATE FUNCTIONS — COUNT, SUM, AVG
-- Collapses multiple rows sharing a value into a single summary row.
-- Aggregate functions perform calculations across each group.
-- Rule: every non-aggregated column in SELECT must appear in GROUP BY.
-- In luxury retail: summarizes orders per craftsman, spend per client.
-- -----------------------------------------------------------------------------

-- Additional schema for this concept
CREATE TABLE craftsmen (
  craftsman_id   INT,
  craftsman_name VARCHAR(50),
  specialty      VARCHAR(50)
);

CREATE TABLE craftsman_commissions (
  commission_id    INT,
  craftsman_id     INT,
  commission_value NUMERIC,
  labour_days      INT
);

INSERT INTO craftsmen VALUES
  (1, 'Henri Rousseau', 'Leather'),
  (2, 'Émile Fontaine', 'Silk'),
  (3, 'Jacques Moreau', 'Metalwork');

INSERT INTO craftsman_commissions VALUES
  (101, 1, 4200, 12),
  (102, 1, 3800, 9),
  (103, 2, 6100, 18),
  (104, 2, 2900, 11),
  (105, 3, 5500, 15),
  (106, 3, 4800, 14),
  (107, 3, 3200, 8);

SELECT
  craftsman_id,
  COUNT(commission_id)   AS total_commissions,
  SUM(labour_days)       AS total_labour_days,
  AVG(commission_value)  AS avg_commission_value
FROM craftsman_commissions
GROUP BY craftsman_id;


-- -----------------------------------------------------------------------------
-- CONCEPT 4 · ROUND()
-- Controls decimal output by rounding to a specified number of places.
-- Applied to aggregates and calculated fields — not to counts.
-- Rule: ask whether the expression can produce a decimal before wrapping ROUND().
-- Counts are whole numbers by definition and do not need rounding.
-- -----------------------------------------------------------------------------

SELECT
  craftsman_id,
  COUNT(commission_id)                    AS total_commissions,
  SUM(labour_days)                        AS total_labour_days,
  ROUND(AVG(commission_value), 2)         AS avg_commission_value
FROM craftsman_commissions
GROUP BY craftsman_id;


-- -----------------------------------------------------------------------------
-- CONCEPT 5 · ALIASES — AS FOR COLUMNS AND TABLES
-- Table aliases: shorthand references to avoid repeating full table names
--   and resolve ambiguity when tables share column names.
-- Column aliases: rename output columns for readability and stakeholder clarity.
-- Rule: column aliases defined in SELECT cannot be used in WHERE or GROUP BY
--   in most databases — they do not exist yet at that point in execution order.
-- -----------------------------------------------------------------------------

SELECT
  c.client_name,
  ROUND(SUM(p.purchase_amount), 2) AS lifetime_spend
FROM orders AS p
INNER JOIN clients AS c
  ON c.client_id = p.client_id
GROUP BY c.client_id;


-- -----------------------------------------------------------------------------
-- CONCEPT 6 · CTE — COMMON TABLE EXPRESSION
-- Defines a temporary named result set at the top of a query.
-- Referenced like a table in the main query below.
-- Exists only for the duration of the query — nothing is saved to the database.
-- Pattern: CTEs prepare and calculate. Main query retrieves, joins, and filters.
-- In luxury retail: stage aggregations before joining for display.
-- -----------------------------------------------------------------------------

WITH commission_totals AS (
  SELECT
    craftsman_id,
    ROUND(SUM(commission_value), 2) AS total_commission_value
  FROM craftsman_commissions
  GROUP BY craftsman_id
)
SELECT
  cr.craftsman_name,
  ct.total_commission_value
FROM commission_totals AS ct
INNER JOIN craftsmen AS cr
  ON ct.craftsman_id = cr.craftsman_id;


-- -----------------------------------------------------------------------------
-- CONCEPT 7 · CHAINED CTEs
-- Multiple CTEs defined in sequence, each able to reference the previous.
-- Separated by commas. Main query draws from whichever CTE it needs.
-- Use case: when the answer requires multiple analytical layers —
--   calculate totals first, then percentages of those totals, then filter.
-- CROSS JOIN is used when one CTE returns a single summary value
--   that needs to be attached to every row in another result.
-- -----------------------------------------------------------------------------

WITH total_commission_value AS (
  SELECT
    craftsman_id,
    ROUND(SUM(commission_value), 2) AS total_commission
  FROM craftsman_commissions
  GROUP BY craftsman_id
),
grand_total_value AS (
  SELECT SUM(total_commission) AS grand_total
  FROM total_commission_value
)
SELECT
  cr.craftsman_name,
  tc.total_commission,
  ROUND(tc.total_commission / gt.grand_total * 100, 2) AS percentage_of_grand_total
FROM craftsmen AS cr
INNER JOIN total_commission_value AS tc
  ON tc.craftsman_id = cr.craftsman_id
CROSS JOIN grand_total_value AS gt
ORDER BY percentage_of_grand_total DESC;


-- -----------------------------------------------------------------------------
-- SHARED SCHEMA · CONCEPTS 8–12
-- Used across window functions, ROWS BETWEEN, CASE WHEN, NULL handling,
-- and ORDER BY behavior
-- -----------------------------------------------------------------------------

CREATE TABLE atelier_sales (
  sale_id     INT,
  sale_date   DATE,
  sale_amount NUMERIC
);

INSERT INTO atelier_sales VALUES
  (1, '1837-03-15', 1200),
  (2, '1837-06-22', 850),
  (3, '1837-09-10', 2100),
  (4, '1838-02-04', 1750),
  (5, '1838-07-18', 3200),
  (6, '1839-01-30', 980),
  (7, '1839-08-14', 2750);


-- -----------------------------------------------------------------------------
-- CONCEPT 8 · WINDOW FUNCTIONS — SUM() OVER() AND LAG() OVER()
-- Perform calculations across a set of rows without collapsing them.
-- Unlike GROUP BY, every row is preserved — a new calculated column is added.
--
-- SUM() OVER(ORDER BY ...): accumulates a running total row by row.
-- LAG(): retrieves the value from the previous row in the specified order.
--   The first row always returns NULL — there is no prior row to look back at.
--
-- In luxury retail: running revenue totals, period-over-period comparisons.
-- -----------------------------------------------------------------------------

-- Running total
SELECT
  sale_date,
  sale_amount,
  SUM(sale_amount) OVER (ORDER BY sale_date) AS running_total_revenue
FROM atelier_sales;

-- Prior period value using LAG
SELECT
  sale_date,
  sale_amount,
  LAG(sale_amount) OVER (ORDER BY sale_date) AS prior_sale_amount
FROM atelier_sales;


-- -----------------------------------------------------------------------------
-- CONCEPT 9 · ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
-- An explicit window frame clause that defines exactly which rows the window
-- function includes in its calculation for each row.
-- Translation: sum everything from the very first row up to and including
-- the current row.
-- Writing this explicitly makes intent unambiguous across all SQL databases
-- and all readers — professional work does not rely on defaults.
-- -----------------------------------------------------------------------------

SELECT
  sale_date,
  sale_amount,
  SUM(sale_amount) OVER (
    ORDER BY sale_date
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
  ) AS running_total_revenue
FROM atelier_sales
ORDER BY sale_date;


-- -----------------------------------------------------------------------------
-- CONCEPT 10 · CASE WHEN — CONDITIONAL LOGIC AND ERA LABELING
-- SQL's if/then statement. Evaluates a condition row by row and returns
-- a different value depending on whether the condition is true.
-- Evaluated in order — stops at the first match.
-- Use >= thresholds rather than BETWEEN for decimal-safe range logic.
-- In luxury retail: tier labeling, era classification, flag columns.
-- -----------------------------------------------------------------------------

SELECT
  sale_date,
  sale_amount,
  CASE
    WHEN sale_amount >= 2500 THEN 'Grand Commission'
    WHEN sale_amount >= 1000 THEN 'Standard Commission'
    ELSE 'Modest Commission'
  END AS sale_tier
FROM atelier_sales;


-- -----------------------------------------------------------------------------
-- CONCEPT 11 · NULL HANDLING
-- NULL means the absence of a value — not zero, not an empty string.
-- LAG() returns NULL on the first row because no prior row exists.
-- Left unhandled, NULL silently breaks downstream calculations.
-- CASE WHEN ... IS NULL intercepts the NULL and returns a defined value.
-- In luxury retail: year-over-year growth calculations, period comparisons.
-- -----------------------------------------------------------------------------

SELECT
  sale_date,
  sale_amount,
  LAG(sale_amount) OVER (ORDER BY sale_date)           AS prior_sale_amount,
  CASE
    WHEN LAG(sale_amount) OVER (ORDER BY sale_date) IS NULL
    THEN 0
    ELSE sale_amount - LAG(sale_amount) OVER (ORDER BY sale_date)
  END AS period_change
FROM atelier_sales
ORDER BY sale_date;


-- -----------------------------------------------------------------------------
-- CONCEPT 12 · ORDER BY INSIDE AND OUTSIDE CTEs
-- Three distinct contexts — each serves a different purpose:
--
--   1. ORDER BY inside OVER() — controls window function logic only.
--      Has no effect on how the final result is displayed.
--
--   2. ORDER BY at the end of the main query — controls display order.
--      This is the only ORDER BY that reliably determines what the reader sees.
--
--   3. ORDER BY inside a CTE — unreliable and should be avoided.
--      PostgreSQL may or may not respect it depending on query optimization.
--
-- Rule: order your window functions inside OVER().
--       Order your final output at the end of the main query.
--       Never depend on ordering inside a CTE.
-- -----------------------------------------------------------------------------

WITH running_sale_revenue AS (
  SELECT
    sale_date,
    sale_amount,
    SUM(sale_amount) OVER (ORDER BY sale_date) AS running_total_revenue
  FROM atelier_sales
  -- No ORDER BY inside the CTE — ordering belongs in the main query
)
SELECT *
FROM running_sale_revenue
ORDER BY sale_date;  -- Final display order controlled here


-- =============================================================================
-- SECTION II · SQL METRICS
-- Core luxury retail KPIs written and verified against the Maison Verre schema
-- =============================================================================


-- -----------------------------------------------------------------------------
-- SHARED SCHEMA · METRICS 1–3
-- Clients and purchases — used for spend, AOV, and revenue concentration
-- -----------------------------------------------------------------------------

CREATE TABLE metric_clients (
  client_id   INT,
  client_name VARCHAR(50),
  city        VARCHAR(50)
);

CREATE TABLE metric_purchases (
  purchase_id     INT,
  client_id       INT,
  purchase_amount NUMERIC,
  purchase_date   DATE
);

INSERT INTO metric_clients VALUES
  (1, 'Isabelle Fontaine', 'Paris'),
  (2, 'Nikolai Voss',      'Vienna'),
  (3, 'Amara Osei',        'London'),
  (4, 'Céleste Moreau',    'Paris');

INSERT INTO metric_purchases VALUES
  (101, 1, 4200, '1838-03-10'),
  (102, 1, 1800, '1838-07-22'),
  (103, 2, 6500, '1838-04-15'),
  (104, 2, 3200, '1839-01-08'),
  (105, 3, 2900, '1839-05-30'),
  (106, 3, 4100, '1839-09-14'),
  (107, 4, 780,  '1838-11-02'),
  (108, 4, 1200, '1839-03-17');


-- -----------------------------------------------------------------------------
-- METRIC 1 · TOTAL SPEND PER CLIENT
-- The sum of all purchase amounts attributed to a single client.
-- Foundation of client intelligence — informs tier assignment, VIP
-- identification, clienteling prioritization, and retention strategy.
-- The aggregation happens in the CTE. The name joins in the main query.
-- -----------------------------------------------------------------------------

WITH total_spend_summary AS (
  SELECT
    client_id,
    SUM(purchase_amount) AS total_spend
  FROM metric_purchases
  GROUP BY client_id
)
SELECT
  c.client_name,
  c.city,
  tss.total_spend
FROM total_spend_summary AS tss
INNER JOIN metric_clients AS c
  ON c.client_id = tss.client_id
ORDER BY tss.total_spend DESC;


-- -----------------------------------------------------------------------------
-- METRIC 2 · AVERAGE ORDER VALUE (AOV)
-- Mean transaction amount per client. Total spend divided by order count.
-- Distinguishes high-frequency low-value clients from low-frequency
-- high-value clients — a critical distinction in luxury retail where
-- a single transaction can represent months of relationship value.
-- Declining AOV is an early warning signal of trading down or discounting.
-- -----------------------------------------------------------------------------

WITH avg_order_summary AS (
  SELECT
    client_id,
    ROUND(AVG(purchase_amount), 2) AS avg_order_value
  FROM metric_purchases
  GROUP BY client_id
)
SELECT
  c.client_name,
  c.city,
  aos.avg_order_value
FROM avg_order_summary AS aos
INNER JOIN metric_clients AS c
  ON c.client_id = aos.client_id
ORDER BY aos.avg_order_value DESC;


-- -----------------------------------------------------------------------------
-- METRIC 3 · PERCENTAGE OF TOTAL REVENUE PER CLIENT
-- Each client's total spend as a share of overall atelier revenue.
-- Reveals concentration risk — in luxury, the top 10% of clients
-- often represent 50%+ of revenue. Drives retention investment decisions
-- and identifies clients the business cannot afford to lose.
-- Requires chained CTEs: totals first, grand total second, percentage in main.
-- -----------------------------------------------------------------------------

WITH client_totals AS (
  SELECT
    client_id,
    SUM(purchase_amount) AS total_spend
  FROM metric_purchases
  GROUP BY client_id
),
grand_total AS (
  SELECT SUM(total_spend) AS overall_spend
  FROM client_totals
)
SELECT
  c.client_name,
  ct.total_spend,
  ROUND(ct.total_spend / gt.overall_spend * 100, 2) AS pct_of_revenue
FROM client_totals AS ct
INNER JOIN metric_clients AS c
  ON c.client_id = ct.client_id
CROSS JOIN grand_total AS gt
ORDER BY pct_of_revenue DESC;


-- -----------------------------------------------------------------------------
-- SHARED SCHEMA · METRICS 4–5
-- Craftsmen and commissions — used for labour output and efficiency metrics
-- -----------------------------------------------------------------------------

CREATE TABLE metric_craftsmen (
  craftsman_id   INT,
  craftsman_name VARCHAR(50),
  specialty      VARCHAR(50)
);

CREATE TABLE metric_commissions (
  commission_id    INT,
  craftsman_id     INT,
  commission_value NUMERIC,
  labour_days      INT
);

INSERT INTO metric_craftsmen VALUES
  (1, 'Henri Rousseau', 'Leather'),
  (2, 'Émile Fontaine', 'Silk'),
  (3, 'Jacques Moreau', 'Metalwork');

INSERT INTO metric_commissions VALUES
  (101, 1, 4200, 12),
  (102, 1, 3800, 9),
  (103, 2, 6100, 18),
  (104, 2, 2900, 11),
  (105, 3, 5500, 15),
  (106, 3, 4800, 14),
  (107, 3, 3200, 8);


-- -----------------------------------------------------------------------------
-- METRIC 4 · TOTAL LABOUR DAYS PER CRAFTSMAN
-- Sum of all labour days logged across every commission per craftsman.
-- In a made-to-order atelier, labour is the primary cost driver.
-- Informs capacity planning and is the denominator for revenue per labour day.
-- Without this number, commission pricing cannot be evaluated accurately.
-- -----------------------------------------------------------------------------

WITH craft_day_summary AS (
  SELECT
    craftsman_id,
    SUM(labour_days) AS total_labour_days
  FROM metric_commissions
  GROUP BY craftsman_id
)
SELECT
  cr.craftsman_name,
  cr.specialty,
  cds.total_labour_days
FROM craft_day_summary AS cds
INNER JOIN metric_craftsmen AS cr
  ON cr.craftsman_id = cds.craftsman_id
ORDER BY cds.total_labour_days DESC;


-- -----------------------------------------------------------------------------
-- METRIC 5 · REVENUE PER LABOUR DAY
-- Total commission value divided by total labour days per craftsman.
-- Measures output efficiency — how much revenue each craftsman generates
-- per day of work invested. Two craftsmen with identical total revenue
-- but different labour inputs have very different efficiency profiles.
-- Informs pricing: a craftsman's daily rate should reflect this metric.
-- Key insight: the highest-output craftsman is not always the most efficient.
-- -----------------------------------------------------------------------------

WITH commission_summary AS (
  SELECT
    craftsman_id,
    SUM(commission_value)                              AS total_revenue,
    SUM(labour_days)                                   AS total_labour_days,
    ROUND(SUM(commission_value) / SUM(labour_days), 2) AS revenue_per_day
  FROM metric_commissions
  GROUP BY craftsman_id
)
SELECT
  cr.craftsman_name,
  cr.specialty,
  cs.total_revenue,
  cs.total_labour_days,
  cs.revenue_per_day
FROM commission_summary AS cs
INNER JOIN metric_craftsmen AS cr
  ON cr.craftsman_id = cs.craftsman_id
ORDER BY cs.revenue_per_day DESC;


-- -----------------------------------------------------------------------------
-- SHARED SCHEMA · METRICS 6–8
-- Commissions and materials — used for cost, margin, and margin percentage
-- -----------------------------------------------------------------------------

CREATE TABLE cost_commissions (
  commission_id  INT,
  client_name    VARCHAR(50),
  piece_name     VARCHAR(50),
  product_type   VARCHAR(50),
  sale_price     NUMERIC,
  material_cost  NUMERIC
);

CREATE TABLE commission_materials (
  material_id   INT,
  commission_id INT,
  material_name VARCHAR(50),
  material_cost NUMERIC
);

INSERT INTO cost_commissions VALUES
  (1, 'Isabelle Fontaine', 'Silk Evening Gown',    'Silk',      8500, 1830),
  (2, 'Nikolai Voss',      'Leather Travel Case',  'Leather',   6200, 2420),
  (3, 'Amara Osei',        'Gold Cuff Bracelet',   'Metalwork', 12000, 6000),
  (4, 'Isabelle Fontaine', 'Silk Day Dress',        'Silk',      7200, 1650),
  (5, 'Nikolai Voss',      'Calfskin Satchel',     'Leather',   5800, 2100),
  (6, 'Amara Osei',        'Silver Brooch',        'Metalwork', 9500, 4800),
  (7, 'Céleste Moreau',    'Silk Evening Cape',    'Silk',      6900, 1480),
  (8, 'Nikolai Voss',      'Leather Portmanteau',  'Leather',   7100, 2350),
  (9, 'Amara Osei',        'Gold Pendant',         'Metalwork', 11000, 5500),
  (10,'Céleste Moreau',    'Embroidered Silk Wrap','Silk',      9200, 1920);

INSERT INTO commission_materials VALUES
  (101, 1, 'Lyon Silk',        1200),
  (102, 1, 'Gold Thread',       450),
  (103, 1, 'Pearl Buttons',     180),
  (104, 2, 'Calfskin Leather', 2100),
  (105, 2, 'Brass Hardware',    320),
  (106, 3, '18k Gold',         3800),
  (107, 3, 'Diamond Inlay',    2200);


-- -----------------------------------------------------------------------------
-- METRIC 6 · TOTAL MATERIAL COST PER ORDER
-- Sum of all material costs associated with a single commission.
-- The foundation of profitability analysis — you cannot calculate margin
-- without knowing input cost. In luxury goods, materials are often the
-- largest single cost component. Tracks which commissions are cost-intensive
-- and whether pricing is keeping pace with material costs.
-- -----------------------------------------------------------------------------

WITH material_summary AS (
  SELECT
    commission_id,
    SUM(material_cost) AS total_material_cost
  FROM commission_materials
  GROUP BY commission_id
)
SELECT
  c.piece_name,
  c.client_name,
  ms.total_material_cost
FROM material_summary AS ms
INNER JOIN cost_commissions AS c
  ON c.commission_id = ms.commission_id
ORDER BY ms.total_material_cost DESC;


-- -----------------------------------------------------------------------------
-- METRIC 7 · GROSS MARGIN PER PRODUCT TYPE
-- Revenue minus material cost, grouped by product category.
-- Not all product lines carry the same margin. Executives use this metric
-- to make assortment decisions — which categories to expand, which to reduce,
-- and where pricing needs to be reconsidered.
-- A product type with high revenue but low margin is a warning sign.
-- -----------------------------------------------------------------------------

WITH product_margin_summary AS (
  SELECT
    product_type,
    SUM(sale_price)                          AS total_revenue,
    SUM(material_cost)                       AS total_cost,
    SUM(sale_price) - SUM(material_cost)     AS gross_margin
  FROM cost_commissions
  GROUP BY product_type
)
SELECT
  product_type,
  total_revenue,
  total_cost,
  gross_margin
FROM product_margin_summary
ORDER BY gross_margin DESC;


-- -----------------------------------------------------------------------------
-- METRIC 8 · GROSS MARGIN PERCENTAGE
-- Gross margin expressed as a percentage of revenue.
-- Formula: (revenue - cost) / revenue * 100
-- Normalizes margin for comparison across categories regardless of volume.
-- A category with high absolute margin may still be underperforming in rate.
-- Luxury houses target high gross margin percentages because brand equity,
-- not volume, is the value driver.
-- Key insight: the highest-revenue product type is not always
-- the highest-margin product type.
-- -----------------------------------------------------------------------------

WITH product_margin_summary AS (
  SELECT
    product_type,
    SUM(sale_price)                                              AS total_revenue,
    SUM(material_cost)                                           AS total_cost,
    SUM(sale_price) - SUM(material_cost)                         AS gross_margin,
    ROUND(
      (SUM(sale_price) - SUM(material_cost)) / SUM(sale_price) * 100
    , 2)                                                         AS gross_margin_pct
  FROM cost_commissions
  GROUP BY product_type
)
SELECT
  product_type,
  total_revenue,
  total_cost,
  gross_margin,
  gross_margin_pct
FROM product_margin_summary
ORDER BY gross_margin_pct DESC;


-- -----------------------------------------------------------------------------
-- SHARED SCHEMA · METRICS 9–10
-- Annual sales — used for year-over-year growth and cumulative revenue
-- -----------------------------------------------------------------------------

CREATE TABLE annual_atelier_sales (
  sale_id     INT,
  sale_date   DATE,
  sale_amount NUMERIC
);

INSERT INTO annual_atelier_sales VALUES
  (1,  '1837-03-15', 1200),
  (2,  '1837-06-22', 850),
  (3,  '1837-09-10', 2100),
  (4,  '1838-02-04', 1750),
  (5,  '1838-07-18', 3200),
  (6,  '1838-11-30', 2800),
  (7,  '1839-01-30', 980),
  (8,  '1839-08-14', 2750),
  (9,  '1839-12-01', 3100),
  (10, '1840-04-22', 4200),
  (11, '1840-09-17', 3800);


-- -----------------------------------------------------------------------------
-- METRIC 9 · YEAR OVER YEAR GROWTH PERCENTAGE
-- Percentage change in revenue from one year to the next.
-- Formula: (current year - prior year) / prior year * 100
-- Total revenue tells you where you are. YoY growth tells you whether
-- you are accelerating, decelerating, or declining.
-- LAG() retrieves the prior year value. CASE WHEN handles the first-year NULL.
-- In luxury retail: one of the first metrics reviewed by investors and boards.
-- -----------------------------------------------------------------------------

WITH annual_revenue AS (
  SELECT
    EXTRACT(YEAR FROM sale_date) AS sale_year,
    SUM(sale_amount)             AS total_revenue
  FROM annual_atelier_sales
  GROUP BY sale_year
),
yoy AS (
  SELECT
    sale_year,
    total_revenue,
    LAG(total_revenue) OVER (ORDER BY sale_year) AS prior_year_revenue
  FROM annual_revenue
)
SELECT
  sale_year,
  total_revenue,
  prior_year_revenue,
  CASE
    WHEN prior_year_revenue IS NULL THEN NULL
    ELSE ROUND(
      (total_revenue - prior_year_revenue) / prior_year_revenue * 100
    , 2)
  END AS yoy_growth_pct
FROM yoy
ORDER BY sale_year;


-- -----------------------------------------------------------------------------
-- METRIC 10 · CUMULATIVE REVENUE OVER TIME
-- Running total of revenue accumulated from the first period forward.
-- Answers: how long to reach a revenue milestone? Which year was the inflection?
-- Foundation for forecasting — linear cumulative growth projects differently
-- than accelerating growth.
-- Combines annual aggregation with SUM() OVER() and explicit frame clause
-- for maximum precision and portability across SQL environments.
-- -----------------------------------------------------------------------------

WITH annual_revenue AS (
  SELECT
    EXTRACT(YEAR FROM sale_date) AS sale_year,
    SUM(sale_amount)             AS total_revenue
  FROM annual_atelier_sales
  GROUP BY sale_year
)
SELECT
  sale_year,
  total_revenue,
  SUM(total_revenue) OVER (
    ORDER BY sale_year
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
  ) AS cumulative_revenue
FROM annual_revenue
ORDER BY sale_year;


-- =============================================================================
-- END OF FILE
-- luxury-retail-study · atelier-ledger-study.sql
-- Analyst: Mikal Brisbon
-- =============================================================================
