-- ======================================================
-- 01 DATA PROFILING
-- ======================================================


-- ======================================================
-- Basic table row counts
-- ======================================================


select 'customers' as table_name, count(*) as row_count from customers
union all
select 'products' as table_name, count(*) as row_count from products
union all
select 'orders' as table_name, count(*) as row_count from orders
union all
select 'order_items' as table_name, count(*) as row_count from order_items
union all
select 'order_discounts' as table_name, count(*) as row_count from order_discounts
union all
select 'payments' as table_name, count(*) as row_count from payments
union all
select 'returns' as table_name, count(*) as row_count from returns
union all
select 'campaign_contacts' as table_name, count(*) as row_count from campaign_contacts
order by table_name;


-- ======================================================
-- Orders by status
-- ======================================================


select
	status,
	count(*) as order_count,
	round((count(*) * 100.0 / nullif(sum(count(*)) over (), 0))::numeric, 2) as order_share_pct
from
	orders
group by
	status
order by
	order_count desc;


-- ======================================================
-- Orders by channel
-- ======================================================


select
	channel,
	count(*) as order_count,
	round((count(*) * 100.0 / nullif(sum(count(*)) over (), 0))::numeric, 2) as order_share_pct
from
	orders
group by
	channel
order by
	order_count desc;


-- ======================================================
-- Orders data range
-- ======================================================


select
	min(order_date) as first_order_date,
	max(order_date) as last_order_date
from
	orders;


-- ======================================================
-- Payments by status
-- ======================================================


select
	payment_status,
	count(*) as payment_count,
	round(sum(amount_paid)::numeric, 2) as total_amount_paid
from
	payments
group by
	payment_status
order by
	payment_count desc;


-- ======================================================
-- Payments by method
-- ======================================================


select
	payment_method,
	count(*) as payment_count,
	round(sum(amount_paid)::numeric, 2) as total_amount_paid
from
	payments
group by
	payment_method
order by
	payment_count desc;


-- ======================================================
-- Products by category
-- ======================================================


select
	category,
	count(*) as product_count,
	round(avg(base_price)::numeric, 2) as avg_base_price,
	min(base_price) as min_base_price,
	max(base_price) as max_base_price
from
	products
group by
	category
order by
	product_count desc;


-- ======================================================
-- Products sample
-- ======================================================


select
	product_id,
	product_name,
	category,
	brand,
	is_active,
	base_price
from
	products
order by
	product_id
limit 30;


-- ======================================================
-- Customers by country
-- ======================================================


select
	coalesce(country, 'Unknown') as country,
	count(*) as customer_count,
	round((count(*) * 100.0 / nullif(sum(count(*)) over (), 0))::numeric, 2) as customer_share_pct
from
	customers
group by
	coalesce(country, 'Unknown')
order by
	customer_count desc;


-- ======================================================
-- Customers by status
-- ======================================================


select
	customer_status,
	count(*) as customer_count,
	round((count(*) * 100.0 / nullif(sum(count(*)) over (), 0))::numeric, 2) as customer_share_pct
from
	customers
group by
	customer_status
order by
	customer_count desc;


-- ======================================================
-- Signup date range
-- ======================================================


select
	min(signup_date) as first_signup_date,
	max(signup_date) as last_signup_date
from
	customers;


-- ======================================================
-- Campaigns by name 
-- ======================================================


select
	campaign_name,
	count(*) as contact_count,
	round((count(*) * 100.0 / nullif(sum(count(*)) over (), 0))::numeric, 2) as contact_share_pct
from
	campaign_contacts
group by
	campaign_name
order by
	contact_count desc;


-- ======================================================
-- Contacts by channel
-- ======================================================


select
	channel,
	count(*) as contact_count,
	round((count(*) * 100.0 / nullif(sum(count(*)) over (), 0))::numeric, 2) as contact_share_pct
from
	campaign_contacts
group by
	channel
order by
	contact_count desc;


-- ======================================================
-- Campaign performance overview
-- ======================================================


select
	campaign_name,
	count(*) as contact_count,
	sum(case when opened = 1 then 1 else 0 end) as opened_count,
	sum(case when clicked = 1 then 1 else 0 end) as clicked_count,
	sum(case when converted = 1 then 1 else 0 end) as converted_count,
	round((sum(case when opened = 1 then 1 else 0 end) * 100.0 / nullif(count(*), 0))::numeric, 2) as open_rate_pct,
	round((sum(case when clicked = 1 then 1 else 0 end) * 100.0 / nullif(count(*), 0))::numeric, 2) as click_rate_pct,
	round((sum(case when converted = 1 then 1 else 0 end) * 100.0 / nullif(count(*), 0))::numeric, 2) as conversion_rate_pct,
	round(sum(revenue_after_contact)::numeric, 2) as revenue_after_contact
from
	campaign_contacts
group by
	campaign_name
order by
	contact_count desc;


-- ======================================================
-- Returns by reason
-- ======================================================


select
	return_reason,
	count(*) as return_count,
	round((count(*) * 100.0 / nullif(sum(count(*)) over (), 0))::numeric, 2) as return_share_pct,
	round((sum(refund_amount)::numeric), 2) as total_refund_amount
from
	returns
group by
	return_reason
order by
	return_count desc;


-- ======================================================
-- Returns date range
-- ======================================================


select
	min(return_date) as first_return_date,
	max(return_date) as last_return_date
from
	returns;


-- ======================================================
-- Return summary
-- ======================================================


select
	count(*) as return_count,
	count(distinct order_id) as orders_with_returns,
	count(distinct product_id) as products_with_returns,
	sum(quantity_returned) as total_quantity_returned,
	round((sum(refund_amount)::numeric), 2) as total_refund_amount
from
	returns;