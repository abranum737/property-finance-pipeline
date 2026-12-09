-- One row per property and year: the investor view.
--   NOI          = revenue - operating expenses (incl. escrowed taxes and insurance)
--   net income   = NOI - mortgage interest            (principal is equity, not an expense)
--   cash flow    = net income - principal - capital expenses
select
    year(month)                                                              as year,
    property,
    coalesce(sum(amount) filter (where pnl_group = 'Revenue' and in_noi), 0)   as revenue,
    -coalesce(sum(amount) filter (where pnl_group = 'Operating Expense' and in_noi), 0) as operating_expenses,
    coalesce(sum(amount) filter (where in_noi), 0)                               as noi,
    -coalesce(sum(amount) filter (where pnl_group = 'Interest Expense'), 0)      as mortgage_interest,
    coalesce(sum(amount) filter (where in_net_income), 0)                        as net_income,
    -coalesce(sum(amount) filter (where pnl_group = 'Principal Paydown'), 0)     as principal_paydown,
    -coalesce(sum(amount) filter (where pnl_group = 'Capital Expenditure'), 0)   as capital_expenses,
    coalesce(sum(amount) filter (where in_cash_flow), 0)                         as cash_flow,
    sum(estimated_count)                                                     as estimated_lines
from {{ ref('fct_property_monthly') }}
where property <> 'Unassigned'
group by all
