# /// script
# requires-python = ">=3.10"
# dependencies = ["duckdb"]
# ///
"""One command: rebuild build/tessellate.duckdb from data/, run the tests, print answers.sql, export the page JSON."""
import json
import os
import sys
from pathlib import Path

import duckdb

REPO_ROOT = Path(__file__).resolve().parent.parent
SQL_DIR = REPO_ROOT / "model" / "sql"
DB_PATH = REPO_ROOT / "build" / "tessellate.duckdb"
JSON_PATH = REPO_ROOT / "web" / "public" / "data" / "sales_monthly.json"

os.chdir(REPO_ROOT)  # SQL files read CSVs with paths relative to the repo root
DB_PATH.parent.mkdir(exist_ok=True)
DB_PATH.unlink(missing_ok=True)  # full rebuild every run
db = duckdb.connect(str(DB_PATH))

for model_file in sorted(SQL_DIR.glob("0*.sql")):
    print(f"build {model_file.name}")
    db.execute(model_file.read_text())

any_test_failed = False
for test_file in sorted((SQL_DIR / "tests").glob("*.sql")):
    result = db.sql(test_file.read_text())
    failing_rows = result.fetchall()
    if failing_rows:
        any_test_failed = True
        print(f"FAIL {test_file.stem}: {len(failing_rows)} failing row(s)")
        print("  " + " | ".join(result.columns))
        for row in failing_rows:
            print("  " + " | ".join(map(str, row)))
    else:
        print(f"pass {test_file.stem}")

if not any_test_failed:
    for statement in (SQL_DIR / "answers.sql").read_text().split(";"):
        if statement.strip():
            title = [line for line in statement.splitlines() if line.startswith("--")][-1]
            print("\n" + title)
            db.sql(statement).show(max_width=200)

    # Page JSON (DESIGN 5). data_loaded_at = latest sync in the raw data, not the run time, so reruns are byte-identical.
    synced_tables = db.sql("select table_name from information_schema.columns "
                           "where table_schema = 'raw' and column_name = '_fivetran_synced' order by 1").fetchall()
    all_sync_times = " union all ".join(
        f"select _fivetran_synced as synced_at from raw.{table_name}" for (table_name,) in synced_tables
    )
    [(data_loaded_at,)] = db.sql(f"select max(synced_at) from ({all_sync_times})").fetchall()  # all values are ISO-8601 UTC 'Z', so text max = time max
    # Round revenue and costed revenue; ns is the remainder so costed + ns = revenue to the cent in every row.
    monthly = db.sql("""
        select month, unit,
               round(revenue_usd, 2)                                    as revenue_usd,
               round(costed_revenue_usd, 2)                             as costed_revenue_usd,
               round(cost_usd, 2)                                       as cost_usd,
               round(revenue_usd, 2) - round(costed_revenue_usd, 2)     as ns_revenue_usd,
               fx_unconfirmed
        from mart.agg_sales_monthly order by month, unit""")
    # Customer table on the page: latest year to date, one row per unit + group customer, additive amounts only.
    # Same rules as Q2 in answers.sql: intercompany out, NS lines out of the margin (A1, A5, A6).
    [(year_from, year_to)] = db.sql("select left(max(month), 4) || '-01', max(month) from mart.fct_sales_line").fetchall()
    customers = db.sql(f"""
        select sale.unit, customer.group_customer_id, customer.group_customer_name,
               round(sum(sale.net_usd), 2)                                        as revenue_usd,
               round(coalesce(sum(sale.net_usd) filter (sale.has_cost), 0), 2)    as costed_revenue_usd,
               round(coalesce(sum(sale.cost_usd), 0), 2)                          as cost_usd
        from mart.fct_sales_line sale
        join mart.dim_customer customer using (unit, customer_key)
        where not sale.is_intercompany and sale.month between '{year_from}' and '{year_to}'
        group by all order by customer.group_customer_id, sale.unit""")

    def json_rows(result):
        return [
            {column: float(value) if column.endswith("_usd") else value for column, value in zip(result.columns, row)}
            for row in result.fetchall()
        ]

    monthly_rows, customer_rows = json_rows(monthly), json_rows(customers)
    JSON_PATH.write_text(json.dumps({
        "data_loaded_at": data_loaded_at, "currency": "USD", "rows": monthly_rows,
        "customers": {"from": year_from, "to": year_to, "rows": customer_rows},
    }, indent=2) + "\n")
    print(f"\nexport {JSON_PATH.relative_to(REPO_ROOT)}: {len(monthly_rows)} monthly rows, "
          f"{len(customer_rows)} customer rows ({year_from} to {year_to}), data_loaded_at {data_loaded_at}")

db.close()
sys.exit(1 if any_test_failed else 0)
