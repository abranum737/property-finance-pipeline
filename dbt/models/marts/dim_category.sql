-- Every category / sub-category pair used for profit and loss, with its grouping and flags.
-- Owner payouts and contributions are excluded from NOI, net income and cash flow: they're
-- rent net of fees, which are already counted through the gross rent and fee rows.
with pairs as (
    -- ledger categories plus the mortgage-split categories
    select distinct category, sub_category from {{ ref('int_ledger_assigned') }}
    union
    select distinct category, sub_category from {{ ref('fct_pnl_lines') }}
)
select
    md5(p.category || '|' || coalesce(p.sub_category, ''))   as category_key,
    p.category,
    p.sub_category,
    m.pnl_group,
    m.in_noi        and not is_owner_flow                     as in_noi,
    m.in_net_income and not is_owner_flow                     as in_net_income,
    m.in_cash_flow  and not is_owner_flow                     as in_cash_flow
from pairs p
left join {{ ref('category_map') }} m using (category)
cross join lateral (
    select coalesce(p.sub_category, '') in ('Owner Distribution', 'Owner Contribution') as is_owner_flow
)
