-- Every category / sub-category pair in the ledger, with its profit-and-loss grouping.
-- Owner payouts and contributions are excluded from NOI: they're rent net of fees,
-- which are already counted through the gross rent and fee rows.
select distinct
    md5(l.category || '|' || coalesce(l.sub_category, ''))             as category_key,
    l.category,
    l.sub_category,
    m.pnl_group,
    m.in_noi and coalesce(l.sub_category, '') not in ('Owner Distribution', 'Owner Contribution') as in_noi,
    m.in_cash_flow and coalesce(l.sub_category, '') not in ('Owner Distribution', 'Owner Contribution') as in_cash_flow
from {{ ref('int_ledger_assigned') }} l
left join {{ ref('category_map') }} m using (category)
