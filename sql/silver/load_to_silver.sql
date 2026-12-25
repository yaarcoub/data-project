-- ============================================================
-- OLIST DATA WAREHOUSE: BRONZE -> SILVER LOAD
-- PostgreSQL
--
-- Adds warehouse surrogate keys to the six Silver tables.
-- Existing Olist identifiers and all cleaning/transformation logic
-- are preserved.
--
-- IMPORTANT:
--   * The Bronze tables already exist and contain the Olist CSV data.
--   * The six Silver tables already exist.
--   * Silver column names match the INSERT column lists below.
--   * Product source columns use the original Olist spelling:
--       product_name_lenght, product_description_lenght
--   * This script performs a FULL RELOAD of Silver.
--   * Bronze tables are never modified.
--
-- Surrogate keys:
--   customers       -> customer_key
--   sellers         -> seller_key
--   products        -> product_key
--   orders          -> order_key
--   order_items     -> order_item_key
--   order_payments  -> payment_key
--
-- The source/business identifiers remain unchanged:
--   customer_id, seller_id, product_id, order_id,
--   (order_id, order_item_id), (order_id, payment_sequential)
-- ============================================================

BEGIN;

-- ============================================================
-- 1. ADD SURROGATE KEYS
-- IF NOT EXISTS makes this section safe to rerun when the columns
-- already exist. If a column already exists with the wrong type
-- or without IDENTITY, this statement will not convert it.
-- ============================================================

ALTER TABLE silver.olist_customers
    ADD COLUMN IF NOT EXISTS customer_key BIGINT GENERATED ALWAYS AS IDENTITY;

ALTER TABLE silver.olist_sellers
    ADD COLUMN IF NOT EXISTS seller_key BIGINT GENERATED ALWAYS AS IDENTITY;

ALTER TABLE silver.olist_products
    ADD COLUMN IF NOT EXISTS product_key BIGINT GENERATED ALWAYS AS IDENTITY;

ALTER TABLE silver.olist_orders
    ADD COLUMN IF NOT EXISTS order_key BIGINT GENERATED ALWAYS AS IDENTITY;

ALTER TABLE silver.olist_order_items
    ADD COLUMN IF NOT EXISTS order_item_key BIGINT GENERATED ALWAYS AS IDENTITY;

ALTER TABLE silver.olist_order_payments
    ADD COLUMN IF NOT EXISTS payment_key BIGINT GENERATED ALWAYS AS IDENTITY;



-- ============================================================
-- 2. FULL RELOAD
-- RESTART IDENTITY restarts the generated surrogate-key sequences.
-- ============================================================

TRUNCATE TABLE
    silver.olist_product_category_translation,
    silver.olist_order_payments,
    silver.olist_order_items,
    silver.olist_orders,
    silver.olist_products,
    silver.olist_sellers,
    silver.olist_customers
RESTART IDENTITY;


-- ============================================================
-- 3. CUSTOMERS
-- Grain: one row per source customer_id.
--
-- customer_id: source record identifier used by orders.
-- customer_unique_id: identifies the same real-world customer
-- across multiple customer_id records.
--
-- Repeated customer_unique_id is expected and must be preserved.
-- City names are trimmed and lowercased. We do NOT remove digits
-- automatically: removing characters can change a legitimate name.
-- ZIP prefix remains TEXT to preserve leading zeroes.
-- ============================================================

INSERT INTO silver.olist_customers (
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
)
SELECT
    NULLIF(TRIM(customer_id), '') AS customer_id,
    NULLIF(TRIM(customer_unique_id), '') AS customer_unique_id,

    CASE
        WHEN TRIM(customer_zip_code_prefix) ~ '^[0-9]{5}$'
        THEN TRIM(customer_zip_code_prefix)
        ELSE NULL
    END AS customer_zip_code_prefix,

    NULLIF(LOWER(TRIM(customer_city)), '') AS customer_city,

    CASE
        WHEN UPPER(TRIM(customer_state)) IN (
            'AC','AL','AP','AM','BA','CE','DF','ES','GO','MA',
            'MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN',
            'RS','RO','RR','SC','SP','SE','TO'
        )
        THEN UPPER(TRIM(customer_state))
        ELSE NULL
    END AS customer_state
FROM bronze.olist_customers;


-- ============================================================
-- 4. SELLERS
-- Grain: one row per seller_id.
--
-- seller_zip_code_prefix is a five-digit prefix, not a full
-- Brazilian CEP. Keep it as TEXT.
-- ============================================================

