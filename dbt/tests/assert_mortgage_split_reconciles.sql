-- Fails if any mortgage payment's principal + interest + escrow parts don't add back to the payment.
select t.txn_id, t.amount as payment, sum(l.amount) as parts
from {{ ref('fct_transactions') }} t
join {{ ref('fct_pnl_lines') }} l
  on l.txn_id = t.txn_id and l.line_source = 'mortgage_split'
group by 1, 2
having abs(t.amount - sum(l.amount)) > 0.005
