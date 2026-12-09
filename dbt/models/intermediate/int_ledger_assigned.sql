-- Fill in the property for rows the source ledgers left blank, using the payee map.
select
    l.* exclude (property),
    coalesce(l.property, m.property)                      as property,
    case when l.property is null and m.property is not null
         then 'payee_property_map' else 'source' end      as property_source
from {{ ref('stg_ledger') }} l
left join {{ ref('payee_property_map') }} m
  on  l.property is null
  and m.property is not null
  and l.payee = m.payee
  and l.txn_date >= coalesce(m.valid_from, date '1900-01-01')
  and l.txn_date <= coalesce(m.valid_to,   date '2999-12-31')
