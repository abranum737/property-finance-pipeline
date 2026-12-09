-- Fails if splitting mortgages changed the overall total for any property.
with a as (select property, sum(amount) amt from {{ ref('fct_transactions') }} group by 1),
     b as (select property, sum(amount) amt from {{ ref('fct_pnl_lines') }} group by 1)
select a.property, a.amt as ledger_total, b.amt as pnl_total
from a join b using (property)
where abs(a.amt - b.amt) > 0.005
