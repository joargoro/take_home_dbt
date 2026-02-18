# Stori DAE Challenge

Minimal dbt project that:
- loads `seeds/sales_data.csv` into Postgres as seed model `sales_data`
- builds:
  - `stg_sales_data` (strict casting, fail fast; assumes order_id is unique)
  - `total_sales_per_customer`
  - `orders_per_month`
  - `orders_per_month_incremental` (incremental with 2-month lookback)
- defines schema tests in `models/schema.yml`

## Requirements
- Docker + Docker Compose

## Run everything (seeds + models + tests)
```bash
docker compose up --build
```

This runs `dbt build` inside the `dbt` container.

## Solution notes (parts 1–4)

### Part 1: Basic Data Transformation (Customer Sales)
**Model:** `marts/total_sales_per_customer`

- **Logic:** Aggregates total sales per customer using `SUM(amount)` grouped by `customer_id`.
- **Why this model:** Represents a common business metric and enforces a clear grain: **one row per customer**.
- **Tests:**  
  - `stg_sales_data.customer_id`: `not_null` ensures every record is attributed to a customer.
  - `total_sales_per_customer.customer_id`: `not_null` + `unique` enforces the model grain.
  - `total_sales`: `not_null` ensures downstream users don’t handle unexpected null totals.

### Part 2: Basic Analysis (Monthly Orders)
**Model:** `marts/orders_per_month`

- **Logic:** Uses `DATE_TRUNC('month', order_date)` to bucket orders into months (first day of the month) and counts orders per month.
- **Why this approach:** Ensures consistent month bucketing and avoids date-format edge cases.
- **Tests:**  
  - `month`: `not_null` + `unique` enforces **one row per month**.
  - `order_count`: `not_null`.

### Part 3: Incremental Loading
**Model:** `marts/orders_per_month_incremental` (Option 1)

- **Goal:** Demonstrate incremental materialization by appending only **new months** since the last run.
- **Logic:** This model references the already aggregated `orders_per_month` model and filters to only months greater than the max month currently present in the incremental target table (`{{ this }}`) during incremental runs.
- **Key configurations:**
  - `materialized='incremental'`
  - `unique_key='month'`
  - **Incremental filter:**
    - `month > coalesce((select max(month) from {{ this }}), date '1900-01-01')`
  - The `coalesce(...)` fallback ensures the first incremental run does not filter out all rows when the target table is empty.

### Part 4: dbt Fundamentals

#### 1) Explain what dbt is and its main purpose in data analytics
dbt helps you take data that’s already in your warehouse and turn it into tables that are useful for reporting and analysis. You do it with SQL, but in an organized way: you can version your changes, run tests, and document what each transformation does.

#### 2) List three key components of a dbt project and describe their functions
- **Models (`.sql`):** SQL `SELECT` statements that define transformations. dbt compiles these and handles materialization (table/view/incremental), building a dependency DAG via `ref()`. In this repo, these live under the `models/` folder.
- **Sources (`.yml`):** Definitions of upstream/raw tables. They document where data comes from and enable lineage visibility (and optionally freshness checks). In this repo, sources are not defined because the input dataset is provided as a `seed` (`seeds/sales_data.csv`) instead of coming from existing raw tables in the warehouse.
- **Tests (`.yml`):** Automated validations such as `not_null`, `unique`, and `relationships` that enforce data quality and detect regressions before data is consumed downstream. In this repo, these tests are defined inside the `schema.yml` files under the `models/` folder.

## Inspect results (optional)
Postgres is exposed on `localhost:5432`
- DB: `analytics`
- User: `dbt`
- Pass: `dbt`

Tables/views will be created under schema `public`:
- `public.sales_data` (seed)
- `public.stg_sales_data` (view)
- `public.total_sales_per_customer` (table)
- `public.orders_per_month` (table)
- `public.orders_per_month_incremental` (incremental table)

## Fail-fast data quality
`stg_sales_data` uses strict casting (`amount::numeric`). If `amount` arrives in a non-numeric-clean format,
the model run will fail by design so the issue can be addressed with stakeholders rather than silently corrected.

## Rebuild from scratch
```bash
docker compose down -v
docker compose up --build
```
