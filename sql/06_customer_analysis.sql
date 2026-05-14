-- ======================================================
-- 06 CUSTOMER ANALYSIS
-- ======================================================


-- ======================================================
-- Customer revenue summary
-- ======================================================


select
	o.customer_id,
	coalesce(c.customer_name, 'Unknown Customer') as customer_name,
	coalesce(c.country, 'Unknown') as country,
	coalesce(c.customer_status, 'Unknown') as customer_status,
	min(o.order_date) as first_order_date,
	max(o.order_date) as last_order_date,
	count(*) as order_count,
	round(sum(gross_revenue)::numeric, 2) as gross_revenue,
	round(sum(discount_amount)::numeric, 2) as discount_amount,
	round(sum(refund_amount)::numeric, 2) as refund_amount,
	round(sum(net_revenue)::numeric, 2) as net_revenue,
	round(sum(paid_amount)::numeric, 2) as paid_amount,
	round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_order_value
from
	order_revenue_base o
left join clean_customers c on
	c.customer_id = o.customer_id
group by
	o.customer_id,
	coalesce(c.customer_name, 'Unknown Customer'),
	coalesce(c.country, 'Unknown'),
	coalesce(c.customer_status, 'Unknown')
order by
	customer_id;


-- ======================================================
-- Customer segmentation
-- ======================================================


with customer_metrics as (
select
		o.customer_id,
		coalesce(c.customer_name, 'Unknown Customer') as customer_name,
		coalesce(c.country, 'Unknown') as country,
		coalesce(c.customer_status, 'Unknown') as customer_status,
		min(o.order_date) as first_order_date,
		max(o.order_date) as last_order_date,
		count(*) as order_count,
		round(sum(gross_revenue)::numeric, 2) as gross_revenue,
		round(sum(discount_amount)::numeric, 2) as discount_amount,
		round(sum(refund_amount)::numeric, 2) as refund_amount,
		round(sum(net_revenue)::numeric, 2) as net_revenue,
		round(sum(paid_amount)::numeric, 2) as paid_amount,
		round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_order_value
from
		order_revenue_base o
left join clean_customers c on
		c.customer_id = o.customer_id
group by
		o.customer_id,
		coalesce(c.customer_name, 'Unknown Customer'),
		coalesce(c.country, 'Unknown'),
		coalesce(c.customer_status, 'Unknown'))
select
	customer_id,
	customer_name,
	country,
	customer_status,
	order_count,
	net_revenue,
	avg_order_value,
	case
		when net_revenue < 10000 then 'Standard'
		when net_revenue < 25000 then 'High Value'
		else 'VIP'
	end as customer_segment
from
	customer_metrics
order by
	customer_id;


-- ======================================================
-- Customer segmentation
-- ======================================================


with customer_metrics as (
select
		o.customer_id,
		coalesce(c.customer_name, 'Unknown Customer') as customer_name,
		coalesce(c.country, 'Unknown') as country,
		coalesce(c.customer_status, 'Unknown') as customer_status,
		min(o.order_date) as first_order_date,
		max(o.order_date) as last_order_date,
		count(*) as order_count,
		round(sum(gross_revenue)::numeric, 2) as gross_revenue,
		round(sum(discount_amount)::numeric, 2) as discount_amount,
		round(sum(refund_amount)::numeric, 2) as refund_amount,
		round(sum(net_revenue)::numeric, 2) as net_revenue,
		round(sum(paid_amount)::numeric, 2) as paid_amount,
		round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_order_value
from
		order_revenue_base o
left join clean_customers c on
		c.customer_id = o.customer_id
group by
		o.customer_id,
		coalesce(c.customer_name, 'Unknown Customer'),
		coalesce(c.country, 'Unknown'),
		coalesce(c.customer_status, 'Unknown')),
segments as (
select
		customer_id,
		customer_name,
		country,
		customer_status,
		order_count,
		net_revenue,
		avg_order_value,
		case
		when net_revenue < 10000 then 'Standard'
		when net_revenue < 25000 then 'High Value'
		else 'VIP'
	end as customer_segment
from
		customer_metrics)
select
	customer_segment,
	count(*) as customer_count,
	sum(order_count) as order_count,
	round(sum(net_revenue)::numeric, 2) as net_revenue,
	round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_customer_revenue,
	round((sum(net_revenue) / nullif(sum(order_count), 0))::numeric, 2) as avg_order_value,
	round((sum(net_revenue) * 100.0 / nullif(sum(sum(net_revenue)) over (), 0))::numeric, 2) as segment_revenue_share_pct
