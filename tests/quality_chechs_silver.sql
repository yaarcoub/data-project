-- ============================================================
-- OLIST DATA WAREHOUSE: SILVER DATA QUALITY CHECKS
-- PostgreSQL
--
-- Run this AFTER the Bronze -> Silver load script.
-- These queries only READ data. They do not modify any table.
--
-- A query returning zero rows is usually a good sign for
-- exception checks. Some checks are informational and may
-- legitimately return rows.
-- ============================================================


-- ============================================================
-- 1. ROW COUNTS: BRONZE VS SILVER
-- Different counts should be investigated. Transformations
-- should generally preserve row counts unless an explicit
-- filtering/deduplication policy has been approved.
-- ============================================================

SELECT 'customers' AS table_name,
       (SELECT COUNT(*) FROM bronze.olist_customers) AS bronze_rows,
       (SELECT COUNT(*) FROM silver.olist_customers) AS silver_rows
UNION ALL
SELECT 'sellers',
       (SELECT COUNT(*) FROM bronze.olist_sellers),
       (SELECT COUNT(*) FROM silver.olist_sellers)
UNION ALL
SELECT 'products',
       (SELECT COUNT(*) FROM bronze.olist_products),
       (SELECT COUNT(*) FROM silver.olist_products)
UNION ALL
SELECT 'orders',
       (SELECT COUNT(*) FROM bronze.olist_orders),
       (SELECT COUNT(*) FROM silver.olist_orders)
UNION ALL
SELECT 'order_items',
       (SELECT COUNT(*) FROM bronze.olist_order_items),
       (SELECT COUNT(*) FROM silver.olist_order_items)
UNION ALL
SELECT 'order_payments',
       (SELECT COUNT(*) FROM bronze.olist_order_payments),
       (SELECT COUNT(*) FROM silver.olist_order_payments);


-- ============================================================
-- 2. CUSTOMERS
-- ============================================================

-- 2.1 Missing or empty customer identifiers
SELECT *
FROM silver.olist_customers
WHERE customer_id IS NULL
   OR customer_unique_id IS NULL;

-- 2.2 Duplicate customer_id: expected to return no rows
SELECT customer_id, COUNT(*) AS occurrences
FROM silver.olist_customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- 2.3 Repeated customer_unique_id.
-- Informational: this is expected because one real customer
-- may have multiple customer_id records.
SELECT customer_unique_id,
       COUNT(DISTINCT customer_id) AS customer_records
FROM silver.olist_customers
GROUP BY customer_unique_id
HAVING COUNT(DISTINCT customer_id) > 1
ORDER BY customer_records DESC;

-- 2.4 Invalid ZIP prefixes
SELECT *
FROM silver.olist_customers
WHERE customer_zip_code_prefix IS NOT NULL
  AND customer_zip_code_prefix !~ '^[0-9]{5}$';

-- 2.5 Invalid Brazilian state abbreviations
SELECT *
FROM silver.olist_customers
WHERE customer_state IS NOT NULL
  AND customer_state NOT IN (
      'AC','AL','AP','AM','BA','CE','DF','ES','GO','MA',
      'MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN',
      'RS','RO','RR','SC','SP','SE','TO'
  );

-- 2.6 Customer ZIP prefix associated with multiple cities.
-- Informational: a five-digit prefix is not a unique city key.
SELECT customer_zip_code_prefix,
       COUNT(DISTINCT customer_city) AS city_count
FROM silver.olist_customers
WHERE customer_zip_code_prefix IS NOT NULL
GROUP BY customer_zip_code_prefix
HAVING COUNT(DISTINCT customer_city) > 1;


-- ============================================================
-- 3. SELLERS
-- ============================================================

-- 3.1 Missing seller IDs
SELECT *
FROM silver.olist_sellers
WHERE seller_id IS NULL;

-- 3.2 Duplicate seller IDs: expected to return no rows
SELECT seller_id, COUNT(*) AS occurrences
FROM silver.olist_sellers
GROUP BY seller_id
HAVING COUNT(*) > 1;

-- 3.3 Invalid ZIP prefixes
SELECT *
FROM silver.olist_sellers
WHERE seller_zip_code_prefix IS NOT NULL
  AND seller_zip_code_prefix !~ '^[0-9]{5}$';

-- 3.4 Missing seller location attributes
SELECT *
FROM silver.olist_sellers
WHERE seller_city IS NULL
   OR seller_state IS NULL
   OR seller_zip_code_prefix IS NULL;

-- 3.5 Invalid state abbreviations
SELECT *
FROM silver.olist_sellers
WHERE seller_state IS NOT NULL
  AND seller_state NOT IN (
      'AC','AL','AP','AM','BA','CE','DF','ES','GO','MA',
      'MT','MS','MG','PA','PB','PR','PE','PI','RJ','RN',
      'RS','RO','RR','SC','SP','SE','TO'
  );

