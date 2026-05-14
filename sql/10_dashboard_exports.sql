-- ======================================================
-- 10 DASHBOARD EXPORT QUERIES
-- ======================================================


-- ======================================================
-- Monthly revenue export
-- ======================================================

-- EXPORT: monthly_revenue

with monthly_base as (
select
	order_month,
	count(*) as order_count,
	round(sum(gross_revenue)::numeric, 2) as gross_revenue,
	round(sum(discount_amount)::numeric, 2) as discount_amount,
	round(sum(refund_amount)::numeric, 2) as refund_amount,
	round(sum(net_revenue)::numeric, 2) as net_revenue,
	round(sum(paid_amount)::numeric, 2) as paid_amount,
	round((sum(net_revenue) - sum(paid_amount))::numeric, 2) as unpaid_amount,
	round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_order_value,
	round((sum(net_revenue) * 100.0 / nullif(sum(gross_revenue), 0))::numeric, 2) as net_revenue_pct,
	round((sum(paid_amount) * 100.0 / nullif(sum(net_revenue), 0))::numeric, 2) as paid_vs_net_pct,
	round((sum(refund_amount) * 100.0 / nullif(sum(gross_revenue), 0))::numeric, 2) as refund_rate_pct
from
	order_revenue_base
group by
	order_month
),
monthly_with_previous as (
select
	order_month,
	order_count,
	gross_revenue,
	discount_amount,
	refund_amount,
	net_revenue,
	paid_amount,
	unpaid_amount,
	avg_order_value,
	net_revenue_pct,
	paid_vs_net_pct,
	refund_rate_pct,
	lag(net_revenue) over (order by order_month) as previous_month_net_revenue
from
	monthly_base
),
monthly_growth as (
select
	order_month,
	order_count,
	gross_revenue,
	discount_amount,
	refund_amount,
	net_revenue,
	paid_amount,
	unpaid_amount,
	avg_order_value,
	net_revenue_pct,
	paid_vs_net_pct,
	refund_rate_pct,
	previous_month_net_revenue,
	round(((net_revenue - previous_month_net_revenue) * 100.0 / nullif(previous_month_net_revenue, 0))::numeric, 2) as mom_growth_pct
from
	monthly_with_previous
)
select
	order_month,
	order_count,
	gross_revenue,
	discount_amount,
	refund_amount,
	net_revenue,
	paid_amount,
	unpaid_amount,
	avg_order_value,
	net_revenue_pct,
	paid_vs_net_pct,
	refund_rate_pct,
	previous_month_net_revenue,
	mom_growth_pct,
	case
		when previous_month_net_revenue is null then 'First month'
		when mom_growth_pct > 0 then 'Growth'
		when mom_growth_pct < 0 then 'Decline'
		else 'No change'
	end as mom_growth_label
from
	monthly_growth
order by
	order_month;


-- ======================================================
-- Country revenue export
-- ======================================================

-- EXPORT: country_revenue


