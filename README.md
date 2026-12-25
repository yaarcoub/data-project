# Olist E-commerce Data Warehouse

A PostgreSQL data warehouse that turns the raw CSV files of Olist, a Brazilian e-commerce marketplace, into data that answers business questions. It follows the **Medallion Architecture**: Bronze, Silver, Gold.

## Objective

Help management understand the business and make better decisions, using SQL queries or dashboards.

| Who | What they want to know |
|---|---|
| Management | Is the business growing? |
| Sales | Which products and categories earn the most? |
| Marketing | Who are the customers, and do they come back? |
| Product | Which products perform well or poorly? |
| Seller management | Which sellers perform best? |
| Finance | How much money is collected, and how do customers pay? |
| Customer experience | Are customers satisfied? |
| Logistics | Are orders delivered on time? |

## Architecture

![High-level architecture](/images/High_Level_Architecture.png)

| Layer | Purpose | Objects | Processing |
|---|---|---|---|
| **Bronze** | Keep the raw data | Tables | Batch full load (truncate and insert), no transformations |
| **Silver** | Clean and integrate | Tables | Batch full load, cleansing, derived columns, enrichment |
| **Gold** | Serve the business | Views (star schema) | No load: views query Silver directly |

Power BI is the consumption tool shown in the design.

## Data flow

![Data flow](/images/data_flow.png)

## Source data

Olist provides nine CSV files.

| File | Content |
|---|---|
| `olist_orders_dataset.csv` | Orders, status, purchase and delivery dates |
| `olist_order_items_dataset.csv` | Items, sellers, prices, freight |
| `olist_customers_dataset.csv` | Customers and their locations |
| `olist_products_dataset.csv` | Product attributes and categories |
| `olist_sellers_dataset.csv` | Sellers and their locations |
| `olist_order_payments_dataset.csv` | Payment types, values, installments |
| `olist_order_reviews_dataset.csv` | Review scores and comments |
| `olist_geolocation_dataset.csv` | ZIP-code prefixes and coordinates |
| `product_category_name_translation.csv` | Category names in Portuguese and English |

How the source files relate to each other:

![Source data model](/images/relation-between-files.jpg)

## Gold data model

Three dimensions describe *who* and *what*. Three facts record *what happened*.

![Gold schema](/images/gold_schema.png)

| View | One row per |
|---|---|
| `gold.dim_customer` | customer record |
| `gold.dim_product` | product |
| `gold.dim_seller` | seller |
| `gold.fact_sales` | order item |
| `gold.fact_orders` | order |
| `gold.fact_payments` | payment record |

Details are in the [Gold layer documentation](/docs/data_catalog.md).

## Business coverage

| Area | Example question | Status in Gold |
|---|---|---|
| Sales | What are the sales by month? | Supported |
| Customers | How many customers buy again? | Supported |
| Products | Which categories earn the most? | Supported, except review scores |
| Sellers | Which sellers sell the most? | Supported |
| Payments | Which payment method is most used? | Supported |
| Delivery | What share of orders arrive late? | Supported, except the link with reviews |
| Customer satisfaction | What is the average review score? | **Not yet available**: reviews are not in Gold |

## Key indicators

| Indicator | Definition |
|---|---|
| Product revenue | Sum of item prices |
| Freight value | Sum of freight values |
| Total orders | Count of distinct orders |
| Average order value | Product revenue / number of orders |
| Cancellation rate | Canceled orders / all orders × 100 |
| Repeat customer rate | Customers with more than one order / all customers × 100 |
| Delivery duration | Delivery date minus purchase date |
| Late delivery rate | Late delivered orders / delivered orders × 100 |

## Example query

Average order value for delivered orders:

```sql
SELECT SUM(price) / COUNT(DISTINCT order_id) AS average_order_value
FROM gold.fact_sales
WHERE order_status = 'delivered';
```

## Rules to read results correctly

- Canceled orders are not completed sales. State whether a figure covers delivered orders or all orders.
- Count people with `customer_unique_id`, not `customer_id`.
- An order can have several items, sellers and payments. Aggregate each fact separately before combining them.
- A missing delivery date is not zero days.
- Reviews belong to orders, so a review cannot be assigned reliably to one product in a multi-product order.

## Next steps

1. Load order reviews through Bronze and Silver, then add them to Gold.
2. Decide whether geolocation should enrich the customer and seller dimensions.
3. Build the Power BI dashboards.
