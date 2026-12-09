-- Month-by-month schedule for every fixed-rate loan, including any extra principal.
-- Built with a recursive CTE so an extra payment lowers every later month's interest.
with recursive terms as (
    select
        *,
        annual_rate / 12                                                     as r,
        round(original_principal * (annual_rate / 12)
              / (1 - pow(1 + annual_rate / 12, -term_months)), 2)            as scheduled_pi
    from {{ ref('loan_terms') }}
),
extra as (
    -- extra principal counts toward the payment due in or just after the month it was paid
    select loan_id,
           date_trunc('month', payment_date + interval 15 day)::date         as due_month,
           sum(amount)::double                                               as extra_principal
    from {{ ref('loan_extra_principal') }}
    group by 1, 2
),
sched as (
    select
        t.loan_id, t.property, t.r, t.scheduled_pi, t.term_months, t.first_payment_date,
        1                                                                    as payment_number,
        t.first_payment_date                                                 as due_date,
        t.original_principal::double                                         as opening_balance
    from terms t
    union all
    select
        s.loan_id, s.property, s.r, s.scheduled_pi, s.term_months, s.first_payment_date,
        s.payment_number + 1,
        (s.first_payment_date + to_months(s.payment_number))::date,
        s.opening_balance
          - least(s.opening_balance, s.scheduled_pi - round(s.opening_balance * s.r, 2))
          - coalesce(x.extra_principal, 0)
    from sched s
    left join extra x on x.loan_id = s.loan_id and x.due_month = s.due_date
    where s.payment_number < s.term_months and s.opening_balance > 0.005
)
select
    s.loan_id,
    s.property,
    s.payment_number,
    s.due_date,
    s.scheduled_pi,
    round(s.opening_balance, 2)                                              as opening_balance,
    round(s.opening_balance * s.r, 2)                                        as interest,
    round(least(s.opening_balance, s.scheduled_pi - s.opening_balance * s.r), 2) as principal,
    coalesce(x.extra_principal, 0)                                           as extra_principal,
    round(s.opening_balance
          - least(s.opening_balance, s.scheduled_pi - s.opening_balance * s.r)
          - coalesce(x.extra_principal, 0), 2)                               as closing_balance
from sched s
left join extra x on x.loan_id = s.loan_id and x.due_month = s.due_date
