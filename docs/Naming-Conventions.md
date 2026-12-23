# Data Warehouse Naming Conventions and Standards

## 1. General Principles

These conventions apply to database objects and columns created
throughout the Data Warehouse project. Consistent naming makes the model
easier to understand, maintain, and extend.

### 1.1 Naming Style

-   **Case and separator:** Use `snake_case` for all names.
-   **Language:** Use English for database object names and column
    names.
-   **Reserved words:** Avoid SQL reserved keywords when naming tables,
    columns, schemas, and other database objects.
-   **Clarity:** Choose descriptive names that communicate the purpose
    of the object.

**Examples:** `order_items`, `customer_key`, `load_date`

------------------------------------------------------------------------

## 2. Layer Naming Conventions

### 2.1 Bronze Layer

Bronze tables store data ingested from source systems. Table names
should begin with the source system or dataset name, followed by the
source entity.

**Pattern:**

``` text
<source>_<entity>
```

**Examples:**

-   `olist_orders`
-   `olist_order_items`
-   `olist_customers`

### 2.2 Silver Layer

Silver tables contain cleaned, standardized, and validated data. Keep a
consistent naming approach so that the source and entity remain
recognizable.

**Pattern:**

``` text
<source>_<entity>
```

**Examples:**

-   `olist_orders`
-   `olist_order_items`
-   `olist_customers`

> **Note:** Bronze and Silver tables may have similar names if they are
> stored in separate database schemas. The schema identifies the layer,
> while the table name identifies the dataset.

### 2.3 Gold Layer

The Gold layer contains business-oriented models, such as fact tables,
dimension tables, and aggregate tables.

Start each table name with a prefix indicating its role, followed by the
business entity.

**Pattern:**

``` text
<category>_<entity>
```

  -----------------------------------------------------------------------
  Prefix                  Purpose                 Example
  ----------------------- ----------------------- -----------------------
  `fact_`                 Stores business events  `fact_orders`
                          and measurable          
                          activities              

  `dim_`                  Stores descriptive      `dim_customers`
                          attributes used for     
                          analysis                

  `agg_`                  Stores pre-aggregated   `agg_monthly_sales`
                          data for specific       
                          analytical needs        
  -----------------------------------------------------------------------

------------------------------------------------------------------------

## 3. Column Naming Conventions

### 3.1 Dimension Primary Keys

Primary keys in dimension tables must end with the suffix `_key`.

Use the dimension entity name followed by `_key`.

**Pattern:**

``` text
<dimension_entity>_key
```

**Examples:** `customer_key`, `product_key`, `seller_key`, `date_key`

These keys are typically surrogate keys used to identify dimension
records in the Data Warehouse.

### 3.2 Foreign Keys in Fact Tables

Foreign key columns in fact tables should use the same names as the
corresponding primary keys in dimension tables.

**Examples:** `customer_key`, `product_key`, `seller_key`, `date_key`

This makes relationships between fact and dimension tables clear and
consistent.

### 3.3 Source Identifiers

Keep source-system identifiers distinguishable from Data Warehouse
surrogate keys.

**Examples:** `order_id`, `customer_id`, `product_id`, `seller_id`

Do not automatically rename a source identifier to `_key` unless it is
actually being used as a Data Warehouse key.

------------------------------------------------------------------------

## 4. Technical Columns

Technical columns support data loading, tracking, and auditing.

Their names must begin with the prefix `dwh_`, followed by a descriptive
name that indicates the column's purpose.

**Pattern:**

``` text
dwh_<descriptive_name>
```

  -----------------------------------------------------------------------
  Column                              Purpose
  ----------------------------------- -----------------------------------
  `dwh_load_date`                     Date when the record was loaded

  `dwh_created_at`                    Timestamp when the record was
                                      created in the warehouse

  `dwh_updated_at`                    Timestamp when the record was last
                                      updated

  `dwh_source_system`                 Identifies the source system

  `dwh_batch_id`                      Identifies the ingestion or
                                      processing batch
  -----------------------------------------------------------------------

Use only the technical columns relevant to the table and the project's
loading strategy.

------------------------------------------------------------------------

## 5. Stored Procedure Naming Conventions

Stored procedures responsible for loading data must follow this naming
pattern:

``` text
load_<layer>
```

  Stored procedure   Responsibility
  ------------------ ---------------------------------------------
  `load_bronze`      Loads raw data into the Bronze layer
  `load_silver`      Cleans and loads data into the Silver layer
  `load_gold`        Builds or refreshes Gold-layer models

If separate procedures are needed for individual entities, use an
extended pattern:

``` text
load_<layer>_<entity>
```

**Examples:** `load_bronze_orders`, `load_silver_customers`

------------------------------------------------------------------------

## 6. Quick Reference

  Object                  Naming rule             Example
  ----------------------- ----------------------- ---------------------
  General names           `snake_case`, English   `order_items`
  Bronze table            `<source>_<entity>`     `olist_orders`
  Silver table            `<source>_<entity>`     `olist_orders`
  Gold fact table         `fact_<entity>`         `fact_orders`
  Gold dimension table    `dim_<entity>`          `dim_customers`
  Gold aggregate table    `agg_<entity>`          `agg_monthly_sales`
  Dimension primary key   `<entity>_key`          `customer_key`
  Technical column        `dwh_<name>`            `dwh_load_date`
  Loading procedure       `load_<layer>`          `load_bronze`

------------------------------------------------------------------------

## 7. Example Across the Layers

The following example illustrates how the conventions can be applied to
an orders dataset.

  Layer    Schema     Table
  -------- ---------- ----------------
  Bronze   `bronze`   `olist_orders`
  Silver   `silver`   `olist_orders`
  Gold     `gold`     `fact_orders`

The schema identifies the processing layer, while the table name
identifies the data or business purpose.

**Apply these conventions consistently throughout the project.** If a
new naming requirement is introduced, document it here before applying
it across the Data Warehouse.
