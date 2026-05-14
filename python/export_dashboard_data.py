# ======================================================
# EXPORT DASHBOARD DATA
# ======================================================


# ======================================================
# IMPORTS & SETUP
# ======================================================


import os 
import pandas as pd
from sqlalchemy import create_engine

os.makedirs("output/csv", exist_ok=True)

engine = create_engine(
    "postgresql+psycopg2://postgres:1234@localhost:5432/ecommerce_realworld_v2"
)

def load_export_query(path, export_name):
    with open(path, "r", encoding="utf-8") as file:
        sql_text = file.read()

    marker = f"-- EXPORT: {export_name}"
    marker_position = sql_text.find(marker)

    if marker_position == -1:
        raise ValueError(f"Export query not found: {export_name}")

    query_start = sql_text.find("\n", marker_position) + 1
    query_end = sql_text.find(";", query_start)

    if query_end == -1:
        raise ValueError(f"Query end not found for export: {export_name}")

    query = sql_text[query_start:query_end + 1].strip()

    return query


# ======================================================
# LOAD SQL VIEWS
# ======================================================


df_orders = pd.read_sql_query("select * from order_revenue_base", engine)
df_customers = pd.read_sql_query("select * from clean_customers", engine)
df_items = pd.read_sql_query("select * from valid_order_items", engine)

print("df_orders:", df_orders.shape)
print("df_customers:", df_customers.shape)
print("df_items:", df_items.shape)


# ======================================================
# BASIC VALIDATIONS
# ======================================================

gross_revenue = df_orders["gross_revenue"].sum()
discount_amount = df_orders["discount_amount"].sum()
refund_amount = df_orders["refund_amount"].sum()
net_revenue = df_orders["net_revenue"].sum()
paid_amount = df_orders["paid_amount"].sum()
calculated_net_revenue = gross_revenue - discount_amount - refund_amount
net_revenue_difference = calculated_net_revenue - net_revenue

total_validation = pd.DataFrame([
    {"metric": "gross_revenue", "value": gross_revenue},
    {"metric": "discount_amount", "value": discount_amount},
    {"metric": "refund_amount", "value": refund_amount},
    {"metric": "net_revenue", "value": net_revenue},
    {"metric": "paid_amount", "value": paid_amount},
    {"metric": "calculated_net_revenue", "value": calculated_net_revenue},
    {"metric": "net_revenue_difference", "value": net_revenue_difference}
])

total_validation.to_csv("output/csv/total_validation.csv", index=False)


# ======================================================
# CUSTOMER PARETO ANALYSIS
# ======================================================


customer_revenue = (
    df_orders[df_orders["customer_id"].notna()]
    .groupby("customer_id")
    .agg(
        order_count=("order_id", "count"),
        net_revenue=("net_revenue", "sum")
    )
    .reset_index()
)

customer_revenue = customer_revenue.merge(
    df_customers[
        ["customer_id", "customer_name", "country", "customer_status"]
    ],
    on="customer_id",
    how="left"
)

customer_revenue = customer_revenue[
    customer_revenue["customer_name"].notna()
].copy()

customer_revenue["avg_order_value"] = (
    customer_revenue["net_revenue"] / customer_revenue["order_count"]
)

customer_revenue = (
    customer_revenue
    .sort_values("net_revenue", ascending=False)
    .reset_index(drop=True)
)

total_known_customer_revenue = customer_revenue["net_revenue"].sum()

customer_revenue["customer_rank"] = range(1, len(customer_revenue) + 1)

customer_revenue["revenue_share"] = (
    customer_revenue["net_revenue"] * 100.0 / total_known_customer_revenue
)

customer_revenue["cumulative_revenue"] = customer_revenue["net_revenue"].cumsum()

customer_revenue["cumulative_share"] = (
    customer_revenue["cumulative_revenue"] * 100.0 / total_known_customer_revenue
)

threshold_50 = customer_revenue[
    customer_revenue["cumulative_share"] >= 50
]
customers_for_50 = threshold_50.iloc[0]["customer_rank"]

threshold_80 = customer_revenue[
    customer_revenue["cumulative_share"] >= 80
]
customers_for_80 = threshold_80.iloc[0]["customer_rank"]

top_10_count = max(1, int(len(customer_revenue) * 0.10))

top_10_df = customer_revenue.iloc[:top_10_count]

top_10_share = round(
    top_10_df["net_revenue"].sum() * 100.0 / total_known_customer_revenue,
    2
)

customer_revenue["revenue_share_rate"] = (
    customer_revenue["revenue_share"] / 100
)

customer_revenue["cumulative_share_rate"] = (
    customer_revenue["cumulative_share"] / 100
)

