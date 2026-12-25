
-- ============================================================
-- OLIST DATA WAREHOUSE
-- GOLD LAYER - ALL STANDARD VIEWS
-- No calendar / date dimension
-- ============================================================

CREATE SCHEMA IF NOT EXISTS gold;


-- ============================================================
-- 1. DIM_CUSTOMER
-- Grain: one row per customer_id
-- ============================================================

CREATE OR REPLACE VIEW gold.dim_customer AS

SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
FROM silver.olist_customers;


-- ============================================================
-- 2. DIM_PRODUCT
-- Grain: one row per product_id
-- ============================================================

CREATE OR REPLACE VIEW gold.dim_product AS

SELECT
    p.product_id,
    p.product_category_name,

    p.product_name_lenght AS product_name_length,
    p.product_description_lenght AS product_description_length,

    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm,

    t.product_category_name_english

FROM silver.olist_products p

LEFT JOIN silver.olist_product_category_translation t
    ON p.product_category_name = t.product_category_name;


-- ============================================================
-- 3. DIM_SELLER
-- Grain: one row per seller_id
-- ============================================================

CREATE OR REPLACE VIEW gold.dim_seller AS

SELECT
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
FROM silver.olist_sellers;


-- ============================================================
-- 4. FACT_SALES
-- Grain: one row per order item
-- ============================================================

CREATE OR REPLACE VIEW gold.fact_sales AS

SELECT
    oi.order_id,
    oi.order_item_id,

    dc.customer_id,
    dc.customer_unique_id,

    dp.product_id,
    ds.seller_id,

    o.order_purchase_timestamp,
    o.order_status,

    oi.price,
    oi.freight_value

FROM silver.olist_order_items oi

INNER JOIN silver.olist_orders o
    ON oi.order_id = o.order_id

LEFT JOIN gold.dim_customer dc
    ON o.customer_id = dc.customer_id

LEFT JOIN gold.dim_product dp
    ON oi.product_id = dp.product_id

LEFT JOIN gold.dim_seller ds
    ON oi.seller_id = ds.seller_id;


-- ============================================================
-- 5. FACT_ORDERS
-- Grain: one row per order
-- ============================================================

CREATE OR REPLACE VIEW gold.fact_orders AS

SELECT
    o.order_id,

    dc.customer_id,
    dc.customer_unique_id,

    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,

    o.order_status,

    -- Actual delivery duration in days
    CASE
        WHEN o.order_purchase_timestamp IS NOT NULL
         AND o.order_delivered_customer_date IS NOT NULL

        THEN
            EXTRACT(
                EPOCH FROM (
                    o.order_delivered_customer_date
                    - o.order_purchase_timestamp
                )
            ) / 86400.0

        ELSE NULL
    END AS delivery_duration_days,

    -- Positive = late
    -- Negative = early
    -- Zero = on time
    CASE
        WHEN o.order_delivered_customer_date IS NOT NULL
         AND o.order_estimated_delivery_date IS NOT NULL

        THEN
            EXTRACT(
                EPOCH FROM (
                    o.order_delivered_customer_date
                    - o.order_estimated_delivery_date
                )
            ) / 86400.0

        ELSE NULL
    END AS delivery_delay_days

FROM silver.olist_orders o

LEFT JOIN gold.dim_customer dc
    ON o.customer_id = dc.customer_id;


-- ============================================================
-- 6. FACT_PAYMENTS
-- Grain: one row per payment record
-- ============================================================

CREATE OR REPLACE VIEW gold.fact_payments AS

SELECT
    p.order_id,
    p.payment_sequential,

    dc.customer_id,
    dc.customer_unique_id,

    o.order_purchase_timestamp,

    p.payment_type,
    p.payment_installments,
    p.payment_value

FROM silver.olist_order_payments p

INNER JOIN silver.olist_orders o
    ON p.order_id = o.order_id

LEFT JOIN gold.dim_customer dc
    ON o.customer_id = dc.customer_id;


-- ============================================================
-- 7. VALIDATION
-- ============================================================

-- List all Gold views

SELECT
    table_name,
    table_type
FROM information_schema.tables
WHERE table_schema = 'gold'
ORDER BY table_name;


-- Compare Silver and Gold row counts

SELECT
    'sales' AS process,
    (SELECT COUNT(*) FROM silver.olist_order_items) AS silver_rows,
    (SELECT COUNT(*) FROM gold.fact_sales) AS gold_rows

UNION ALL

SELECT
    'orders',
    (SELECT COUNT(*) FROM silver.olist_orders),
    (SELECT COUNT(*) FROM gold.fact_orders)

UNION ALL

SELECT
    'payments',
    (SELECT COUNT(*) FROM silver.olist_order_payments),
    (SELECT COUNT(*) FROM gold.fact_payments);


-- Check duplicate sales grain

SELECT
    order_id,
    order_item_id,
    COUNT(*) AS occurrences
FROM gold.fact_sales
GROUP BY order_id, order_item_id
HAVING COUNT(*) > 1;


-- Check duplicate order grain

SELECT
    order_id,
    COUNT(*) AS occurrences
FROM gold.fact_orders
GROUP BY order_id
HAVING COUNT(*) > 1;


-- Check duplicate payment grain

SELECT
    order_id,
    payment_sequential,
    COUNT(*) AS occurrences
FROM gold.fact_payments
GROUP BY order_id, payment_sequential
HAVING COUNT(*) > 1;
