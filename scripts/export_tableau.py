"""Export the dbt marts to CSV for Tableau Public (which can't read DuckDB directly).

Run from the repo root after `dbt build`:
    python scripts/export_tableau.py
"""
from pathlib import Path
import duckdb

DB = Path("dbt/property.duckdb")
OUT = Path("data/tableau")
OUT.mkdir(parents=True, exist_ok=True)

QUERIES = {
    # one row per property x year: the KPI and comparison views
    "property_annual": "select * from fct_property_annual order by property, year",
    # one row per property x month x category: trends, expense mix, waterfall
    "property_monthly": """
        select month, property, category, pnl_group,
               in_noi, in_net_income, in_cash_flow,
               amount, line_count, estimated_count
        from fct_property_monthly
        where property <> 'Unassigned'
        order by month, property, category""",
    # mortgage split by month (no balances, so loan size isn't published)
    "mortgage_monthly": """
        select date_trunc('month', due_date)::date as month, property,
               sum(principal) as principal, sum(extra_principal) as extra_principal,
               sum(interest) as interest, sum(escrow) as escrow
        from fct_mortgage_payments
        group by all order by month, property""",
    "properties": """
        select property, portfolio, property_type, management, mortgage_status,
               first_txn_date, first_rent_date, managed_since
        from dim_property order by property""",
}

con = duckdb.connect(str(DB), read_only=True)
for name, sql in QUERIES.items():
    path = OUT / f"{name}.csv"
    rows = con.execute(sql).fetchall()
    con.execute(f"copy ({sql}) to '{path}' (header, delimiter ',')")
    print(f"wrote {path}: {len(rows)} rows")