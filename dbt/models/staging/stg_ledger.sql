-- One row per ledger transaction, all years, cleaned and typed.
select
    strptime(date, '%m/%d/%Y')::date      as txn_date,
    nullif(trim(name), '')                as payee,
    notes,
    details,
    category,
    sub_category,
    amount::decimal(12, 2)                as amount,
    portfolio,
    nullif(trim(property), '')            as property,   -- fixes " Bellows"
    unit,
    source_file
from read_csv(
    '../data/sample/csv/ledger_all.csv',
    header = true, all_varchar = true,
    delim = ',', quote = '"', escape = '"'
)
