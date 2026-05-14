-- ======================================================
-- 09 CAMPAIGN ANALYSIS
-- ======================================================


-- ======================================================
-- Campaign performance summary
-- ======================================================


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


-- ======================================================
-- Campaign ranking by revenue
-- ======================================================


with campaign_base as (
select
		campaign_name,
		count(*) as contact_count,
		sum(converted) as converted_count,
		round((sum(converted) * 100.0 / nullif(count(*), 0))::numeric, 2) as conversion_rate_pct,
		round(sum(revenue_after_contact)::numeric, 2) as revenue_after_contact
from
		campaign_contacts
group by
		campaign_name)
select
	campaign_name,
	contact_count,
	converted_count,
	conversion_rate_pct,
	revenue_after_contact,
	rank() over (
order by
	revenue_after_contact desc) as campaign_rank
from
	campaign_base
order by
	campaign_rank;


-- ======================================================
-- Campaign channel performance
-- ======================================================


select
	channel,
	count(*) as contact_count,
	sum(opened) as opened_count,
	sum(clicked) as clicked_count,
	sum(converted) as converted_count,
	round((sum(opened) * 100.0 / nullif(count(*), 0))::numeric, 2) as open_rate_pct,
	round((sum(clicked) * 100.0 / nullif(count(*), 0))::numeric, 2) as click_rate_pct,
	round((sum(converted) * 100.0 / nullif(count(*), 0))::numeric, 2) as conversion_rate_pct,
	round(sum(revenue_after_contact)::numeric, 2) as revenue_after_contact,
	round((sum(revenue_after_contact) / nullif(count(*), 0))::numeric, 2) as avg_revenue_per_contact,
	round((sum(revenue_after_contact) / nullif(sum(converted), 0))::numeric, 2) as avg_revenue_per_conversion
from
	campaign_contacts
group by
	channel
order by
	revenue_after_contact desc;


-- ======================================================
-- Monthly campaign performance
-- ======================================================


select
	date_trunc('month', contact_date)::date as contact_month,
	count(*) as contact_count,
	sum(opened) as opened_count,
	sum(clicked) as clicked_count,
	sum(converted) as converted_count,
	round((sum(opened) * 100.0 / nullif(count(*), 0))::numeric, 2) as open_rate_pct,
	round((sum(clicked) * 100.0 / nullif(count(*), 0))::numeric, 2) as click_rate_pct,
	round((sum(converted) * 100.0 / nullif(count(*), 0))::numeric, 2) as conversion_rate_pct,
	round(sum(revenue_after_contact)::numeric, 2) as revenue_after_contact
from
	campaign_contacts
group by
	date_trunc('month', contact_date)::date
order by
	contact_month;


-- ======================================================
-- Campaign conversion quality label
-- ======================================================


with campaign_base as (
select
		campaign_name,
		count(*) as contact_count,
		sum(converted) as converted_count,
		round((sum(converted) * 100.0 / nullif(count(*), 0))::numeric, 2) as conversion_rate_pct,
		round(sum(revenue_after_contact)::numeric, 2) as revenue_after_contact
from
		campaign_contacts
group by
		campaign_name)
select
	campaign_name,
	contact_count,
	converted_count,
	conversion_rate_pct,
	revenue_after_contact,
	case
		when conversion_rate_pct >= 10 then 'High conversion'
		when conversion_rate_pct >= 5 then 'Medium conversion'
		else 'Low conversion'
	end as conversion_quality_label
from
	campaign_base
order by
	conversion_rate_pct desc;
	