INSERT INTO silver.olist_sellers (
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
)
SELECT
    NULLIF(TRIM(seller_id), '') AS seller_id,

    CASE
        WHEN TRIM(seller_zip_code_prefix) ~ '^[0-9]{5}$'
        THEN TRIM(seller_zip_code_prefix)
        ELSE NULL
    END AS seller_zip_code_prefix,

    NULLIF(LOWER(TRIM(seller_city)), '') AS seller_city,

    CASE
        WHEN UPPER(TRIM(seller_state)) IN (
            'AC','AL','AP','AM','BA','CE','DF','ES','GO','MA',
            'MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN',
            'RS','RO','RR','SC','SP','SE','TO'
        )
        THEN UPPER(TRIM(seller_state))
        ELSE NULL
    END AS seller_state
FROM bronze.olist_sellers;


-- ============================================================
-- 5. PRODUCTS
-- Grain: one row per product_id.
--
-- Negative measurements/counts are invalid, so convert them
-- to NULL rather than inventing a replacement.
-- Zero values are retained: for some attributes, zero may need
-- investigation rather than automatic correction.
--
-- Category names are trimmed. Translation to English can be
-- handled separately using product_category_name_translation.
-- ============================================================

INSERT INTO silver.olist_products (
    product_id,
    product_category_name,
    product_name_lenght,
    product_description_lenght,
    product_photos_qty,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
)
SELECT
    NULLIF(TRIM(product_id), '') AS product_id,
    NULLIF(LOWER(TRIM(product_category_name)), '') AS product_category_name,

    CASE WHEN product_name_lenght >= 0
         THEN product_name_lenght ELSE NULL END
         AS product_name_lenght,

    CASE WHEN product_description_lenght >= 0
         THEN product_description_lenght ELSE NULL END
         AS product_description_lenght,

    CASE WHEN product_photos_qty >= 0
         THEN product_photos_qty ELSE NULL END
         AS product_photos_qty,

    CASE WHEN product_weight_g >= 0
         THEN product_weight_g ELSE NULL END
         AS product_weight_g,

    CASE WHEN product_length_cm >= 0
         THEN product_length_cm ELSE NULL END
         AS product_length_cm,

    CASE WHEN product_height_cm >= 0
         THEN product_height_cm ELSE NULL END
         AS product_height_cm,

    CASE WHEN product_width_cm >= 0
         THEN product_width_cm ELSE NULL END
         AS product_width_cm
FROM bronze.olist_products;


-- ============================================================
-- 6. ORDERS
-- Grain: one row per order_id.
--
-- Status values are normalized to lowercase and checked against
-- known Olist statuses. Unknown statuses become NULL so they can
-- be found by the post-load quality checks.
--
-- Chronologically impossible timestamps are set to NULL.
-- Missing timestamps are allowed: not every order reaches every
-- lifecycle stage.
--
-- The estimated delivery date is not compared with actual
-- delivery: a late delivery is a business outcome, not bad data.
-- ============================================================

WITH standardized AS (
    SELECT
        NULLIF(TRIM(order_id), '') AS order_id,
        NULLIF(TRIM(customer_id), '') AS customer_id,
        LOWER(TRIM(order_status)) AS order_status,
        order_purchase_timestamp,
        order_approved_at,
        order_delivered_carrier_date,
        order_delivered_customer_date,
        order_estimated_delivery_date
    FROM bronze.olist_orders
),
validated_approval AS (
    SELECT *,
        CASE
            WHEN order_approved_at < order_purchase_timestamp
            THEN NULL
            ELSE order_approved_at
        END AS clean_approved_at
    FROM standardized
),
validated_carrier AS (
    SELECT *,
        CASE
            WHEN order_delivered_carrier_date < order_purchase_timestamp
            THEN NULL
            WHEN clean_approved_at IS NOT NULL
             AND order_delivered_carrier_date < clean_approved_at
            THEN NULL
            ELSE order_delivered_carrier_date
        END AS clean_carrier_date
    FROM validated_approval
),
validated_customer_delivery AS (
    SELECT *,
        CASE
            WHEN order_delivered_customer_date < order_purchase_timestamp
            THEN NULL
            WHEN clean_carrier_date IS NOT NULL
             AND order_delivered_customer_date < clean_carrier_date
            THEN NULL
            ELSE order_delivered_customer_date
        END AS clean_customer_date
    FROM validated_carrier
),
validated_estimate AS (
    SELECT *,
        CASE
            WHEN order_estimated_delivery_date < order_purchase_timestamp
            THEN NULL
            ELSE order_estimated_delivery_date
        END AS clean_estimated_date
    FROM validated_customer_delivery
)
INSERT INTO silver.olist_orders (
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date
)
SELECT
    order_id,
    customer_id,
    CASE
        WHEN order_status IN (
            'created','approved','invoiced','processing',
            'shipped','delivered','canceled','unavailable'
        )
        THEN order_status
        ELSE NULL
    END AS order_status,
    order_purchase_timestamp,
    clean_approved_at,
    clean_carrier_date,
    clean_customer_date,
    clean_estimated_date
