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

ROOT = Path(__file__).resolve().parent.parent
SQL = ROOT / "model" / "sql"
DB = ROOT / "build" / "tessellate.duckdb"

os.chdir(ROOT)  # SQL files read CSVs with paths relative to the repo root
DB.parent.mkdir(exist_ok=True)
DB.unlink(missing_ok=True)  # full rebuild every run
con = duckdb.connect(str(DB))

for f in sorted(SQL.glob("0*.sql")):
    print(f"build {f.name}")
    con.execute(f.read_text())

failed = False
for f in sorted((SQL / "tests").glob("*.sql")):
    rel = con.sql(f.read_text())
    rows = rel.fetchall()
    if rows:
        failed = True
        print(f"FAIL {f.stem}: {len(rows)} failing row(s)")
        print("  " + " | ".join(rel.columns))
        for r in rows:
            print("  " + " | ".join(map(str, r)))
    else:
        print(f"pass {f.stem}")

if not failed:
    for stmt in (SQL / "answers.sql").read_text().split(";"):
        if stmt.strip():
            print("\n" + [l for l in stmt.splitlines() if l.startswith("--")][-1])
            con.sql(stmt).show(max_width=200)

    # Page JSON (DESIGN 5). data_loaded_at = latest sync in the raw data, not the run time, so reruns are byte-identical.
    synced = " union all ".join(
        f"select _fivetran_synced as s from raw.{t}"
        for (t,) in con.sql("select table_name from information_schema.columns "
                            "where table_schema = 'raw' and column_name = '_fivetran_synced' order by 1").fetchall()
    )
    [(loaded_at,)] = con.sql(f"select max(s) from ({synced})").fetchall()  # all values are ISO-8601 UTC 'Z', so text max = time max
    # Round revenue and costed revenue; ns is the remainder so costed + ns = revenue to the cent in every row.
    rel = con.sql("""
        select month, unit,
               round(revenue_usd, 2)                                    as revenue_usd,
               round(costed_revenue_usd, 2)                             as costed_revenue_usd,
               round(cost_usd, 2)                                       as cost_usd,
               round(revenue_usd, 2) - round(costed_revenue_usd, 2)     as ns_revenue_usd,
               fx_unconfirmed
        from mart.agg_sales_monthly order by month, unit""")
    cols = rel.columns
    rows = [{c: float(v) if c.endswith("_usd") else v for c, v in zip(cols, r)} for r in rel.fetchall()]
    out = ROOT / "web" / "public" / "data" / "sales_monthly.json"
    out.write_text(json.dumps({"data_loaded_at": loaded_at, "currency": "USD", "rows": rows}, indent=2) + "\n")
    print(f"\nexport {out.relative_to(ROOT)}: {len(rows)} rows, data_loaded_at {loaded_at}")

con.close()
sys.exit(1 if failed else 0)
