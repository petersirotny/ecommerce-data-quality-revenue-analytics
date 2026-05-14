-- ======================================================
-- 07 PRODUCT AND CATEGORY ANALYSIS
-- ======================================================


-- ======================================================
-- Product revenue summary
-- ======================================================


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
-- Category revenue summary
-- ======================================================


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
-- Top products per category
-- ======================================================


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
product_summary as (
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
	coalesce(p.brand, 'Unknown')),
ranked as (
select
	category,
	product_id,
	product_name,
	brand,
	quantity_sold,
	gross_revenue,
	refund_amount,
	net_revenue_after_refunds,
	rank() over (partition by category
order by
	net_revenue_after_refunds desc) as product_rank
from
	product_summary)
select
	*
from
	ranked
where
	product_rank <= 3
order by
	category,
	product_rank;


-- ======================================================
-- Category return/refund rate
-- ======================================================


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
		coalesce(r.refund_amount, 0) as refund_amount,
		coalesce(r.quantity_returned, 0) as quantity_returned
from
	order_product_items op
left join products p on
	p.product_id = op.product_id
left join refunds_per_order_product r on
	r.product_id = op.product_id
	and r.order_id = op.order_id)
select
		category,
		round(sum(gross_revenue)::numeric, 2) as gross_revenue,
		round(sum(refund_amount)::numeric, 2) as refund_amount,
		round((sum(gross_revenue) - sum(refund_amount))::numeric, 2) as net_revenue_after_refunds,
		round((sum(refund_amount) * 100.0 / nullif(sum(gross_revenue), 0))::numeric, 2) as refund_rate_pct,
		sum(quantity_sold) as quantity_sold,
		sum(quantity_returned) as quantity_returned,
		round((sum(quantity_returned) * 100.0 / nullif(sum(quantity_sold), 0))::numeric, 2) as quantity_return_rate_pct
from
	category_base
group by
	category
order by
	refund_rate_pct desc;


-- ======================================================
-- Brand revenue summary
-- ======================================================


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
		coalesce(p.brand, 'Unknown') as brand,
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
brand_category_metrics as (
select
		brand,
		category,
		count(distinct product_id) as product_count,
		count(distinct order_id) as order_count,
		sum(quantity_sold) as quantity_sold,		
		round(sum(gross_revenue)::numeric, 2) as gross_revenue,
		round(sum(refund_amount)::numeric, 2) as refund_amount,
		round((sum(gross_revenue) - sum(refund_amount))::numeric, 2) as net_revenue_after_refunds,
		round((sum(refund_amount) * 100.0 / nullif(sum(gross_revenue), 0))::numeric, 2) as refund_rate_pct
from
	category_base
group by
	brand,
	category)
select
	*,
	rank() over (partition by category
order by
	net_revenue_after_refunds desc) as brand_rank_in_category
from
	brand_category_metrics
order by
	category,
	brand_rank_in_category;


-- ======================================================
-- Product quality / refund risk
-- ======================================================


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
product_summary as (
select
	op.product_id,
	coalesce(p.product_name, 'Unknown product') as product_name,
	coalesce(p.category, 'Unknown') as category,
	coalesce(p.brand, 'Unknown') as brand,
	count(distinct op.order_id) as order_count,
	sum(op.quantity_sold) as quantity_sold,
	round(sum(op.gross_revenue)::numeric, 2) as gross_revenue,
	coalesce(round(sum(r.refund_amount)::numeric, 2), 0) as refund_amount,
	coalesce(sum(r.quantity_returned), 0) as quantity_returned,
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
	coalesce(p.brand, 'Unknown')),
refund_risk_base as(
	select
		product_id,
		product_name,
		category,
		brand,
		quantity_sold,
		quantity_returned,
		gross_revenue,
		refund_amount,
		round((refund_amount * 100.0 / nullif(gross_revenue, 0))::numeric, 2) as refund_rate_pct,
		round((quantity_returned * 100.0 / nullif(quantity_sold, 0))::numeric, 2) as quantity_return_rate_pct
	from product_summary)