from
	segments
group by
	customer_segment
order by
	net_revenue desc;


-- ======================================================
-- Top customers by net revenue
-- ======================================================


with customer_metrics as (
select
		o.customer_id,
		coalesce(c.customer_name, 'Unknown Customer') as customer_name,
		coalesce(c.country, 'Unknown') as country,
		coalesce(c.customer_status, 'Unknown') as customer_status,
		min(o.order_date) as first_order_date,
		max(o.order_date) as last_order_date,
		count(*) as order_count,
		round(sum(gross_revenue)::numeric, 2) as gross_revenue,
		round(sum(discount_amount)::numeric, 2) as discount_amount,
		round(sum(refund_amount)::numeric, 2) as refund_amount,
		round(sum(net_revenue)::numeric, 2) as net_revenue,
		round(sum(paid_amount)::numeric, 2) as paid_amount,
		round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_order_value
from
		order_revenue_base o
left join clean_customers c on
		c.customer_id = o.customer_id
group by
		o.customer_id,
		coalesce(c.customer_name, 'Unknown Customer'),
		coalesce(c.country, 'Unknown'),
		coalesce(c.customer_status, 'Unknown')),
segments as (
select
		customer_id,
		customer_name,
		country,
		customer_status,
		order_count,
		net_revenue,
		avg_order_value,
		case
		when net_revenue < 10000 then 'Standard'
		when net_revenue < 25000 then 'High Value'
		else 'VIP'
	end as customer_segment
from
		customer_metrics)
select
	customer_id,
	customer_name,
	country,
	customer_segment,
	order_count,
	net_revenue,
	avg_order_value,
	rank() over (
order by
	net_revenue desc) as customer_rank
from
	segments
where
	customer_id is not null
order by
	customer_rank;


-- ======================================================
-- Unknown customer revenue impact
-- ======================================================


with customer_quality_base as (
select
		case
			when o.customer_id is null then 'Missing customer_id'
		when c.customer_id is null then 'Unknown customer_id'
		else 'Known customer'
	end as customer_quality_bucket,
		o.order_id,
		o.net_revenue
from
	order_revenue_base o
left join clean_customers c on
	c.customer_id = o.customer_id),
bucket_summary as (
select
		customer_quality_bucket,
		count(*) as order_count,
		round(sum(net_revenue)::numeric, 2) as net_revenue
from
	customer_quality_base
group by
	customer_quality_bucket)
select
	customer_quality_bucket,
	order_count,
	net_revenue,
	round((net_revenue * 100.0 / nullif(sum(net_revenue) over (), 0))::numeric, 2) as net_revenue_share_pct
from
	bucket_summary
order by
	net_revenue desc;


-- ======================================================
-- New vs returning customer revenue by month
-- ======================================================


with revenue_per_customer as (
select
		customer_id,
		order_month,
		round(sum(net_revenue)::numeric, 2) as net_revenue
from
	order_revenue_base
where
	customer_id is not null
group by
	customer_id,
	order_month),
first_orders as (
select
		customer_id,
		min(order_month) as first_order_month
from
	revenue_per_customer
group by
	customer_id),
new_vs_return as (
select
		r.order_month,
		round(sum(case when r.order_month = f.first_order_month then r.net_revenue else 0 end)::numeric, 2) as new_customer_revenue,
		round(sum(case when r.order_month > f.first_order_month then r.net_revenue else 0 end)::numeric, 2) as returning_customer_revenue,
		round(sum(net_revenue)::numeric, 2) as total_net_revenue
from
	revenue_per_customer r
join first_orders f on
	f.customer_id = r.customer_id
group by
	r.order_month)
select
	order_month,
	new_customer_revenue,
	returning_customer_revenue,
	total_net_revenue,
	round((new_customer_revenue * 100.0 / nullif(total_net_revenue, 0))::numeric, 2) as new_customer_revenue_pct,
	round((returning_customer_revenue * 100.0 / nullif(total_net_revenue, 0))::numeric, 2) as returning_customer_revenue_pct
from
	new_vs_return
order by
	order_month;
	
		
-- ======================================================
-- Repeat customer summary
-- ======================================================


with customer_metrics as (
select
		customer_id,
		count(*) as order_count,
		round(sum(net_revenue)::numeric, 2) as net_revenue
from
	order_revenue_base
where
	customer_id is not null
group by
	customer_id),
