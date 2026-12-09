-- Compares the schedule (which already includes extra principal) to the servicer's balance.
select
    c.loan_id,
    c.as_of_date,
    c.principal_balance                                          as servicer_balance,
    s.closing_balance                                            as scheduled_balance,
    round(c.principal_balance - s.closing_balance, 2)            as variance
from {{ ref('loan_balance_checkpoints') }} c
join {{ ref('int_amortization_schedule') }} s
  on s.loan_id = c.loan_id
 and s.due_date = (select max(due_date) from {{ ref('int_amortization_schedule') }} x
                   where x.loan_id = c.loan_id and x.due_date <= c.as_of_date)
