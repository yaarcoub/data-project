/*

Stored Procedure: bronze.load_bronze
Description:
This stored procedure automates the initial data loading process of the
Bronze Layer in the Olist Data Warehouse project.

```
It performs the following operations:
  1. Truncates the existing Bronze tables to prepare for a full data reload.
  2. Loads raw data from Olist CSV source files into their corresponding
     Bronze tables using PostgreSQL COPY.
  3. Displays informative messages to track the loading progress.
  4. Measures and reports the loading duration for each table.
  5. Handles exceptions and reports error messages and SQL error codes.
  6. Raises encountered errors to ensure failed executions are not
     reported as successful.

Data Sources:
  - olist_customers_dataset.csv
  - olist_geolocation_dataset.csv
  - olist_order_items_dataset.csv
  - olist_order_payments_dataset.csv
  - olist_orders_dataset.csv
  - olist_products_dataset.csv
  - olist_sellers_dataset.csv
  - product_category_name_translation.csv

Loading Strategy:
  - Full Load (TRUNCATE + COPY)
  - Raw data ingestion into the Bronze Layer.
  - Execution monitoring and error handling.

Usage:
  CALL bronze.load_bronze();
```

\===============================================================================
*/



CREATE OR REPLACE PROCEDURE bronze.load_bronze()
LANGUAGE plpgsql
AS $$
DECLARE
    start_time TIMESTAMP;
    duration_ms NUMERIC;
