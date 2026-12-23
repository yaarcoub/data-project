# Olist Data Warehouse

## Data Engineering Project Documentation

> **Project scope:** Build an analytical data warehouse using the Olist
> Brazilian E-Commerce dataset.

------------------------------------------------------------------------

## 1. Project Overview

### 1.1 Objective

The objective of this project is to design and build a centralized
**Data Warehouse** that transforms raw e-commerce data into reliable
information for business analysis and decision-making.

The warehouse will bring together data about orders, customers,
products, sellers, payments, and reviews.

### 1.2 Business Analysis Goals

The Data Warehouse should make it possible to investigate the following
business areas:

  Business area         Example analysis
  --------------------- ----------------------------------------------
  Sales performance     Revenue, order volume, and sales trends
  Customer behaviour    Purchasing patterns and customer activity
  Product performance   Best-selling products and product categories
  Payment methods       Payment types, values, and instalments
  Seller performance    Sales and order activity by seller
  Customer reviews      Review scores and customer satisfaction

These areas define the main analytical goals of the project. Specific
business questions and metrics will be defined during the data
exploration and modeling stages.

------------------------------------------------------------------------

## 2. Understanding the Source Data

### 2.1 Dataset Description

The project uses the **Olist Brazilian E-Commerce dataset**.

The `data/` directory contains nine CSV files. These files are the raw
source data used as input for the Data Warehouse.

  --------------------------------------------------------------------------------------------
                            \# Source file                               Description
  ---------------------------- ----------------------------------------- ---------------------
                             1 `olist_orders_dataset.csv`                Orders placed by
                                                                         customers

                             2 `olist_order_items_dataset.csv`           Items purchased in
                                                                         each order

                             3 `olist_customers_dataset.csv`             Customer records and
                                                                         location identifiers

                             4 `olist_products_dataset.csv`              Product attributes
                                                                         and category
                                                                         information

                             5 `olist_sellers_dataset.csv`               Seller records and
                                                                         location identifiers

                             6 `olist_order_payments_dataset.csv`        Payment details for
                                                                         orders

                             7 `olist_order_reviews_dataset.csv`         Customer reviews and
                                                                         review scores

                             8 `olist_geolocation_dataset.csv`           ZIP-code prefix
                                                                         geographical
                                                                         coordinates

                             9 `product_category_name_translation.csv`   Product category name
                                                                         translations
  --------------------------------------------------------------------------------------------

### 2.2 Relationships Between the Source Files

Before designing the Data Warehouse, we need to understand how the
source datasets relate to one another.

The relationships are established through shared identifiers, such as:

-   `order_id`
-   `customer_id`
-   `product_id`
-   `seller_id`
-   `customer_unique_id`
-   `geolocation_zip_code_prefix`

The diagram below provides an overview of the relationships between the
Olist source files.

![Relationships between Olist
datasets](images/relation-between-files.jpg)

**Why this step matters**

Understanding the source relationships helps us to:

-   Identify primary keys and foreign keys.
-   Understand how records from different files can be joined.
-   Detect one-to-many and potentially many-to-many relationships.
-   Avoid unintended row duplication when joining datasets.
-   Prepare a suitable analytical data model.

> **Important:** The source data model and the Data Warehouse model are
> not necessarily the same. We will study the source relationships
> first, then design fact and dimension tables that support the business
> analysis goals.

------------------------------------------------------------------------

## 3. Project Workflow

The project will be developed progressively using the Medallion
Architecture.

  ------------------------------------------------------------------------
                         Stage Layer / activity      Main responsibility
  ---------------------------- --------------------- ---------------------
                             1 Data exploration      Inspect files,
                                                     columns, data types,
                                                     relationships, and
                                                     data quality

                             2 Bronze layer          Ingest and preserve
                                                     the raw source data

                             3 Silver layer          Clean, standardize,
                                                     validate, and
                                                     integrate the data

                             4 Gold layer            Create analytical
                                                     fact and dimension
                                                     tables

                             5 Data analysis         Use SQL to answer
                                                     business questions
                                                     and calculate metrics
  ------------------------------------------------------------------------

### 3.1 Bronze --- Raw Data

Load the source CSV files into the data platform while preserving the
original values and structure as much as possible.

### 3.2 Silver --- Cleaned and Integrated Data

Improve data quality by handling missing values, duplicates,
inconsistent formats, and invalid records. Integrate related datasets
where appropriate.

### 3.3 Gold --- Business-Ready Data

Create analytical models, including fact and dimension tables, designed
to support reporting and business analysis.

------------------------------------------------------------------------

## 4. Initial Deliverables

At the end of the project, we aim to have:

-   A documented understanding of the Olist source datasets.
-   A data ingestion process.
-   Bronze, Silver, and Gold data layers.
-   A documented Data Warehouse schema.
-   Fact and dimension tables.
-   SQL queries that answer the business questions.
-   Data quality checks and documentation of the transformations.

------------------------------------------------------------------------

## 5. Immediate Next Step

**Start with data exploration.**

Before loading or transforming the data, inspect each CSV file:

1.  List its columns and data types.
2.  Count the number of rows.
3.  Identify candidate primary keys.
4.  Check missing values and duplicate records.
5.  Examine the relationships between identifiers.
6.  Record initial observations and potential data quality issues.

This exploration will provide the information needed to design the
ingestion process and the Data Warehouse model.
