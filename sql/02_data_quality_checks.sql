-- ======================================================
-- 02 DATA QUALITY CHECKS
-- ======================================================


-- ======================================================
-- Customer relationship checks
-- ======================================================


with missing_customers as (
select
		count(*) as issue_count
from
	orders
where
	customer_id is null),
unknown_customers as (
select
		count(*) as issue_count
from
	orders o
left join customers c on
	c.customer_id = o.customer_id
where
	o.customer_id is not null
	and c.customer_id is null)
select
	'missing_customer_id' as issue_type,
	issue_count
from
	missing_customers
union all
select
	'unknown_customer_id' as issue_type,
	issue_count
from
	unknown_customers;


-- ======================================================
-- Product relationship checks
-- ======================================================


select
	'unknown_product_id' as issue_type,
	count(*) as issue_count,
	coalesce(round((sum(oi.quantity * oi.unit_price)::numeric), 2), 0) as potential_revenue
from
	order_items oi
left join products p on
	p.product_id = oi.product_id
where
	oi.product_id is not null
	and p.product_id is null;


-- ======================================================
-- Orders without items
-- ======================================================


select
	'orders_without_items' as issue_type,
	count(*) as issue_count
from
	orders o
left join order_items oi on
	oi.order_id = o.order_id
where
	oi.order_id is null;


-- ======================================================
-- Invalid order item values
-- ======================================================


with invalid_quantity as (
select
		count(*) as issue_count
from
	order_items
where
	quantity <= 0),
invalid_unit_price as (
select
		count(*) as issue_count
from
	order_items
where
	unit_price <= 0)
select
	'invalid_quantity' as issue_type,
	issue_count
from
	invalid_quantity
union all
select
	'invalid_unit_price' as issue_type,
	issue_count
from
	invalid_unit_price;


-- ======================================================
-- Duplicate customer IDs
-- ======================================================


with duplicate_customers as (
select
		customer_id
from
	customers
group by
	customer_id
having
	count(*) > 1)
select
	'duplicate_customer_id' as issue_type,
	count(*) as issue_count
from
	duplicate_customers;


-- ======================================================
-- Test orders
-- ======================================================


select
	'test_orders' as issue_type,
	count(distinct o.order_id) as issue_count,
	coalesce(round(sum(oi.quantity * oi.unit_price)::numeric, 2), 0) as potential_revenue
from
	orders o
left join order_items oi on
	oi.order_id = o.order_id
where
	o.is_test_order = 1;


-- ======================================================
-- Invalid order items with revenue impact
-- ======================================================


select
	'invalid_order_items' as issue_type,
	count(*) as issue_count,
	round(sum(quantity * unit_price)::numeric, 2) as potential_revenue
from
	order_items
where
	quantity <= 0
	or unit_price <= 0;


-- ======================================================
-- Join inflation check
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
	and oi.unit_price > 0)
select
	'gross_revenue' as metric,
	b.gross_revenue as before_customer_join,
	a.gross_revenue as after_dirty_customer_join,
	a.gross_revenue - b.gross_revenue as difference,
	round(((a.gross_revenue - b.gross_revenue) * 100.0 / nullif(b.gross_revenue, 0))::numeric, 2) as difference_pct
from
	before_customer_join b
cross join after_dirty_customer_join a;