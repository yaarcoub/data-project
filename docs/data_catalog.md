# Olist Data Warehouse: Gold Layer

The Gold layer is the business-ready layer of the Olist Data Warehouse, used for reporting, dashboards and analytical queries. It is built as standard PostgreSQL views on top of the Silver layer.

## Schema

![Gold layer schema](../images/gold_schema.png)

`dim_customer` is shared by all three facts. `dim_product` and `dim_seller` connect to `fact_sales` only.

## Objects

| View | Type | Grain | Main source (`silver`) |
|---|---|---|---|
| `gold.dim_customer` | Dimension | `customer_id` | `olist_customers` |
| `gold.dim_product` | Dimension | `product_id` | `olist_products`, `olist_product_category_translation` |
| `gold.dim_seller` | Dimension | `seller_id` | `olist_sellers` |
| `gold.fact_sales` | Fact | `order_id`, `order_item_id` | `olist_order_items` |
| `gold.fact_orders` | Fact | `order_id` | `olist_orders` |
| `gold.fact_payments` | Fact | `order_id`, `payment_sequential` | `olist_order_payments` |

## Design notes

- No physical tables, surrogate keys or date dimension.
- Grains are modelling expectations. Views enforce no primary or foreign keys, so verify them with the checks below.
- `fact_sales` and `fact_payments` use an INNER JOIN to orders, so rows without a matching order are excluded.
- Dimension joins are LEFT JOINs, so fact rows are kept when a dimension match is missing.

## Calculated columns (`fact_orders`)

| Column | Calculation | Meaning |
|---|---|---|
| `delivery_duration_days` | Delivered to customer minus purchase time, in days | Actual delivery time |
| `delivery_delay_days` | Delivered to customer minus estimated delivery, in days | Positive is late, negative is early, NULL if a timestamp is missing |

## Usage rules

- `customer_id` identifies a customer record. Use `customer_unique_id` to identify repeat customers.
- Decide which `order_status` values count as completed sales before reporting revenue.
- Keep `price` and `freight_value` separate unless a KPI explicitly combines them.
- Aggregate each fact at its own grain. Joining payments directly to order items can inflate totals.
- `order_purchase_timestamp` in `fact_payments` is the order time, not the payment time.
- `product_category_name_english` is NULL when no translation exists.

## Example queries

Sales by product category:

```sql
SELECT dp.product_category_name_english, SUM(fs.price) AS total_item_price
FROM gold.fact_sales fs
LEFT JOIN gold.dim_product dp ON fs.product_id = dp.product_id
GROUP BY dp.product_category_name_english
ORDER BY total_item_price DESC;
```

Payment value by method:

```sql
SELECT payment_type, SUM(payment_value) AS total_payment_value
FROM gold.fact_payments
GROUP BY payment_type
ORDER BY total_payment_value DESC;
```

Orders by month:

```sql
SELECT DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
       COUNT(*) AS total_orders
FROM gold.fact_orders
GROUP BY order_month
ORDER BY order_month;
```

## Validation

Each query should return no rows.

```sql
SELECT order_id, order_item_id, COUNT(*)
FROM gold.fact_sales
GROUP BY order_id, order_item_id
HAVING COUNT(*) > 1;

SELECT order_id, COUNT(*)
FROM gold.fact_orders
GROUP BY order_id
HAVING COUNT(*) > 1;

SELECT order_id, payment_sequential, COUNT(*)
FROM gold.fact_payments
GROUP BY order_id, payment_sequential
HAVING COUNT(*) > 1;
```

Also compare row counts between each Silver source and its fact view, and investigate any difference.

## Maintenance

Update this README, the diagram and the data catalog whenever the Gold SQL changes.