BEGIN 
	RAISE NOTICE '====================================';
	RAISE NOTICE 'Starting Bronze Layer loading...';
	RAISE NOTICE '====================================';
	
	
	RAISE INFO    'truncating Table : bronze.olist_customers';
	TRUNCATE TABLE bronze.olist_customers;
	RAISE NOTICE 'Loading customers...';

	start_time := clock_timestamp();
	
	COPY bronze.olist_customers (
	    customer_id,
	    customer_unique_id,
	    customer_zip_code_prefix,
	    customer_city,
	    customer_state
	)
	FROM '/data/olist_customers_dataset.csv'
	WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');
	duration_ms :=EXTRACT(EPOCH FROM (clock_timestamp() - start_time)) ;
 	RAISE NOTICE 'Customers loaded successfully!';
    RAISE NOTICE ' loaded in % seconds', duration_ms;


	 
	RAISE NOTICE '--------------------------------------';

	RAISE INFO    'truncating Table : bronze.olist_geolocation';

	TRUNCATE TABLE bronze.olist_geolocation;
	start_time := clock_timestamp();
	RAISE NOTICE 'Loading olist_geolocation...';
	COPY bronze.olist_geolocation (
	    geolocation_zip_code_prefix,
	    geolocation_lat,
	    geolocation_lng,
	    geolocation_city,
	    geolocation_state
	)
	FROM '/data/olist_geolocation_dataset.csv'
	WITH (
	    FORMAT CSV,
	    HEADER TRUE,
	    DELIMITER ','
	);
	RAISE NOTICE 'olist_geolocation loaded successfully!';
	duration_ms :=EXTRACT(EPOCH FROM (clock_timestamp() - start_time)) ;
    RAISE NOTICE ' loaded in % seconds', duration_ms;

	RAISE NOTICE '--------------------------------------';
	

	RAISE INFO    'truncating Table :  bronze.olist_order_items;';
	TRUNCATE TABLE bronze.olist_order_items;
	RAISE NOTICE ' loading olist_order_items ... ';
	start_time := clock_timestamp();
	COPY bronze.olist_order_items (
	    order_id,
	    order_item_id,
	    product_id,
	    seller_id,
	    shipping_limit_date,
	    price,
	    freight_value
	)
	FROM '/data/olist_order_items_dataset.csv'
	WITH (
	    FORMAT CSV,
	    HEADER TRUE,
	    DELIMITER ','
	);
	
	RAISE NOTICE 'olist_order_items loaded successfully';
	duration_ms :=EXTRACT(EPOCH FROM (clock_timestamp() - start_time)) ;
    RAISE NOTICE ' loaded in % seconds', duration_ms;

	RAISE NOTICE '--------------------------------------';
	RAISE INFO    'truncating Table :  bronze.olist_order_payments;';
	TRUNCATE TABLE bronze.olist_order_payments;
	RAISE NOTICE 'loading olist_order_payments ...';
	start_time := clock_timestamp();
	COPY bronze.olist_order_payments (
	    order_id,
	    payment_sequential,
	    payment_type,
	    payment_installments,
	    payment_value
	)
	FROM '/data/olist_order_payments_dataset.csv'
	WITH (
	    FORMAT CSV,
	    HEADER TRUE,
	    DELIMITER ','
	);
	RAISE NOTICE 'olist_order_payments loaded successfully';
	duration_ms :=EXTRACT(EPOCH FROM (clock_timestamp() - start_time)) ;
    RAISE NOTICE ' loaded in % seconds', duration_ms;

	RAISE NOTICE '----------------------------------------';

	RAISE INFO    'truncating Table :  bronze.olist_orders';

	TRUNCATE TABLE bronze.olist_orders;
	RAISE NOTICE 'loading olist_orders ...';
	start_time := clock_timestamp();
	COPY bronze.olist_orders (
	    order_id,
	    customer_id,
	    order_status,
	    order_purchase_timestamp,
	    order_approved_at,
	    order_delivered_carrier_date,
	    order_delivered_customer_date,
	    order_estimated_delivery_date
	)
	FROM '/data/olist_orders_dataset.csv'
	WITH (
	    FORMAT CSV,
	    HEADER TRUE,
	    DELIMITER ','
	);

	RAISE NOTICE 'olist_orders loaded successfully !';
	duration_ms :=EXTRACT(EPOCH FROM (clock_timestamp() - start_time)) ;
    RAISE NOTICE ' loaded in % seconds', duration_ms;
	RAISE NOTICE '------------------------------------';
	RAISE INFO    'truncating Table :  bronze.olist_products';
	
	TRUNCATE TABLE bronze.olist_products;
	RAISE NOTICE 'loading olist_products ...';
	start_time := clock_timestamp();
	COPY bronze.olist_products (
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
	FROM '/data/olist_products_dataset.csv'
	WITH (
	    FORMAT CSV,
	    HEADER TRUE,
	    DELIMITER ','
	);
	
	RAISE NOTICE 'olist_products loaded successfully !';
	duration_ms :=EXTRACT(EPOCH FROM (clock_timestamp() - start_time)) ;
    RAISE NOTICE ' loaded in % seconds', duration_ms;
	RAISE NOTICE '------------------------------------';
	
	
	RAISE INFO 'Truncing table : bronze.olist_sellers ';
	TRUNCATE TABLE bronze.olist_sellers;
	RAISE NOTICE 'loading olist_sellers ...';
	start_time := clock_timestamp();
	COPY bronze.olist_sellers (
	    seller_id,
	    seller_zip_code_prefix,
	    seller_city,
	    seller_state
	)
	FROM '/data/olist_sellers_dataset.csv'
	WITH (
	    FORMAT CSV,
	    HEADER TRUE,
	    DELIMITER ','
	);
	duration_ms :=EXTRACT(EPOCH FROM (clock_timestamp() - start_time)) ;
	RAISE NOTICE 'olist_sellers loaded successfully';
    RAISE NOTICE ' loaded in % seconds', duration_ms;
	RAISE NOTICE '-----------------------------------';
	RAISE INFO 'Truncating table :  bronze.olist_product_category_translation ';
	
	TRUNCATE TABLE bronze.olist_product_category_translation;
	RAISE NOTICE 'loading olist_product_category_translatio ...';
	start_time := clock_timestamp();
	COPY bronze.olist_product_category_translation (
	    product_category_name,
	    product_category_name_english
	)
	FROM '/data/product_category_name_translation.csv'
	WITH (
	    FORMAT CSV,
	    HEADER TRUE,
	    DELIMITER ','
	);
    RAISE NOTICE 'product_category_translation loaded successfully! ';
	duration_ms :=EXTRACT(EPOCH FROM (clock_timestamp() - start_time)) ;	
    RAISE NOTICE ' loaded in % seconds', duration_ms;

	RAISE NOTICE 'Bronze loading completed!';
	
EXCEPTION
    WHEN OTHERS THEN

        RAISE NOTICE '================================';
        RAISE NOTICE 'ERROR OCCURRED DURING BRONZE LOADING';
        RAISE NOTICE 'Error message: %', SQLERRM;
        RAISE NOTICE 'Error code: %', SQLSTATE;
        RAISE NOTICE '================================';

        RAISE;

END;
$$;


