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
    json_rows = [
        {column: float(value) if column.endswith("_usd") else value for column, value in zip(monthly.columns, row)}
        for row in monthly.fetchall()
    ]
    JSON_PATH.write_text(json.dumps({"data_loaded_at": data_loaded_at, "currency": "USD", "rows": json_rows}, indent=2) + "\n")
    print(f"\nexport {JSON_PATH.relative_to(REPO_ROOT)}: {len(json_rows)} rows, data_loaded_at {data_loaded_at}")

db.close()
sys.exit(1 if any_test_failed else 0)