def assign_pareto_group(row):
    if row["customer_rank"] <= top_10_count:
        return "Top 10%"
    elif row["customer_rank"] <= customers_for_50:
        return "Up to 50%"
    elif row["customer_rank"] <= customers_for_80:
        return "50% to 80%"
    else:
        return "Other"


customer_revenue["pareto_group"] = customer_revenue.apply(
    assign_pareto_group,
    axis=1
)

customer_revenue["top_10_revenue"] = customer_revenue["net_revenue"].where(
    customer_revenue["pareto_group"] == "Top 10%"
)

customer_revenue["up_to_50_revenue"] = customer_revenue["net_revenue"].where(
    customer_revenue["pareto_group"] == "Up to 50%"
)

customer_revenue["from_50_to_80_revenue"] = customer_revenue["net_revenue"].where(
    customer_revenue["pareto_group"] == "50% to 80%"
)

customer_revenue["other_revenue"] = customer_revenue["net_revenue"].where(
    customer_revenue["pareto_group"] == "Other"
)

pareto_kpi = pd.DataFrame([
    {
        "metric": "customer_count_for_50_percent_revenue",
        "value": customers_for_50
    },
    {
        "metric": "customer_count_for_80_percent_revenue",
        "value": customers_for_80
    },
    {
        "metric": "top_10_percent_customer_revenue_share_rate",
        "value": top_10_share / 100
    }
])

customer_revenue = customer_revenue[
    [
        "customer_id",
        "customer_name",
        "country",
        "customer_status",
        "order_count",
        "net_revenue",
        "top_10_revenue",
        "up_to_50_revenue",
        "from_50_to_80_revenue",
        "other_revenue",
        "avg_order_value",
        "customer_rank",
        "pareto_group",
        "revenue_share",
        "revenue_share_rate",
        "cumulative_revenue",
        "cumulative_share",
        "cumulative_share_rate"
    ]
]

customer_revenue.to_csv("output/csv/customer_revenue.csv", index=False)
pareto_kpi.to_csv("output/csv/pareto_kpi.csv", index=False)


# ======================================================
# COHORT / RETENTION ANALYSIS
# ======================================================


cohort_base = df_orders.copy()
cohort_base = cohort_base[cohort_base["customer_id"].notna()]

cohort_base["order_month"] = pd.to_datetime(cohort_base["order_month"])
cohort_base["order_month"] = cohort_base["order_month"].dt.to_period("M")

cohort_base["cohort_month"] = cohort_base.groupby("customer_id")["order_month"].transform("min")
cohort_base["month_number"] = (cohort_base["order_month"] - cohort_base["cohort_month"]).apply(lambda x: x.n)
unique_df = cohort_base[["customer_id", "cohort_month", "month_number"]].drop_duplicates()

cohort_table = unique_df.pivot_table(
    index="cohort_month",
    columns="month_number",
    values="customer_id",
    aggfunc="nunique",
    fill_value=0
)

cohort_size = cohort_table[0]
retention_table = cohort_table.divide(cohort_size, axis=0)

cohort_table_export = cohort_table.reset_index()
retention_table_export = retention_table.reset_index()

cohort_table_export["cohort_month"] = cohort_table_export["cohort_month"].astype(str)
retention_table_export["cohort_month"] = retention_table_export["cohort_month"].astype(str)

cohort_table_export.to_csv("output/csv/cohort_table.csv", index=False)
retention_table_export.to_csv("output/csv/retention_table.csv", index=False)


cohort_count = len(retention_table)
avg_month_1_retention_rate = retention_table[1].mean() if 1 in retention_table.columns else 0
avg_month_2_retention_rate = retention_table[2].mean() if 2 in retention_table.columns else 0

retention_kpi = pd.DataFrame([
    {"metric": "cohort_count", "value": cohort_count},
    {"metric": "avg_month_1_retention_rate", "value": avg_month_1_retention_rate},
    {"metric": "avg_month_2_retention_rate", "value": avg_month_2_retention_rate}
])

retention_kpi.to_csv("output/csv/retention_kpi.csv", index=False)


# ======================================================
# DASHBOARD EXPORTS
# ======================================================


dashboard_export_path = "sql/10_dashboard_exports.sql"


# ======================================================
# MONTHLY REVENUE EXPORT
# ======================================================


monthly_revenue_query = load_export_query(
    dashboard_export_path,
    "monthly_revenue"
)

monthly_revenue = pd.read_sql_query(monthly_revenue_query, engine)

monthly_revenue["net_revenue_rate"] = monthly_revenue["net_revenue_pct"] / 100 
monthly_revenue["paid_vs_net_rate"] = monthly_revenue["paid_vs_net_pct"] / 100
monthly_revenue["refund_rate"] = monthly_revenue["refund_rate_pct"] / 100
monthly_revenue["mom_growth_rate"] = monthly_revenue["mom_growth_pct"] / 100

