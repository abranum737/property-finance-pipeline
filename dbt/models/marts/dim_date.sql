-- Calendar of every day the ledgers cover.
with bounds as (
    select date_trunc('year', min(txn_date))::date as start_d,
           (date_trunc('year', max(txn_date)) + interval 1 year - interval 1 day)::date as end_d
    from {{ ref('int_ledger_assigned') }}
)
select
    d::date                              as date_day,
    date_trunc('month', d)::date         as month,
    year(d)                              as year,
    quarter(d)                           as quarter,
    month(d)                             as month_num,
    strftime(d, '%b %Y')                 as month_label
from bounds, generate_series(start_d, end_d, interval 1 day) t(d)
