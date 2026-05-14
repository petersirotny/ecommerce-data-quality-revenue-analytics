-- ======================================================
-- 03 CLEAN CUSTOMERS JOIN VALIDATION
-- ======================================================


-- ======================================================
-- Clean customers
-- ======================================================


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
-- Validate clean customer join
-- ======================================================


with before_customer_join as (
select
		round(sum(oi.quantity * oi.unit_price)::numeric, 2) as gross_revenue
from
	order_items oi
join orders o on
	o.order_id = oi.order_id
where
	o.status = 'completed'
	and o.is_test_order = 0
	and oi.quantity > 0
	and oi.unit_price > 0),
after_dirty_customer_join as (
select
		round(sum(oi.quantity * oi.unit_price)::numeric, 2) as gross_revenue
from
	order_items oi
join orders o on
	o.order_id = oi.order_id
left join customers c on
	c.customer_id = o.customer_id
where
	o.status = 'completed'
	and o.is_test_order = 0
	and oi.quantity > 0
	and oi.unit_price > 0),
ranked_customers as (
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
	customers),
clean_customers as (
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
		rn = 1),
after_clean_customer_join as (
select
		round(sum(oi.quantity * oi.unit_price)::numeric, 2) as gross_revenue
from
	order_items oi
join orders o on
	o.order_id = oi.order_id
left join clean_customers c on
	c.customer_id = o.customer_id
where
	o.status = 'completed'
	and o.is_test_order = 0
	and oi.quantity > 0
	and oi.unit_price > 0)
select
	'gross_revenue' as metric,
	b.gross_revenue as before_customer_join,
	ad.gross_revenue as after_dirty_customer_join,
	ac.gross_revenue as after_clean_customer_join,
	ad.gross_revenue - b.gross_revenue as dirty_difference,
	ac.gross_revenue - b.gross_revenue as clean_difference
from
	before_customer_join b
cross join after_dirty_customer_join ad
cross join after_clean_customer_join ac;
