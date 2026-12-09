"""Combine the de-identified ledger workbooks into one clean CSV."""
from pathlib import Path
import pandas as pd

SRC = Path("data/sample")
OUT = SRC / "csv"
OUT.mkdir(parents=True, exist_ok=True)

RENAME = {"Date": "date", "Name": "name", "Notes": "notes", "Details": "details",
          "Category": "category", "Sub-Category": "sub_category", "Amount": "amount",
          "Portfolio": "portfolio", "Property": "property", "Unit": "unit"}

frames = []
for f in sorted(SRC.glob("GeneralLedger*_deidentified.xlsx")):
    raw = pd.read_excel(f, header=None, dtype=str)
    clean = raw.apply(lambda col: col.astype(str).str.replace("﻿", "").str.strip())
    # header row = the row whose cells include both "Date" and "Category"
    hdr = next(i for i, r in clean.iterrows() if {"Date", "Category"} <= set(r))
    df = raw.iloc[hdr + 1:].copy()
    df.columns = list(clean.iloc[hdr])
    missing = set(RENAME) - set(df.columns)
    if missing:
        raise SystemExit(f"{f.name}: missing columns {missing}")
    df = df.rename(columns=RENAME)[list(RENAME.values())]
    df = df[df["date"].astype(str).str.match(r"^\d{2}/\d{2}/\d{4}$")]  # drops footer lines
    df["source_file"] = f.name
    frames.append(df)
    print(f"{f.name}: {len(df)} rows")

for old in OUT.glob("*.csv"):
    old.unlink()                      # remove per-file CSVs from earlier runs
all_rows = pd.concat(frames, ignore_index=True)
all_rows.to_csv(OUT / "ledger_all.csv", index=False)
print(f"wrote {OUT / 'ledger_all.csv'}: {len(all_rows)} rows")
