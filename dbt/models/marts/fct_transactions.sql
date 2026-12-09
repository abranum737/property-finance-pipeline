-- One row per ledger transaction, keyed to the property, category and date dimensions.
select
    md5(concat_ws('|', txn_date, payee, notes, details, category, sub_category,
                  amount, property, source_file, row_number() over (
                      partition by txn_date, payee, notes, details, category, sub_category, amount, property, source_file
                      order by txn_date)))                                        as txn_id,
    txn_date,
    coalesce(property, 'Unassigned')                                              as property,
    md5(category || '|' || coalesce(sub_category, ''))                           as category_key,
    category,
    sub_category,
    payee,
    notes,
    amount,
    details = 'Estimated'                                                         as is_estimated,
    property_source,
    source_file
from {{ ref('int_ledger_assigned') }}