monthly_revenue = monthly_revenue.drop(
    columns=[
        "net_revenue_pct",
        "paid_vs_net_pct",
        "refund_rate_pct",
        "mom_growth_pct"
    ]
)

monthly_revenue.to_csv("output/csv/monthly_revenue.csv", index=False)


# ======================================================
# COUNTRY REVENUE EXPORT
# ======================================================


country_revenue_query = load_export_query(
    dashboard_export_path,
    "country_revenue"
)

country_revenue = pd.read_sql_query(country_revenue_query, engine)

country_revenue["net_revenue_rate"] = country_revenue["net_revenue_pct"] / 100
country_revenue["paid_vs_net_rate"] = country_revenue["paid_vs_net_pct"] / 100
country_revenue["country_net_revenue_share_rate"] = country_revenue["country_net_revenue_share_pct"] / 100

country_revenue = country_revenue.drop(
    columns=[
        "net_revenue_pct",
        "paid_vs_net_pct",
        "country_net_revenue_share_pct"
    ]
)

country_revenue.to_csv("output/csv/country_revenue.csv", index=False)


# ======================================================
# CATEGORY REVENUE EXPORT
# ======================================================


category_revenue_query = load_export_query(
    dashboard_export_path,
    "category_revenue"
)

category_revenue = pd.read_sql_query(category_revenue_query, engine)

category_revenue["category_net_revenue_share_rate"] = category_revenue["category_net_revenue_share_pct"] / 100

category_revenue = category_revenue.drop(
    columns=["category_net_revenue_share_pct"]
)

category_revenue.to_csv("output/csv/category_revenue.csv", index=False)


product_revenue_query = load_export_query(
    dashboard_export_path,
    "product_revenue"
)

product_revenue = pd.read_sql_query(product_revenue_query, engine)

top_product_per_category = (
    product_revenue
    .sort_values("net_revenue_after_refunds", ascending=False)
    .groupby("category")
    .head(1)
    .reset_index(drop=True)
)

top_product_per_category = top_product_per_category[
    [
        "category",
        "product_id",
        "product_name",
        "brand",
        "order_count",
        "quantity_sold",
        "gross_revenue",
        "refund_amount",
        "net_revenue_after_refunds",
        "avg_unit_price"
    ]
]

product_revenue.to_csv("output/csv/product_revenue.csv", index=False)
top_product_per_category.to_csv("output/csv/top_product_per_category.csv", index=False)

# ======================================================
# PAYMENT COLLECTION EXPORT
# ======================================================


payment_collection_risk_query = load_export_query(
    dashboard_export_path,
    "payment_collection_risk"
)

payment_collection_risk = pd.read_sql_query(payment_collection_risk_query, engine)

payment_collection_risk["paid_vs_net_rate"] = payment_collection_risk["paid_vs_net_pct"] / 100

payment_collection_risk = payment_collection_risk.drop(
    columns=["paid_vs_net_pct"]
)

payment_collection_risk.to_csv("output/csv/payment_collection_risk.csv", index=False)


# ======================================================
# CAMPAIGN PERFORMANCE EXPORT
# ======================================================


campaign_performance_query = load_export_query(
    dashboard_export_path,
    "campaign_performance"
)

campaign_performance = pd.read_sql_query(campaign_performance_query, engine)

campaign_performance["open_rate"] = campaign_performance["open_rate_pct"] / 100
campaign_performance["click_rate"] = campaign_performance["click_rate_pct"] / 100
campaign_performance["conversion_rate"] = campaign_performance["conversion_rate_pct"] / 100

campaign_performance = campaign_performance.drop(
    columns=[
        "open_rate_pct",
        "click_rate_pct",
        "conversion_rate_pct"
    ]
)

campaign_performance.to_csv("output/csv/campaign_performance.csv", index=False)


# ======================================================
# EXECUTIVE KPI EXPORT
# ======================================================


total_net_revenue = monthly_revenue["net_revenue"].sum()
total_gross_revenue = monthly_revenue["gross_revenue"].sum()
total_orders = monthly_revenue["order_count"].sum()
total_paid_amount = monthly_revenue["paid_amount"].sum()
total_refund_amount = monthly_revenue["refund_amount"].sum()

executive_kpis = pd.DataFrame([{
    "total_net_revenue": total_net_revenue,
    "total_gross_revenue": total_gross_revenue,
    "total_orders": total_orders,
    "avg_order_value": total_net_revenue / total_orders,
    "paid_vs_net_rate": total_paid_amount / total_net_revenue,
    "refund_rate": total_refund_amount / total_gross_revenue
}])

executive_kpis.to_csv("output/csv/executive_kpis.csv", index=False)