# Property Finance Pipeline

An end-to-end analytics pipeline for a five-house rental portfolio. It turns messy, multi-year property-management ledgers into a tested star schema that answers questions like *what does each house actually earn after expenses and debt?*

**Stack:** Python (pandas) · dbt Core · DuckDB · Tableau

**Dashboard:** [Property Investment BI on Tableau Public](https://public.tableau.com/) <!-- replace with your dashboard link -->
**Write-up:** [abranum737.github.io/projects](https://abranum737.github.io/projects/)

---

## Architecture

```mermaid
flowchart LR
    A[Ledger exports<br/>4 Excel workbooks, 2022–2026] -->|scripts/ingest.py| B[ledger_all.csv<br/>one clean file]
    B --> C[stg_ledger<br/>typed + cleaned]
    S1[(seed:<br/>payee_property_map)] --> D
    C --> D[int_ledger_assigned<br/>fills missing properties]
    D --> E[dim_property]
    D --> F[dim_category]
    D --> G[dim_date]
    D --> H[fct_transactions]
    S2[(seed:<br/>property_attributes)] --> E
    S3[(seed:<br/>category_map)] --> F
    H --> I[fct_property_monthly]
    I --> J[Tableau dashboard]
```

| Layer | What happens | Materialized as |
|---|---|---|
| **Ingest** (`scripts/ingest.py`) | Finds the header row in each workbook, checks columns, drops footer lines, tags each row with its source file, writes one CSV | CSV |
| **Staging** (`stg_ledger`) | Parses dates, casts amounts, trims stray whitespace in property names | view |
| **Intermediate** (`int_ledger_assigned`) | Assigns a property to rows the source left blank, using a date-ranged payee map | view |
| **Marts** | Star schema: three dimensions, a transaction fact and a monthly rollup | tables |

## Data model

```mermaid
erDiagram
    fct_transactions }o--|| dim_property : property
    fct_transactions }o--|| dim_category : category_key
    fct_transactions }o--|| dim_date : txn_date
    fct_transactions {
        varchar txn_id PK
        date txn_date FK
        varchar property FK
        varchar category_key FK
        decimal amount
        boolean is_estimated
        varchar property_source
    }
    dim_property {
        varchar property PK
        varchar management
        varchar mortgage_status
        date first_rent_date
    }
    dim_category {
        varchar category_key PK
        varchar pnl_group
        boolean in_noi
        boolean in_cash_flow
    }
    dim_date {
        date date_day PK
        date month
        int year
    }
```

`fct_property_monthly` rolls transactions up to property × month × category, carrying the NOI and cash-flow flags so the dashboard can filter instead of re-implementing the logic.

## Design decisions

**Seeds hold business decisions, models hold calculations.** Which payee belongs to which house, how categories roll up to profit and loss, and whether a mortgage is paid off are judgment calls, so they live in version-controlled CSV seeds. Anything that can be derived from the data (first rent date, when management started) is computed in `dim_property` instead.

**Date-ranged payee mapping.** Some payees moved between houses over time; for example, hardware-store purchases shifted to a newly acquired property. `payee_property_map` uses `valid_from` / `valid_to` so one payee can map to different properties in different periods. Each row records whether its property came from the source or the map (`property_source`).

**Payouts are excluded from NOI.** For managed properties, the manager's owner payout is rent minus fees and repairs. Since gross rent, fees and repairs are already in the ledger, counting payouts too would double-count income. `dim_category` flags owner distributions and contributions out of NOI and cash flow.

**Gaps are estimated and labeled, not hidden.** Early ledgers were missing rent detail and some months of mortgage payments. Estimated rows are reconstructed from known payouts (gross rent = payout ÷ 0.9 at a 10% management fee) and known payment amounts. They are marked `Details = 'Estimated'` and surface as `is_estimated` in the fact table and `estimated_count` in the monthly rollup, so every chart can show how much of a number is reconstructed.

**Tests guard the assumptions.** 24 dbt tests cover uniqueness and not-null keys, relationships from the fact table to every dimension, and accepted values for categories, properties and mortgage status. A `not_null` test on the pnl_group fails if a new ledger category appears that isn't mapped yet. A warn-level test flags rows still missing a property.

## Data and privacy

The sample data is **de-identified**: tenant and vendor names, street addresses, account numbers and policy labels are replaced, property tax amounts are perturbed by ±3–6%, and rooms are relabeled Room 1/2/3. Only house-related transactions are included. Real ledgers belong in `data/raw/`, which is git-ignored.

## Run it

Requires Python 3.10+.

```bash
git clone https://github.com/Abranum737/property-finance-pipeline.git
cd property-finance-pipeline
python -m venv .venv && source .venv/bin/activate
pip install dbt-duckdb pandas openpyxl

python scripts/ingest.py          # Excel ledgers → data/sample/csv/ledger_all.csv
cd dbt
dbt build --profiles-dir .        # seeds, models and tests
dbt docs generate --profiles-dir . && dbt docs serve --profiles-dir .   # browse the lineage graph
```

Query the results directly:

```bash
dbt show --inline "select property, sum(amount) as noi
  from {{ ref('fct_property_monthly') }}
  where in_noi and year(month) = 2025 group by 1 order by 2 desc"
```

## Repo layout

```
property-finance-pipeline/
├── data/
│   ├── raw/            # real ledgers (git-ignored)
│   └── sample/         # de-identified ledgers + combined CSV
├── scripts/
│   └── ingest.py       # Excel → CSV
└── dbt/
    ├── models/
    │   ├── staging/
    │   ├── intermediate/
    │   └── marts/
    └── seeds/          # payee map, category map, property attributes
```

## Next steps

- Amortization model to split mortgage payments into principal and interest
- Export script to refresh the Tableau data source from the marts
- Orchestrate ingest + build with Airflow or a GitHub Action