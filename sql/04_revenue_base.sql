-- ======================================================
-- 04 REVENUE BASE
-- ======================================================


-- ======================================================
-- Valid order items base
-- ======================================================


select
	oi.order_item_id,
	oi.order_id,
	o.customer_id,
	o.order_date::date as order_date,
	date_trunc('month', o.order_date)::date as order_month,
	oi.product_id,
	oi.quantity,
	oi.unit_price,
	round((oi.quantity * oi.unit_price)::numeric, 2) as item_gross_revenue
from
	order_items oi
join orders o on
	o.order_id = oi.order_id
where
	o.status = 'completed'
	and o.is_test_order = 0
	and oi.quantity > 0
	and oi.unit_price > 0;


-- ======================================================
-- Order-level gross revenue base
-- ======================================================


select
	o.order_id,
	o.customer_id,
	o.order_date::date as order_date,
	date_trunc('month', o.order_date)::date as order_month,
	round(sum(oi.quantity * oi.unit_price)::numeric, 2) as gross_revenue,
	count(*) as item_count
from
	order_items oi
join orders o on
	o.order_id = oi.order_id
where
	o.status = 'completed'
	and o.is_test_order = 0
	and oi.quantity > 0
	and oi.unit_price > 0
group by
	o.order_id,
	o.customer_id,
	o.order_date::date,
	date_trunc('month', o.order_date)::date
order by
	order_id;


-- ======================================================
-- Discounts per order
-- ======================================================


select
	order_id,
	round(sum(discount_amount)::numeric, 2) as discount_amount,
	count(*) as discount_count
from
	order_discounts
group by
	order_id
order by
	order_id;


-- ======================================================
-- Refunds per order/product
-- ======================================================


select
	order_id,
	product_id,
	round(sum(refund_amount)::numeric, 2) as refund_amount,
	sum(quantity_returned) as quantity_returned,
	count(*) as return_count
from
	returns
group by
	order_id,
	product_id
order by
	order_id;


-- ======================================================
-- Payments per order
-- ======================================================   


select
	order_id,
	round(sum(case when payment_status = 'paid' then amount_paid else 0 end)::numeric, 2) as paid_amount,
	round(sum(case when payment_status = 'refunded' then amount_paid else 0 end)::numeric, 2) as refunded_payment_amount,
	round(sum(case when payment_status = 'pending' then amount_paid else 0 end)::numeric, 2) as pending_amount,
	round(sum(case when payment_status = 'failed' then amount_paid else 0 end)::numeric, 2) as failed_amount,
	count(*) as payment_count
from
	payments
group by
	order_id
order by
	order_id;
    

-- ======================================================
-- Order revenue base
-- ======================================================   


with gross_orders as (
select
		o.order_id,
		o.customer_id,
		o.order_date::date as order_date,
		date_trunc('month', o.order_date)::date as order_month,
		round(sum(oi.quantity * oi.unit_price)::numeric, 2) as gross_revenue,
		count(*) as item_count,
		sum(oi.quantity) as total_quantity
from
	order_items oi
join orders o on
	o.order_id = oi.order_id
where
	o.status = 'completed'
	and o.is_test_order = 0
	and oi.quantity > 0
	and oi.unit_price > 0
group by
	o.order_id,
	o.customer_id,
	o.order_date::date,
	date_trunc('month', o.order_date)::date),
discounts_per_order as (
select
		order_id,
		round(sum(discount_amount)::numeric, 2) as discount_amount
from
	order_discounts
group by
	order_id),
refunds_per_order as (
select
		order_id,
		round(sum(refund_amount)::numeric, 2) as refund_amount
from
	returns
group by
	order_id),
payments_per_order as (
select
		order_id,
		round(sum(case when payment_status = 'paid' then amount_paid else 0 end)::numeric, 2) as paid_amount
from
	payments
group by
	order_id)
select
	g.order_id,
	g.customer_id,
	g.order_date,
	g.order_month,
	g.gross_revenue,
	coalesce(d.discount_amount, 0) as discount_amount,
	coalesce(r.refund_amount, 0) as refund_amount,
	round((g.gross_revenue - coalesce(d.discount_amount, 0) - coalesce(r.refund_amount, 0))::numeric, 2) as net_revenue,
	coalesce(p.paid_amount, 0) as paid_amount,
	g.item_count,
	g.total_quantity
from
	gross_orders g
left join discounts_per_order d on
	d.order_id = g.order_id
left join refunds_per_order r on
	r.order_id = g.order_id
left join payments_per_order p on
	p.order_id = g.order_id
order by
	order_id;
	

-- ======================================================
-- Revenue base summary
-- ======================================================


with gross_orders as (
select
		o.order_id,
		o.customer_id,
		o.order_date::date as order_date,
		date_trunc('month', o.order_date)::date as order_month,
		round(sum(oi.quantity * oi.unit_price)::numeric, 2) as gross_revenue,
		count(*) as item_count,
		sum(oi.quantity) as total_quantity
from
	order_items oi
join orders o on
	o.order_id = oi.order_id
where
	o.status = 'completed'
	and o.is_test_order = 0
	and oi.quantity > 0
	and oi.unit_price > 0
group by
	o.order_id,
	o.customer_id,
	o.order_date::date,
	date_trunc('month', o.order_date)::date),
discounts_per_order as (
select
		order_id,
		round(sum(discount_amount)::numeric, 2) as discount_amount
from
	order_discounts
group by
	order_id),
refunds_per_order as (
select
		order_id,
		round(sum(refund_amount)::numeric, 2) as refund_amount
from
	returns
group by
	order_id),
payments_per_order as (
select
		order_id,
		round(sum(case when payment_status = 'paid' then amount_paid else 0 end)::numeric, 2) as paid_amount
from
	payments
group by
	order_id),
order_revenue_base as (
select
		g.order_id,
		g.customer_id,
		g.order_date,
		g.order_month,
		g.gross_revenue,
		coalesce(d.discount_amount, 0) as discount_amount,
		coalesce(r.refund_amount, 0) as refund_amount,
		round((g.gross_revenue - coalesce(d.discount_amount, 0) - coalesce(r.refund_amount, 0))::numeric, 2) as net_revenue,
		coalesce(p.paid_amount, 0) as paid_amount,
		g.item_count,
		g.total_quantity
from
		gross_orders g
left join discounts_per_order d on
		d.order_id = g.order_id
left join refunds_per_order r on
		r.order_id = g.order_id
left join payments_per_order p on
		p.order_id = g.order_id)
select
	count(*) as order_count,
	round(sum(gross_revenue)::numeric, 2) as gross_revenue,
	round(sum(discount_amount)::numeric, 2) as discount_amount,
	round(sum(refund_amount)::numeric, 2) as refund_amount,
	round(sum(net_revenue)::numeric, 2) as net_revenue,
	round(sum(paid_amount)::numeric, 2) as paid_amount,
	sum(total_quantity) as total_quantity,
	round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_order_value,
	round((sum(net_revenue) * 100.0 / nullif(sum(gross_revenue), 0))::numeric, 2) as net_revenue_pct,
	round((sum(paid_amount) * 100.0 / nullif(sum(net_revenue), 0))::numeric, 2) as paid_vs_net_pct
from
	order_revenue_base;