
-- ============================================================
-- OLIST DATA WAREHOUSE
-- BRONZE LAYER - TABLE CREATION
-- PostgreSQL
-- ============================================================

-- Create schema
CREATE SCHEMA IF NOT EXISTS bronze;

-- Drop existing tables
DROP TABLE IF EXISTS bronze.olist_customers;


-- 1. Customers
CREATE TABLE bronze.olist_customers (
    customer_id VARCHAR(32),
    customer_unique_id VARCHAR(32),
    customer_zip_code_prefix VARCHAR(5),
    customer_city VARCHAR(100),
    customer_state VARCHAR(2)
);

DROP TABLE IF EXISTS bronze.olist_geolocation;


-- 2. Geolocation
CREATE TABLE bronze.olist_geolocation (
    geolocation_zip_code_prefix VARCHAR(5),
    geolocation_lat NUMERIC(18, 14),
    geolocation_lng NUMERIC(18, 14),
    geolocation_city VARCHAR(100),
    geolocation_state VARCHAR(2)
);

DROP TABLE IF EXISTS bronze.olist_order_items;


-- 3. Order items
CREATE TABLE bronze.olist_order_items (
    order_id VARCHAR(32),
    order_item_id INT,
    product_id VARCHAR(32),
    seller_id VARCHAR(32),
    shipping_limit_date TIMESTAMP,
    price NUMERIC(10, 2),
    freight_value NUMERIC(10, 2)
);

DROP TABLE IF EXISTS bronze.olist_order_payments;
-- 4. Order payments
CREATE TABLE bronze.olist_order_payments (
    order_id VARCHAR(32),
    payment_sequential INT,
    payment_type VARCHAR(50),
    payment_installments INT,
    payment_value NUMERIC(10, 2)
);


DROP TABLE IF EXISTS bronze.olist_orders;

-- 5. Orders
CREATE TABLE bronze.olist_orders (
    order_id VARCHAR(32),
    customer_id VARCHAR(32),
    order_status VARCHAR(30),
    order_purchase_timestamp TIMESTAMP,
    order_approved_at TIMESTAMP,
    order_delivered_carrier_date TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

DROP TABLE IF EXISTS bronze.olist_products;


-- 6. Products
CREATE TABLE bronze.olist_products (
    product_id VARCHAR(32),
    product_category_name VARCHAR(100),
    product_name_lenght INT,
    product_description_lenght INT,
    product_photos_qty INT,
    product_weight_g INT,
    product_length_cm INT,
    product_height_cm INT,
    product_width_cm INT
);

DROP TABLE IF EXISTS bronze.olist_sellers;

-- 7. Sellers
CREATE TABLE bronze.olist_sellers (
    seller_id VARCHAR(32),
    seller_zip_code_prefix VARCHAR(5),
    seller_city VARCHAR(100),
    seller_state VARCHAR(2)
);

DROP TABLE IF EXISTS bronze.olist_product_category_translation;
-- 8. Product category translation
CREATE TABLE bronze.olist_product_category_translation (
    product_category_name VARCHAR(100),
    product_category_name_english VARCHAR(100)
);

-- Verify table creation
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'bronze'
  AND table_name LIKE 'olist_%'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;
