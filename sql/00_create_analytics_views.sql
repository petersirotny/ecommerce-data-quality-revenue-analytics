-- ======================================================
-- 00 CREATE ANALYTICS VIEWS
-- ======================================================


-- ======================================================
-- Drop existing analytics views
-- ======================================================


drop view if exists order_revenue_base;
drop view if exists payments_per_order;
drop view if exists refunds_per_order_product;
drop view if exists refunds_per_order;
drop view if exists discounts_per_order;
drop view if exists valid_order_items;
drop view if exists clean_customers;


-- ======================================================
-- Clean customers
-- ======================================================


create or replace
view clean_customers as
with ranked_customers as (
select
			id,
			customer_id,
			customer_name,
			email,
			country,
			signup_date,
			customer_status,
			row_number() over (partition by customer_id
order by
	id) as rn
from
	customers)
select
		id,
		customer_id,
		customer_name,
		email,
		country,
		signup_date,
		customer_status
from
	ranked_customers
where
	rn = 1;


-- ======================================================
-- Valid order items
-- ======================================================


create or replace
view valid_order_items as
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
-- Discounts per order
-- ======================================================


create or replace
view discounts_per_order as 
select
	order_id,
	round(sum(discount_amount)::numeric, 2) as discount_amount,
	count(*) as discount_count
from
	order_discounts
group by
	order_id;


-- ======================================================
-- Refunds per order
-- ======================================================

create or replace 
view refunds_per_order as
select 
    order_id,
    round(sum(refund_amount)::numeric, 2) as refund_amount,
    sum(quantity_returned) as quantity_returned,
    count(*) as return_count
from
    returns
group by
    order_id;    

-- ======================================================
-- Refunds per order product
-- ======================================================


create or replace
view refunds_per_order_product as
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
	product_id;


-- ======================================================
-- Payments per order
-- ======================================================


create or replace
view payments_per_order as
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
	order_id;


-- ======================================================
-- Order revenue base
-- ======================================================


create or replace
view order_revenue_base as
with gross_orders as (
select
		order_id,
		customer_id,
		order_date,
		order_month,
		round(sum(item_gross_revenue)::numeric, 2) as gross_revenue,
		count(*) as item_count,
		sum(quantity) as total_quantity
from
	valid_order_items
group by
	order_id,
	customer_id,
	order_date,
	order_month)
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
	p.order_id = g.order_id;