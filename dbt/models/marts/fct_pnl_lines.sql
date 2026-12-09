-- Ledger lines ready for profit and loss: every transaction, except that each mortgage
-- payment is replaced by its principal, interest and escrow parts from the amortization model.
-- The parts add back to the original payment exactly (escrow takes any rounding).
with payments as (
    select * from {{ ref('fct_mortgage_payments') }}
),
mortgage_parts as (
    select txn_id, txn_date, property, is_estimated,
           'Mortgage Principal' as category, 'Scheduled Principal' as sub_category, -principal as amount
    from payments
    union all
    select txn_id, txn_date, property, is_estimated,
           'Mortgage Principal', 'Extra Principal', -extra_principal
    from payments where extra_principal > 0
    union all
    select txn_id, txn_date, property, is_estimated,
           'Mortgage Interest', null, -interest
    from payments
    union all
    select txn_id, txn_date, property, is_estimated,
           'Escrow (Taxes & Insurance)', null, -(payment_amount - principal - extra_principal - interest)
    from payments where payment_amount - principal - extra_principal - interest > 0.005
)
select
    txn_id                                                   as line_id,
    txn_id,
    txn_date,
    property,
    category,
    sub_category,
    amount,
    is_estimated,
    'ledger'                                                 as line_source
from {{ ref('fct_transactions') }}
where txn_id not in (select txn_id from payments)

union all

select
    md5(txn_id || '|' || category || '|' || coalesce(sub_category, '')) as line_id,
    txn_id,
    txn_date,
    property,
    category,
    sub_category,
    round(amount, 2)::decimal(12, 2),
    is_estimated,
    'mortgage_split'
from mortgage_parts
