-- ======================================================
-- 08 PAYMENT REFUND ANALYSIS
-- ======================================================


-- ======================================================
-- Payment status summary
-- ======================================================


select
	payment_status,
	count(*) as payment_count,
	count(distinct order_id) as order_count,
	round(sum(amount_paid)::numeric, 2) as total_amount_paid,
	round((count(*) * 100.0 / nullif(sum(count(*)) over (), 0))::numeric, 2) as payment_count_share_pct,
	round((sum(amount_paid) * 100.0 / nullif(sum(sum(amount_paid)) over (), 0))::numeric, 2) as amount_share_pct
from
	payments
group by
	payment_status
order by
	payment_count desc;


-- ======================================================
-- Payment method summary
-- ======================================================


select
	payment_method,
	count(*) as payment_count,
	count(distinct order_id) as order_count,
	round(sum(amount_paid)::numeric, 2) as total_amount_paid,
	round((count(*) * 100.0 / nullif(sum(count(*)) over (), 0))::numeric, 2) as payment_count_share_pct,
	round((sum(amount_paid) * 100.0 / nullif(sum(sum(amount_paid)) over (), 0))::numeric, 2) as amount_share_pct,
	round((sum(amount_paid) / nullif(count(*), 0))::numeric, 2) as avg_payment_amount
from
	payments
group by
	payment_method
order by
	total_amount_paid desc;


-- ======================================================
-- Payment status vs order status
-- ======================================================


select
	o.status as order_status,
	p.payment_status,
	count(distinct o.order_id) as order_count,
	round(sum(p.amount_paid)::numeric, 2) as total_amount_paid
from
	orders o
join payments p on
	p.order_id = o.order_id
group by
	o.status,
	p.payment_status
order by
	order_status,
	order_count desc;


-- ======================================================
-- Payment anomaly check
-- ======================================================   


with status_base as (
select
		o.status as order_status,
		p.payment_status,
		count(distinct o.order_id) as order_count,
		round(sum(p.amount_paid)::numeric, 2) as total_amount_paid
from
		orders o
join payments p on
		p.order_id = o.order_id
group by
		o.status,
		p.payment_status),
anomaly_types as (
select
	case
		when order_status = 'completed'
			and payment_status != 'paid' then 'completed_order_not_paid'
			when order_status = 'cancelled'
			and payment_status = 'paid' then 'cancelled_order_paid'
			when order_status = 'failed'
			and payment_status = 'paid' then 'failed_order_paid'
		end as anomaly_type,
		order_count,
		total_amount_paid
	from
		status_base)
select
	anomaly_type,
	sum(order_count) as order_count,
	round(sum(total_amount_paid)::numeric, 2) as total_amount_paid
from
	anomaly_types
where
	anomaly_type is not null
group by
	anomaly_type;
	

-- ======================================================
-- Refund reason summary
-- ======================================================   


select
	return_reason,
	count(*) as return_count,
	count(distinct order_id) as orders_with_returns,
	count(distinct product_id) as products_with_returns,
	sum(quantity_returned) as quantity_returned,
	round(sum(refund_amount)::numeric, 2) as refund_amount,
	round((sum(refund_amount) * 100.0 / nullif(sum(sum(refund_amount)) over (), 0))::numeric, 2) as refund_amount_share_pct,
	round((sum(refund_amount) / nullif(count(*), 0))::numeric, 2) as avg_refund_amount
from
	returns
group by
	return_reason
order by
	refund_amount desc;


-- ======================================================
-- Monthly refund trend
-- ======================================================


select
	date_trunc('month', return_date)::date as return_month,
	count(*) as return_count,
	count(distinct order_id) as orders_with_returns,
	sum(quantity_returned) as quantity_returned,
	round(sum(refund_amount)::numeric, 2) as refund_amount,
	round((sum(refund_amount) / nullif(count(*), 0))::numeric, 2) as avg_refund_amount
from
	returns
group by
	date_trunc('month', return_date)::date
order by
	return_month;


-- ======================================================
-- Refunds vs net revenue by month
-- ======================================================


select
	order_month,
	round(sum(net_revenue)::numeric, 2) as net_revenue,
	round(sum(refund_amount)::numeric, 2) as refund_amount,
	round((sum(refund_amount) * 100.0 / nullif(sum(net_revenue), 0))::numeric, 2) as refund_rate_pct
from
	order_revenue_base
group by
	order_month
order by
	order_month;


-- ======================================================
-- Payment vs net revenue by month
-- ======================================================


select
	order_month,
	round(sum(net_revenue)::numeric, 2) as net_revenue,
	round(sum(paid_amount)::numeric, 2) as paid_amount,
	round((sum(net_revenue) - sum(paid_amount))::numeric, 2) as unpaid_amount,
	round((sum(paid_amount) * 100.0 / nullif(sum(net_revenue), 0))::numeric, 2) as paid_vs_net_pct
from
	order_revenue_base
group by
	order_month
order by
	order_month;


-- ======================================================
-- Payment collection risk label
-- ======================================================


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
	