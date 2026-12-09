-- Monthly totals per property and category, with NOI and cash-flow flags from dim_category.
select
    date_trunc('month', t.txn_date)::date   as month,
    t.property,
    t.category,
    c.pnl_group,
    c.in_noi,
    c.in_cash_flow,
    sum(t.amount)                           as amount,
    count(*)                                as txn_count,
    count(*) filter (where t.is_estimated)  as estimated_count
from {{ ref('fct_transactions') }} t
join {{ ref('dim_category') }} c using (category_key)
group by all