customer_types as (
select
		case
			when order_count = 1 then 'One-time customer'
		when order_count > 1 then 'Repeat customer'
	end as customer_type,
		net_revenue
from
	customer_metrics)
select
	customer_type,
	count(*) as customer_count,
	round(sum(net_revenue)::numeric, 2) as net_revenue,
	round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_customer_revenue,
	round((sum(net_revenue) * 100.0 / nullif(sum(sum(net_revenue)) over (), 0))::numeric, 2) as revenue_share_pct
from
	customer_types
group by
	customer_type
order by
	net_revenue desc;


-- ======================================================
-- Inactive customer revenue risk
-- ======================================================


with customer_summary as (
select
		o.customer_id,
		coalesce(c.customer_name, 'Unknown customer') as customer_name,
		coalesce(c.country, 'Unknown') as country,
		max(o.order_date) as last_order_date,
		(
	select
		max(order_date)
	from
		order_revenue_base) - max(o.order_date) as days_since_last_order,
		count(*) as order_count,
		round(sum(net_revenue)::numeric, 2) as net_revenue
from
	order_revenue_base o
left join clean_customers c on
	c.customer_id = o.customer_id
where
	o.customer_id is not null
group by
	o.customer_id,
	c.customer_name,
	c.country)
select
	customer_id,
	customer_name,
	country,
	last_order_date,
	days_since_last_order,
	order_count,
	net_revenue,
	case
		when days_since_last_order <= 90 then 'Active'
		when days_since_last_order <= 180 then 'At risk'
		else 'Inactive'
	end as risk_segment
from
	customer_summary
order by
	customer_id;
	

-- ======================================================
-- Inactive customer risk summary
-- ======================================================


with customer_summary as (
select
		o.customer_id,
		coalesce(c.customer_name, 'Unknown customer') as customer_name,
		coalesce(c.country, 'Unknown') as country,
		max(o.order_date) as last_order_date,
		(
	select
		max(order_date)
	from
		order_revenue_base) - max(o.order_date) as days_since_last_order,
		count(*) as order_count,
		round(sum(net_revenue)::numeric, 2) as net_revenue
from
	order_revenue_base o
left join clean_customers c on
	c.customer_id = o.customer_id
where
	o.customer_id is not null
group by
	o.customer_id,
	c.customer_name,
	c.country),
risk_segments as (
select
	customer_id,
	customer_name,
	country,
	last_order_date,
	days_since_last_order,
	order_count,
	net_revenue,
	case
		when days_since_last_order <= 90 then 'Active'
		when days_since_last_order <= 180 then 'At risk'
		else 'Inactive'
	end as risk_segment
from
	customer_summary)
select
	risk_segment,
	count(*) as customer_count,
	round(sum(net_revenue)::numeric, 2) as net_revenue,
	round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_customer_revenue,
	round((sum(net_revenue) * 100.0 / nullif(sum(sum(net_revenue)) over (), 0))::numeric, 2) as revenue_share_pct
from
	risk_segments
group by
	risk_segment
order by
	net_revenue desc;


-- ======================================================
-- High value inactive customers
-- ======================================================


with customer_summary as (
select
		o.customer_id,
		coalesce(c.customer_name, 'Unknown customer') as customer_name,
		coalesce(c.country, 'Unknown') as country,
		max(o.order_date) as last_order_date,
		(
	select
		max(order_date)
	from
		order_revenue_base) - max(o.order_date) as days_since_last_order,
		count(*) as order_count,
		round(sum(net_revenue)::numeric, 2) as net_revenue
from
	order_revenue_base o
left join clean_customers c on
	c.customer_id = o.customer_id
where
	o.customer_id is not null
group by
	o.customer_id,
	c.customer_name,
	c.country),
segments as (
select
	customer_id,
	customer_name,
	country,
	last_order_date,
	days_since_last_order,
	order_count,
	net_revenue,
	case
		when days_since_last_order <= 90 then 'Active'
		when days_since_last_order <= 180 then 'At risk'
		else 'Inactive'
	end as risk_segment,
	case
		when net_revenue < 10000 then 'Standard'
		when net_revenue < 25000 then 'High Value'
		else 'VIP'
	end as customer_segment
from
	customer_summary)
select
	customer_id,
	customer_name,
	country,
	last_order_date,
	days_since_last_order,
	order_count,
	net_revenue,
	risk_segment,
	customer_segment
from
	segments
where
	risk_segment in ('At risk', 'Inactive')
	and customer_segment in ('High Value', 'VIP')
order by
	net_revenue desc;