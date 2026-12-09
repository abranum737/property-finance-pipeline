-- One row per house: hand-entered attributes plus facts derived from the ledger.
with activity as (
    select
        property,
        min(txn_date)                                                   as first_txn_date,
        max(txn_date)                                                   as last_txn_date,
        min(txn_date) filter (where category = 'Management Fees')       as managed_since,
        min(txn_date) filter (where category = 'Income' and sub_category in ('Rents', 'Pet Fees')) as first_rent_date
    from {{ ref('int_ledger_assigned') }}
    where property is not null
    group by 1
)
select
    a.property,
    a.portfolio,
    a.property_type,
    a.management,
    a.mortgage_status,
    a.acquired_date,
    act.first_txn_date,
    act.last_txn_date,
    act.managed_since,
    act.first_rent_date,
    a.notes
from {{ ref('property_attributes') }} a
left join activity act using (property)
