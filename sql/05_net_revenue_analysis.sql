-- ======================================================
-- 05 NET REVENUE ANALYSIS
-- ======================================================


-- ======================================================
-- Monthly net revenue analysis
-- ======================================================


select
	order_month,
	count(*) as order_count,
	round(sum(gross_revenue)::numeric, 2) as gross_revenue,
	round(sum(discount_amount)::numeric, 2) as discount_amount,
	round(sum(refund_amount)::numeric, 2) as refund_amount,
	round(sum(net_revenue)::numeric, 2) as net_revenue,
	round(sum(paid_amount)::numeric, 2) as paid_amount,
	round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_order_value,
	round((sum(net_revenue) * 100.0 / nullif(sum(gross_revenue), 0))::numeric, 2) as net_revenue_pct,
	round((sum(paid_amount) * 100.0 / nullif(sum(net_revenue), 0))::numeric, 2) as paid_vs_net_pct
from
	order_revenue_base
group by
	order_month
order by
	order_month;


-- ======================================================
-- Monthly net revenue MoM growth
-- ======================================================


with revenue_per_month as (
select
		order_month,
		round(sum(net_revenue)::numeric, 2) as net_revenue
from
	order_revenue_base
group by
	order_month),
previous_month as (
select
		order_month,
		net_revenue,
		lag(net_revenue) over (
order by
	order_month) as previous_month_net_revenue
from
	revenue_per_month)
select
	order_month,
	net_revenue,
	previous_month_net_revenue,
	round(((net_revenue - previous_month_net_revenue) * 100.0 / nullif(previous_month_net_revenue, 0))::numeric, 2) as mom_growth_pct
from
	previous_month
order by
	order_month;


-- ======================================================
-- Monthly revenue trend label
-- ======================================================


with revenue_per_month as (
select
		order_month,
		round(sum(net_revenue)::numeric, 2) as net_revenue
from
	order_revenue_base
group by
	order_month),
previous_month as (
select
		order_month,
		net_revenue,
		lag(net_revenue) over (
order by
	order_month) as previous_month_net_revenue
from
	revenue_per_month),
mom_growth as (
select
	order_month,
	net_revenue,
	previous_month_net_revenue,
	round(((net_revenue - previous_month_net_revenue) * 100.0 / nullif(previous_month_net_revenue, 0))::numeric, 2) as mom_growth_pct
from
	previous_month)
select
	order_month,
	net_revenue,
	previous_month_net_revenue,
	mom_growth_pct,
	case
		when previous_month_net_revenue is null then 'First month'
		when mom_growth_pct > 0 then 'Growth'
		when mom_growth_pct < 0 then 'Decline'
		else 'No change'
	end as trend_label
from
	mom_growth
order by
	order_month;


-- ======================================================
-- Country net revenue analysis
-- ======================================================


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
-- Top countries by net revenue
-- ======================================================


with country_metrics as (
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
		coalesce(c.country, 'Unknown'))
select
	country,
	net_revenue,
	rank() over (
order by
	net_revenue desc) as country_rank
from
	country_metrics
order by
	country_rank;


-- ======================================================
-- Monthly net revenue by country
-- ======================================================


select
	o.order_month,
	coalesce(c.country, 'Unknown') as country,
	count(*) as order_count,
	round(sum(o.net_revenue)::numeric, 2) as net_revenue,
	round((sum(o.net_revenue) * 100.0 / nullif(sum(sum(o.net_revenue)) over (partition by o.order_month), 0))::numeric, 2) as country_month_share_pct
from
	order_revenue_base o
left join clean_customers c on
	c.customer_id = o.customer_id
group by
	o.order_month,
	coalesce(c.country, 'Unknown')
order by
	order_month,
	country_month_share_pct desc;


-- ======================================================
-- Top country per month
-- ======================================================


