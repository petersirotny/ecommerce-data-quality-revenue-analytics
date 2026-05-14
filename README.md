# Ecommerce Revenue Quality Analytics

End-to-end ecommerce data analytics project focused on revenue performance, customer behavior, retention, product and category performance, payment collection, campaign performance, and refund risk analysis.

The project was built as a realistic business analytics workflow using **PostgreSQL, SQL, Python, pandas and Power BI**.

The goal was to create a full analytical pipeline from raw transactional data to clean reporting outputs and business insights.

---

## Dashboard Preview

### 1. Executive Overview

High-level business overview focused on revenue, orders, average order value, collection rate, refund rate, monthly revenue trend, month-over-month growth, country performance and category revenue share.

![Executive Overview](assets/screenshots/01_executive_overview.png)

---

### 2. Customer & Pareto Analysis

Customer revenue concentration analysis showing how many customers generate 50% and 80% of total revenue, top 10% customer revenue share, top customers and customer status distribution.

![Customer Pareto](assets/screenshots/02_customer_pareto.png)

---

### 3. Retention & Cohort Analysis

Cohort retention analysis showing how customer retention changes over time after the first purchase month.

![Retention Cohort](assets/screenshots/03_retention_cohort.png)

---

### 4. Product & Category Performance

Product and category performance analysis focused on top products, category-level revenue and order volume, and the best-performing product per category.

![Product Category](assets/screenshots/04_product_category.png)

---

### 5. Payment & Campaign Performance

Payment collection and campaign performance analysis showing monthly collection rate, unpaid amount, campaign revenue and conversion performance.

![Payment Campaign](assets/screenshots/05_payment_campaign.png)

---

### 6. Refund & Quality Risk

Refund and quality risk analysis focused on refund amount, refund rate, category refund risk, product refund risk and top products by refund rate.

![Refund Quality Risk](assets/screenshots/06_refund_quality_risk.png)

---

## Key Business Insights

Main findings from the analysis:

- Total net revenue reached approximately **€14.72M**.
- The business processed **5,503 orders**.
- Average order value was approximately **€2.67K**.
- Collection rate was approximately **87.8%**.
- Refund rate was approximately **1.2%** of gross revenue.
- Revenue is highly concentrated among top customers.
- Around **318 customers** generate 50% of total net revenue.
- Around **656 customers** generate 80% of total net revenue.
- The top 10% of customers generate approximately **23.5%** of total net revenue.
- Electronics is the strongest revenue category.
- Customer retention decreases over time after the first purchase month.
- Payment collection and unpaid amounts vary by month.
- Campaign performance differs by channel and conversion rate.
- Refund analysis reveals product-level quality risk and possible revenue leakage.

---

## Project Overview

This project analyzes a realistic ecommerce dataset containing customers, orders, order items, products, payments, refunds and marketing campaigns.

The analysis answers key business questions such as:

- How much revenue does the business generate over time?
- Which countries, products and categories drive the most revenue?
- How concentrated is revenue among top customers?
- How many customers generate 50% and 80% of total revenue?
- What does customer retention look like by cohort?
- Which products and categories perform best?
- Are there payment collection issues?
- Which campaigns generate the most revenue?
- Which products or categories create refund and quality risk?
- Are there data quality issues that could affect the analysis?

---

## Tools Used

- **PostgreSQL** – database and analytical views
- **SQL** – profiling, data quality checks, joins, aggregations, window functions and business queries
- **Python** – export pipeline and additional analytical transformations
- **pandas** – Pareto analysis, cohort analysis, KPI exports and CSV preparation
- **Power BI** – dashboard design and business reporting
- **Git / GitHub** – project versioning and portfolio presentation

---

## Data Pipeline

The project follows a structured analytics pipeline:

```text
PostgreSQL database
        ↓
SQL data profiling and quality checks
        ↓
Clean analytical views
        ↓
SQL dashboard export queries
        ↓
Python / pandas export pipeline
        ↓
CSV outputs
        ↓
Power BI dashboard
```

The main calculations were prepared in SQL and Python before being exported to Power BI.  
This keeps the reporting layer clean and makes the transformation logic easier to validate.

---

## SQL Layer

The SQL part of the project includes:

- data profiling
- data quality checks
- customer cleaning and join validation
- revenue base view creation
- net revenue analysis
- customer analysis
- product and category analysis
- payment and refund analysis
- campaign analysis
- final dashboard export queries

Key SQL concepts used:

- `JOIN`
- `GROUP BY`
- `COUNT DISTINCT`
- `CASE WHEN`
- CTEs
- window functions
- `ROW_NUMBER`
- `RANK`
- `LAG`
- running totals
- percentage share calculations
- top-per-group logic
- data quality validation queries

---

## Python / pandas Export Layer

The Python script `export_dashboard_data.py` connects to PostgreSQL, loads analytical SQL views and exports clean CSV files for Power BI.

The Python layer includes:

- loading SQL views from PostgreSQL
- revenue validation checks
- customer Pareto analysis
- cohort and retention analysis
- KPI table creation
- percentage-to-rate conversion for Power BI
- dashboard-ready CSV exports

Key pandas concepts used:

- `read_sql_query`
- `groupby`
- `agg`
- `merge`
- `sort_values`
- `cumsum`
- `pivot_table`
- calculated columns
- CSV export

---

## Data Quality Checks

Before building the dashboard, several data quality issues were checked and handled:

- missing or unknown customer IDs
- unknown products and categories
- duplicate customer records
- invalid order items
- cancelled or refunded orders
- join validation to prevent duplicated revenue
- revenue consistency checks
- gross revenue, discounts, refunds and net revenue validation

A separate validation export checks that:

```text
net revenue = gross revenue - discounts - refunds
```

This helps ensure that the final dashboard is based on consistent revenue logic.

---

## Power BI Dashboard Pages

The Power BI dashboard contains six report pages:

1. **Executive Overview**  
   High-level view of net revenue, orders, average order value, collection rate, refund rate, revenue trend, MoM growth, country revenue and category revenue share.

2. **Customer & Pareto Analysis**  
   Customer revenue concentration, top customer contribution, Pareto analysis and customer status distribution.

3. **Retention & Cohort Analysis**  
   Customer retention by cohort month, month 1 and month 2 retention KPIs, and average monthly retention.

4. **Product & Category Performance**  
   Top products by net revenue, category comparison and best product per category.

5. **Payment & Campaign Performance**  
   Payment collection rate, unpaid amount, campaign revenue and campaign conversion performance.

6. **Refund & Quality Risk**  
   Refund amount, refund rate, category refund risk, product refund risk and top products by refund rate.

---

## What This Project Demonstrates

This project demonstrates practical data analyst skills across the full analytics workflow:

- understanding business questions
- exploring and validating raw data
- identifying data quality issues
- building clean analytical SQL views
- preparing dashboard-ready exports with Python and pandas
- creating business KPIs
- building Power BI dashboards
- designing visual reports around business themes
- explaining insights from data

The project is intentionally built as an end-to-end workflow rather than a single dashboard file.

---

## Why This Project Is Relevant

In real business analytics, dashboards are only useful when the underlying data is clean, validated and structured correctly.

This project shows the full process:

```text
raw data → quality checks → analytical model → export pipeline → dashboard → business insights
```

It combines technical data preparation with practical business reporting.

---


## Final Summary

This project is a complete ecommerce analytics case study covering revenue, customers, retention, products, payments, campaigns and refunds.

It uses SQL and Python for data preparation and Power BI for reporting.  
The final dashboard provides both performance insights and risk-focused analysis, making it suitable as a portfolio project for data analyst, reporting analyst or junior BI analyst roles.