# /// script
# requires-python = ">=3.10"
# dependencies = ["duckdb"]
# ///
"""One command: rebuild build/tessellate.duckdb from data/, then run the tests and print answers.sql."""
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

con.close()
sys.exit(1 if failed else 0)
