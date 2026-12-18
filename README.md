# MarketDB — SQL Data Cleaning & KPI Analysis

A **SQL Server (T-SQL)** project focused on cleaning e-commerce data, creating reusable SQL views, and analyzing key business KPIs.

## Data Cleaning

Implemented in `script/data_cleaning_views.sql`:

- **Customers** — Deduplication, name and email standardization, phone number formatting, and missing value handling.
- **Products** — Name and category standardization, missing brand handling.
- **Orders** — Date conversion, order status and payment method standardization.
- **Order Items** — Missing price handling, discount defaults, and line total calculation.
- **Sellers** — Name and city standardization, rating formatting.

## KPI Analysis

Implemented in `script/kpi_queries.sql`:

- Net Revenue & Average Order Value (AOV)
- Cancellation & Return Rate
- Monthly Revenue Trend
- Category Performance
- Top 5 Sellers by Revenue
- Inactive Customers

## Dataset

Source CSV files are located in `datasets/`:

- `customers.csv`
- `orders.csv`
- `order_items.csv`
- `products.csv`
- `sellers.csv`

## Getting Started

1. Create the `MarketDB` database and import CSV files into raw tables.
2. Run `script/data_cleaning_views.sql` to create cleaning views.
3. Run `script/kpi_queries.sql` to generate KPIs and analytical results.

## Technologies

- Microsoft SQL Server
- T-SQL
- Views, CTEs, Window Functions
- Aggregations & Joins