-- 3.6 ZIP prefix associated with multiple city/state pairs.
-- Investigate; this does not automatically prove an error.
SELECT seller_zip_code_prefix,
       COUNT(DISTINCT seller_city) AS city_count,
       COUNT(DISTINCT seller_state) AS state_count
FROM silver.olist_sellers
WHERE seller_zip_code_prefix IS NOT NULL
GROUP BY seller_zip_code_prefix
HAVING COUNT(DISTINCT seller_city) > 1
    OR COUNT(DISTINCT seller_state) > 1;


-- ============================================================
-- 4. PRODUCTS
-- ============================================================

-- 4.1 Missing product IDs
SELECT *
FROM silver.olist_products
WHERE product_id IS NULL;

-- 4.2 Duplicate product IDs: expected to return no rows
SELECT product_id, COUNT(*) AS occurrences
FROM silver.olist_products
GROUP BY product_id
HAVING COUNT(*) > 1;

-- 4.3 Negative product attributes should have been set to NULL
SELECT *
FROM silver.olist_products
WHERE product_name_lenght < 0
   OR product_description_lenght < 0
   OR product_photos_qty < 0
   OR product_weight_g < 0
   OR product_length_cm < 0
   OR product_height_cm < 0
   OR product_width_cm < 0;

-- 4.4 Missing product attributes (informational)
SELECT *
FROM silver.olist_products
WHERE product_category_name IS NULL
   OR product_name_lenght IS NULL
   OR product_description_lenght IS NULL
   OR product_photos_qty IS NULL
   OR product_weight_g IS NULL
   OR product_length_cm IS NULL
   OR product_height_cm IS NULL
   OR product_width_cm IS NULL;


-- ============================================================
-- 5. ORDERS
-- ============================================================

-- 5.1 Missing order IDs
SELECT *
FROM silver.olist_orders
WHERE order_id IS NULL;

-- 5.2 Duplicate order IDs: expected to return no rows
SELECT order_id, COUNT(*) AS occurrences
FROM silver.olist_orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- 5.3 Missing customer IDs
SELECT *
FROM silver.olist_orders
WHERE customer_id IS NULL;

-- 5.4 Customer IDs referenced by orders but absent from Silver
SELECT DISTINCT o.customer_id
FROM silver.olist_orders o
LEFT JOIN silver.olist_customers c
    ON o.customer_id = c.customer_id
WHERE o.customer_id IS NOT NULL
  AND c.customer_id IS NULL;

-- 5.5 Unknown or missing order statuses
SELECT *
FROM silver.olist_orders
WHERE order_status IS NULL
   OR order_status NOT IN (
       'created','approved','invoiced','processing',
       'shipped','delivered','canceled','unavailable'
   );

-- 5.6 Chronological violations remaining after cleaning
SELECT *
FROM silver.olist_orders
WHERE (order_approved_at IS NOT NULL
       AND order_approved_at < order_purchase_timestamp)
   OR (order_delivered_carrier_date IS NOT NULL
       AND order_delivered_carrier_date < order_purchase_timestamp)
   OR (order_delivered_customer_date IS NOT NULL
       AND order_delivered_customer_date < order_purchase_timestamp)
   OR (order_delivered_carrier_date IS NOT NULL
       AND order_approved_at IS NOT NULL
       AND order_delivered_carrier_date < order_approved_at)
   OR (order_delivered_customer_date IS NOT NULL
       AND order_delivered_carrier_date IS NOT NULL
       AND order_delivered_customer_date < order_delivered_carrier_date)
   OR (order_estimated_delivery_date IS NOT NULL
       AND order_estimated_delivery_date < order_purchase_timestamp);

-- 5.7 Delivered orders without actual customer delivery timestamp.
-- Investigate these records; do not automatically invent a date.
SELECT *
FROM silver.olist_orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NULL;

-- 5.8 Non-delivered orders with a customer delivery timestamp.
-- This is an investigation query, not an automatic failure:
-- source status/timestamp combinations may need context.
SELECT *
FROM silver.olist_orders
WHERE order_status <> 'delivered'
  AND order_delivered_customer_date IS NOT NULL;


-- ============================================================
-- 6. ORDER ITEMS
-- Grain/key: (order_id, order_item_id).
-- order_item_id repeats across different orders by design.
-- ============================================================

-- 6.1 Missing required identifiers
SELECT *
FROM silver.olist_order_items
WHERE order_id IS NULL
   OR order_item_id IS NULL
   OR product_id IS NULL
   OR seller_id IS NULL;

-- 6.2 Duplicate composite key: expected to return no rows
SELECT order_id, order_item_id, COUNT(*) AS occurrences
FROM silver.olist_order_items
GROUP BY order_id, order_item_id
HAVING COUNT(*) > 1;

