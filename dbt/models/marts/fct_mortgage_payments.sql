-- Each actual mortgage payment split into principal, interest and escrow.
-- Payments are matched to the due date they cover: a payment made up to ~2 weeks
-- early (e.g. Mar 31 for the Apr 1 bill) counts toward the next month.
with payments as (
    select
        txn_id,
        txn_date,
        property,
        -amount                                                    as payment_amount,
        is_estimated,
        date_trunc('month', txn_date + interval 15 day)::date      as due_month
    from {{ ref('fct_transactions') }}
    where category = 'Mortgages & Loans' and amount < 0
)
select
    p.txn_id,
    p.txn_date,
    p.property,
    s.loan_id,
    s.payment_number,
    s.due_date,
    p.payment_amount,
    s.principal,
    s.extra_principal,
    s.interest,
    round(p.payment_amount - s.scheduled_pi - s.extra_principal, 2) as escrow,
    s.closing_balance                                              as scheduled_balance_after,
    p.is_estimated
from payments p
join {{ ref('int_amortization_schedule') }} s
  on s.property = p.property
 and date_trunc('month', s.due_date) = p.due_month