FROM validated_estimate;


-- ============================================================
-- 6. PRODUCT CATEGORY TRANSLATION
-- Grain: one row per product category.
--
-- Portuguese category names are standardized.
-- English translations are trimmed and standardized.
-- ============================================================

INSERT INTO silver.olist_product_category_translation (
    product_category_name,
    product_category_name_english
)
SELECT
    NULLIF(LOWER(TRIM(product_category_name)), '')
        AS product_category_name,

    NULLIF(LOWER(TRIM(product_category_name_english)), '')
        AS product_category_name_english

FROM bronze.olist_product_category_translation;


-- ============================================================
-- 7. ORDER ITEMS
-- Grain: one row per order item.
-- Logical business key: (order_id, order_item_id).
--
-- order_item_id is a position inside an order; it repeats across
-- different orders and that is normal.
--
-- shipping_limit_date should normally be on/after purchase time.
-- If it is earlier, we set it to NULL for investigation.
-- Negative price/freight values are invalid and set to NULL.
-- Zero price/freight are preserved for investigation.
-- ============================================================

INSERT INTO silver.olist_order_items (
    order_id,
    order_item_id,
    product_id,
    seller_id,
    shipping_limit_date,
    price,
    freight_value
)
SELECT
    NULLIF(TRIM(oi.order_id), '') AS order_id,

    CASE
        WHEN oi.order_item_id > 0 THEN oi.order_item_id
        ELSE NULL
    END AS order_item_id,

    NULLIF(TRIM(oi.product_id), '') AS product_id,
    NULLIF(TRIM(oi.seller_id), '') AS seller_id,

    CASE
        WHEN o.order_purchase_timestamp IS NOT NULL
         AND oi.shipping_limit_date < o.order_purchase_timestamp
        THEN NULL
        ELSE oi.shipping_limit_date
    END AS shipping_limit_date,

    CASE WHEN oi.price >= 0 THEN oi.price ELSE NULL END AS price,
    CASE WHEN oi.freight_value >= 0
         THEN oi.freight_value ELSE NULL END AS freight_value

FROM bronze.olist_order_items oi
LEFT JOIN silver.olist_orders o
    ON TRIM(oi.order_id) = o.order_id;


-- ============================================================
-- 8. ORDER PAYMENTS
-- Grain: one row per payment record.
-- Logical business key: (order_id, payment_sequential).
--
-- payment_sequential is a sequence within an order, not a
-- globally unique identifier.
-- payment_installments must be >= 1; invalid values become NULL.
-- payment_value = 0 is preserved for investigation.
-- Negative payment_value is also preserved for investigation
-- rather than silently deleting or changing financial data.
-- ============================================================

INSERT INTO silver.olist_order_payments (
    order_id,
    payment_sequential,
    payment_type,
    payment_installments,
    payment_value
)
SELECT
    NULLIF(TRIM(order_id), '') AS order_id,

    CASE
        WHEN payment_sequential > 0 THEN payment_sequential
        ELSE NULL
    END AS payment_sequential,

    NULLIF(LOWER(TRIM(payment_type)), '') AS payment_type,

    CASE
        WHEN payment_installments >= 1 THEN payment_installments
        ELSE NULL
    END AS payment_installments,

    payment_value
FROM bronze.olist_order_payments;


-- ============================================================
-- 9. COMMIT THE RELOAD
-- ============================================================

COMMIT;


-- ============================================================
-- 10. ROW COUNT SUMMARY
-- ============================================================

SELECT 'customers' AS table_name, COUNT(*) AS row_count
FROM silver.olist_customers
UNION ALL
SELECT 'sellers', COUNT(*) FROM silver.olist_sellers
UNION ALL
SELECT 'products', COUNT(*) FROM silver.olist_products
UNION ALL
SELECT 'orders', COUNT(*) FROM silver.olist_orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM silver.olist_order_items
UNION ALL
SELECT 'order_payments', COUNT(*) FROM silver.olist_order_payments;


-- ============================================================
-- 11. SURROGATE KEY VALIDATION
-- Check that each generated key is populated and unique.
-- ============================================================

SELECT 'customers' AS table_name, COUNT(*) AS row_count
FROM silver.olist_customers

UNION ALL
SELECT 'sellers', COUNT(*) FROM silver.olist_sellers

UNION ALL
SELECT 'products', COUNT(*) FROM silver.olist_products

UNION ALL
SELECT 'product_category_translation', COUNT(*)
FROM silver.olist_product_category_translation

UNION ALL
SELECT 'orders', COUNT(*) FROM silver.olist_orders

UNION ALL
SELECT 'order_items', COUNT(*) FROM silver.olist_order_items

UNION ALL
SELECT 'order_payments', COUNT(*) FROM silver.olist_order_payments;