select
	product_id,
	product_name,
	category,
	brand,
	quantity_sold,
	quantity_returned,
	gross_revenue,
	refund_amount,
	refund_rate_pct,
	quantity_return_rate_pct,
	case
		when refund_rate_pct >= 15 then 'High refund risk'
		when refund_rate_pct >= 7 then 'Medium refund risk'
		else 'Low refund risk'
	end as refund_risk_label
from
	refund_risk_base
order by
	refund_rate_pct desc,
	refund_amount desc;
	

-- ======================================================
-- Monthly category net revenue trend
-- ======================================================



with order_product_items as (
select
		order_month,
		order_id,
		product_id,
		sum(quantity) as quantity_sold,
		round(sum(item_gross_revenue)::numeric, 2) as gross_revenue
from
	valid_order_items
group by
	order_month,
	order_id,
	product_id),
product_summary as (
select
	op.order_month,
	op.product_id,
	coalesce(p.product_name, 'Unknown product') as product_name,
	coalesce(p.category, 'Unknown') as category,
	coalesce(p.brand, 'Unknown') as brand,
	count(distinct op.order_id) as order_count,
	sum(op.quantity_sold) as quantity_sold,
	round(sum(op.gross_revenue)::numeric, 2) as gross_revenue,
	coalesce(round(sum(r.refund_amount)::numeric, 2), 0) as refund_amount,
	coalesce(sum(r.quantity_returned), 0) as quantity_returned,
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
	op.order_month,
	op.product_id,
	coalesce(p.product_name, 'Unknown product'),
	coalesce(p.category, 'Unknown'),
	coalesce(p.brand, 'Unknown'))
select
	order_month,
	category,
	round(sum(gross_revenue)::numeric, 2) as gross_revenue,
	round(sum(refund_amount)::numeric, 2) as refund_amount,
	round(sum(net_revenue_after_refunds)::numeric, 2) as net_revenue_after_refunds,
	round((sum(net_revenue_after_refunds) * 100.0 / nullif(sum(sum(net_revenue_after_refunds)) over (partition by order_month), 0))::numeric, 2) as category_month_share_pct
from
	product_summary
group by
	order_month,
	category
order by
	order_month,
	category_month_share_pct desc;
	

-- ======================================================
-- Top category per month
-- ======================================================



with order_product_items as (
select
		order_month,
		order_id,
		product_id,
		sum(quantity) as quantity_sold,
		round(sum(item_gross_revenue)::numeric, 2) as gross_revenue
from
	valid_order_items
group by
	order_month,
	order_id,
	product_id),
product_summary as (
select
	op.order_month,
	op.product_id,
	coalesce(p.product_name, 'Unknown product') as product_name,
	coalesce(p.category, 'Unknown') as category,
	coalesce(p.brand, 'Unknown') as brand,
	count(distinct op.order_id) as order_count,
	sum(op.quantity_sold) as quantity_sold,
	round(sum(op.gross_revenue)::numeric, 2) as gross_revenue,
	coalesce(round(sum(r.refund_amount)::numeric, 2), 0) as refund_amount,
	coalesce(sum(r.quantity_returned), 0) as quantity_returned,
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
	op.order_month,
	op.product_id,
	coalesce(p.product_name, 'Unknown product'),
	coalesce(p.category, 'Unknown'),
	coalesce(p.brand, 'Unknown')),
ranked as (
select
		order_month,
		category,
		round(sum(net_revenue_after_refunds)::numeric, 2) as net_revenue_after_refunds,
		round((sum(net_revenue_after_refunds) * 100.0 / nullif(sum(sum(net_revenue_after_refunds)) over (partition by order_month), 0))::numeric, 2) as category_month_share_pct,
		rank() over (partition by order_month
order by
	sum(net_revenue_after_refunds) desc) as category_rank
from
	product_summary
group by
	order_month,
	category)
select
	order_month,
	category,
	net_revenue_after_refunds,
	category_month_share_pct,
	category_rank
from
	ranked
where
	category_rank = 1
order by
	order_month;
	
