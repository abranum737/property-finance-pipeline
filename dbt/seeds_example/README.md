# Example loan seeds

The real loan seeds (`seeds/loan_terms.csv`, `seeds/loan_balance_checkpoints.csv`,
`seeds/loan_extra_principal.csv`) hold actual mortgage terms, so they are git-ignored.

These files are made-up stand-ins. The loan amounts and rates are invented, but they
produce the same monthly principal-and-interest payments as the sample ledgers, so
every model and test runs the same way.

To use them after cloning:

```bash
cp dbt/seeds_example/loan_*.csv dbt/seeds/
```