-- 6.3 Invalid item sequence
SELECT *
FROM silver.olist_order_items
WHERE order_item_id IS NOT NULL
  AND order_item_id <= 0;

-- 6.4 Negative price or freight (should have been set to NULL)
SELECT *
FROM silver.olist_order_items
WHERE price < 0
   OR freight_value < 0;

-- 6.5 Missing/invalid monetary values (investigate)
SELECT *
FROM silver.olist_order_items
WHERE price IS NULL
   OR freight_value IS NULL;

-- 6.6 Items referencing orders that do not exist
SELECT DISTINCT oi.order_id
FROM silver.olist_order_items oi
LEFT JOIN silver.olist_orders o
    ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;

-- 6.7 Items referencing products that do not exist
SELECT DISTINCT oi.product_id
FROM silver.olist_order_items oi
LEFT JOIN silver.olist_products p
    ON oi.product_id = p.product_id
WHERE oi.product_id IS NOT NULL
  AND p.product_id IS NULL;

-- 6.8 Items referencing sellers that do not exist
SELECT DISTINCT oi.seller_id
FROM silver.olist_order_items oi
LEFT JOIN silver.olist_sellers s
    ON oi.seller_id = s.seller_id
WHERE oi.seller_id IS NOT NULL
  AND s.seller_id IS NULL;

-- 6.9 Shipping limit earlier than purchase timestamp
SELECT oi.*
FROM silver.olist_order_items oi
JOIN silver.olist_orders o
    ON oi.order_id = o.order_id
WHERE oi.shipping_limit_date < o.order_purchase_timestamp;


-- ============================================================
-- 7. ORDER PAYMENTS
-- Grain/key: (order_id, payment_sequential).
-- ============================================================

-- 7.1 Missing required identifiers
SELECT *
FROM silver.olist_order_payments
WHERE order_id IS NULL
   OR payment_sequential IS NULL;

-- 7.2 Duplicate composite key: expected to return no rows
SELECT order_id, payment_sequential, COUNT(*) AS occurrences
FROM silver.olist_order_payments
GROUP BY order_id, payment_sequential
HAVING COUNT(*) > 1;

-- 7.3 Invalid payment sequence
SELECT *
FROM silver.olist_order_payments
WHERE payment_sequential IS NOT NULL
  AND payment_sequential <= 0;

-- 7.4 Invalid installments
-- NULL means the source value was invalid or missing.
SELECT *
FROM silver.olist_order_payments
WHERE payment_installments IS NOT NULL
  AND payment_installments < 1;

-- 7.5 Zero payment values: investigate; do not automatically delete
SELECT *
FROM silver.olist_order_payments
WHERE payment_value = 0;

-- 7.6 Negative payment values: investigate
SELECT *
FROM silver.olist_order_payments
WHERE payment_value < 0;

-- 7.7 Payment types and their frequencies
SELECT payment_type, COUNT(*) AS record_count
FROM silver.olist_order_payments
GROUP BY payment_type
ORDER BY record_count DESC;

-- 7.8 Payments referencing orders that do not exist
SELECT DISTINCT p.order_id
FROM silver.olist_order_payments p
LEFT JOIN silver.olist_orders o
    ON p.order_id = o.order_id
WHERE o.order_id IS NULL;


-- ============================================================
-- 8. CROSS-TABLE BUSINESS RECONCILIATION
-- ============================================================

-- 8.1 Compare item totals and payment totals per order.
-- This is an investigation, not a strict equality rule:
-- freight, vouchers, multiple payment records, cancellations,
-- and source semantics can affect the comparison.
WITH item_totals AS (
    SELECT
        order_id,
        SUM(price) AS items_value,
        SUM(freight_value) AS freight_value
    FROM silver.olist_order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT
        order_id,
        SUM(payment_value) AS payments_value
    FROM silver.olist_order_payments
    GROUP BY order_id
)
SELECT
    o.order_id,
    i.items_value,
    i.freight_value,
    p.payments_value,
    (COALESCE(i.items_value, 0)
     + COALESCE(i.freight_value, 0)) AS items_plus_freight,
    COALESCE(p.payments_value, 0) AS payments_value
FROM silver.olist_orders o
LEFT JOIN item_totals i ON o.order_id = i.order_id
LEFT JOIN payment_totals p ON o.order_id = p.order_id
WHERE i.order_id IS NULL
   OR p.order_id IS NULL
   OR ABS(
       COALESCE(i.items_value, 0)
       + COALESCE(i.freight_value, 0)
       - COALESCE(p.payments_value, 0)
   ) > 0.02
ORDER BY o.order_id;


-- ============================================================
-- END OF DATA QUALITY CHECKS
-- ============================================================