with month_country_metrics as (
select
		o.order_month,
		coalesce(c.country, 'Unknown') as country,
		count(*) as order_count,
		round(sum(o.net_revenue)::numeric, 2) as net_revenue,
		round((sum(o.net_revenue) * 100.0 / nullif(sum(sum(o.net_revenue)) over (partition by o.order_month), 0))::numeric, 2) as country_month_share_pct
from
		order_revenue_base o
left join clean_customers c on
		c.customer_id = o.customer_id
group by
		o.order_month,
		coalesce(c.country, 'Unknown')),
ranked as (
select
		order_month,
		country,
		net_revenue,
		country_month_share_pct,
		rank() over (partition by order_month
order by
	net_revenue desc) as country_rank
from
	month_country_metrics)
select
	order_month,
	country,
	net_revenue,
	country_month_share_pct,
	country_rank
from
	ranked
where
	country_rank = 1
order by
	order_month;


-- ======================================================
-- Country monthly MoM growth
-- ======================================================


with revenue_per_month_country as (
select
		o.order_month,
		coalesce(c.country, 'Unknown') as country,
		round(sum(o.net_revenue)::numeric, 2) as net_revenue
from
	order_revenue_base o
left join clean_customers c on
	c.customer_id = o.customer_id
group by
	o.order_month,
	coalesce(c.country, 'Unknown')),
previous_month as (
select
		order_month,
		country,
		net_revenue,
		lag(net_revenue) over (partition by country
order by
	order_month) as previous_month_net_revenue
from
	revenue_per_month_country),
mom_growth as (
select
	order_month,
	country,
	net_revenue,
	previous_month_net_revenue,
	round(((net_revenue - previous_month_net_revenue) * 100.0 / nullif(previous_month_net_revenue, 0))::numeric, 2) as mom_growth_pct
from
	previous_month)
select
	order_month,
	country,
	net_revenue,
	previous_month_net_revenue,
	mom_growth_pct,
	case
		when previous_month_net_revenue is null then 'First month'
		when mom_growth_pct > 0 then 'Growth'
		when mom_growth_pct < 0 then 'Decline'
		else 'No change'
	end as trend_label
from
	mom_growth
order by
	country,
	order_month;


-- ======================================================
-- Revenue concentration by country
-- ======================================================


with revenue_per_country as (
select
		coalesce(c.country, 'Unknown') as country,
		round(sum(o.net_revenue)::numeric, 2) as net_revenue
from
	order_revenue_base o
left join clean_customers c on
	c.customer_id = o.customer_id
group by
	coalesce(c.country, 'Unknown'))
select
	country,
	net_revenue,
	round((net_revenue * 100.0 / nullif(sum(net_revenue) over (), 0))::numeric, 2) as country_net_revenue_share_pct,
	round((sum(net_revenue) over (
order by
	net_revenue desc))::numeric, 2) as cumulative_net_revenue,
	round((sum(net_revenue) over (order by net_revenue desc) * 100.0 / nullif(sum(net_revenue) over (), 0))::numeric, 2) as cumulative_share_pct,
	rank() over (
order by
	net_revenue desc) as country_rank
from
	revenue_per_country
order by
	country_rank;


-- ======================================================
-- Revenue KPI summary
-- ======================================================


select
	count(*) as order_count,
	round(sum(gross_revenue)::numeric, 2) as gross_revenue,
	round(sum(discount_amount)::numeric, 2) as discount_amount,
	round(sum(refund_amount)::numeric, 2) as refund_amount,
	round(sum(net_revenue)::numeric, 2) as net_revenue,
	round(sum(paid_amount)::numeric, 2) as paid_amount,
	round((sum(net_revenue) / nullif(count(*), 0))::numeric, 2) as avg_order_value,
	round((sum(net_revenue) * 100.0 / nullif(sum(gross_revenue), 0))::numeric, 2) as net_revenue_pct,
	round((sum(paid_amount) * 100.0 / nullif(sum(net_revenue), 0))::numeric, 2) as paid_vs_net_pct
from
	order_revenue_base;