select
	coalesce(c.country, 'Unknown') as country,
	count(*) as order_count,
	round(sum(o.gross_revenue)::numeric, 2) as gross_revenue,
	round(sum(o.discount_amount)::numeric, 2) as discount_amount,
	round(sum(o.refund_amount)::numeric, 2) as refund_amount,
	round(sum(o.net_revenue)::numeric, 2) as net_revenue,
	round(sum(o.paid_amount)::numeric, 2) as paid_amount,
	round((sum(o.net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_order_value,
	round((sum(o.net_revenue) * 100.0 / nullif(sum(o.gross_revenue), 0))::numeric, 2) as net_revenue_pct,
	round((sum(o.paid_amount) * 100.0 / nullif(sum(o.net_revenue), 0))::numeric, 2) as paid_vs_net_pct,
	round((sum(o.net_revenue) * 100.0 / nullif(sum(sum(o.net_revenue)) over (), 0))::numeric, 2) as country_net_revenue_share_pct
from
	order_revenue_base o
left join clean_customers c on
	c.customer_id = o.customer_id
group by
	coalesce(c.country, 'Unknown')
order by
	net_revenue desc;


-- ======================================================
-- Category revenue export
-- ======================================================

-- EXPORT: category_revenue


with order_product_items as (
select
		order_id,
		product_id,
		sum(quantity) as quantity_sold,
		round(sum(item_gross_revenue)::numeric, 2) as gross_revenue
from
	valid_order_items
group by
	order_id,
	product_id),
category_base as (
select
		op.order_id,
		op.product_id,
		coalesce(p.category, 'Unknown') as category,
		op.quantity_sold,
		op.gross_revenue,
		coalesce(r.refund_amount, 0) as refund_amount
from
	order_product_items op
left join products p on
	p.product_id = op.product_id
left join refunds_per_order_product r on
	r.product_id = op.product_id
	and r.order_id = op.order_id),
category_metrics as (
select
		category,
		count(distinct product_id) as product_count,
		count(distinct order_id) as order_count,
		round(sum(gross_revenue)::numeric, 2) as gross_revenue,
		sum(quantity_sold) as quantity_sold,
		round(sum(refund_amount)::numeric, 2) as refund_amount,
		round((sum(gross_revenue) - sum(refund_amount))::numeric, 2) as net_revenue_after_refunds,
		round((sum(gross_revenue) / nullif(sum(quantity_sold), 0))::numeric, 2) as avg_unit_price
from
	category_base
group by
	category)
select
	category,
	product_count,
	order_count,
	gross_revenue,
	quantity_sold,
	refund_amount,
	net_revenue_after_refunds,
	avg_unit_price,
	round((net_revenue_after_refunds * 100.0 / nullif(sum(net_revenue_after_refunds) over (), 0))::numeric, 2) as category_net_revenue_share_pct
from
	category_metrics
order by
	net_revenue_after_refunds desc;


-- ======================================================
-- Product revenue export
-- ======================================================

-- EXPORT: product_revenue


with order_product_items as (
select
		order_id,
		product_id,
		sum(quantity) as quantity_sold,
		round(sum(item_gross_revenue)::numeric, 2) as gross_revenue
from
	valid_order_items
group by
	order_id,
	product_id)
select
	op.product_id,
	coalesce(p.product_name, 'Unknown product') as product_name,
	coalesce(p.category, 'Unknown') as category,
	coalesce(p.brand, 'Unknown') as brand,
	count(distinct op.order_id) as order_count,
	sum(op.quantity_sold) as quantity_sold,
	round(sum(op.gross_revenue)::numeric, 2) as gross_revenue,
	coalesce(round(sum(r.refund_amount)::numeric, 2), 0) as refund_amount,
	round((sum(op.gross_revenue) - coalesce(sum(r.refund_amount), 0))::numeric, 2) as net_revenue_after_refunds,
	round((sum(op.gross_revenue) / nullif(sum(op.quantity_sold), 0))::numeric, 2) as avg_unit_price
from
	order_product_items op
left join products p on
	p.product_id = op.product_id
left join refunds_per_order_product r on
	r.product_id = op.product_id
	and r.order_id = op.order_id
group by
	op.product_id,
	coalesce(p.product_name, 'Unknown product'),
	coalesce(p.category, 'Unknown'),
	coalesce(p.brand, 'Unknown')
order by
	net_revenue_after_refunds desc;


-- ======================================================
-- Payment collection risk export
-- ======================================================

-- EXPORT: payment_collection_risk


with month_base as (
select
		order_month,
		round(sum(net_revenue)::numeric, 2) as net_revenue,
		round(sum(paid_amount)::numeric, 2) as paid_amount,
		round((sum(net_revenue) - sum(paid_amount))::numeric, 2) as unpaid_amount,
		round((sum(paid_amount) * 100.0 / nullif(sum(net_revenue), 0))::numeric, 2) as paid_vs_net_pct
from
		order_revenue_base
group by
		order_month)
select
	order_month,
	net_revenue,
	paid_amount,
	unpaid_amount,
	paid_vs_net_pct,
	case
		when paid_vs_net_pct >= 95 then 'Low collection risk'
		when paid_vs_net_pct >= 85 then 'Medium collection risk'
		else 'High collection risk'
	end as collection_risk_label
from
	month_base
order by
	order_month;


-- ======================================================
-- Campaign performance export
-- ======================================================

-- EXPORT: campaign_performance


select
	campaign_name,
	channel,
	count(*) as contact_count,
	sum(opened) as opened_count,
	sum(clicked) as clicked_count,
	sum(converted) as converted_count,
	round((sum(opened) * 100.0 / nullif(count(*), 0))::numeric, 2) as open_rate_pct,
	round((sum(clicked) * 100.0 / nullif(count(*), 0))::numeric, 2) as click_rate_pct,
	round((sum(converted) * 100.0 / nullif(count(*), 0))::numeric, 2) as conversion_rate_pct,
	round(sum(revenue_after_contact)::numeric, 2) as revenue_after_contact,
	round((sum(revenue_after_contact) / nullif(sum(converted), 0))::numeric, 2) as avg_revenue_per_conversion
from
	campaign_contacts
group by
	campaign_name,
	channel
order by
	revenue_after_contact desc;