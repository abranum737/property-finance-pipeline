-- Monthly totals per property and category, with mortgage payments split into
-- principal, interest and escrow. Filter on in_noi, in_net_income or in_cash_flow.
select
    date_trunc('month', l.txn_date)::date   as month,
    l.property,
    l.category,
    c.pnl_group,
    c.in_noi,
    c.in_net_income,
    c.in_cash_flow,
    sum(l.amount)                           as amount,
    count(*)                                as line_count,
    count(*) filter (where l.is_estimated)  as estimated_count
from {{ ref('fct_pnl_lines') }} l
join {{ ref('dim_category') }} c
  on c.category_key = md5(l.category || '|' || coalesce(l.sub_category, ''))
group by all
