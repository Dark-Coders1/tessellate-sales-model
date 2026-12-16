# CLAUDE.md

Take-home assessment: a small sales model (DuckDB + SQL) and a React page for Tessellate Scientific Group.

- Brief: `README.md`
- Data facts and traps: `data/DATA_ANALYSIS.md`
- Every decision, with labels C1–C8 (cleaning) and A1–A8 (assumptions): `DESIGN.md`
- Answers: `ANSWERS.md`. Assumptions, questions, AI use, time: `NOTES.md`

## Commands

```sh
uv run model/build.py              # rebuild DB, run tests, print answers, export web/public/data/sales_monthly.json
cd web && npm install && npm run dev
cd web && npm test && npm run typecheck
```

The build exits 1 if any test in `model/sql/tests/` returns rows.

## Layout

- `model/sql/01_raw.sql` → `02_stg.sql` → `03_mart.sql`: run in filename order
- `model/sql/tests/*.sql`: each test returns only failing rows
- `model/seeds/`: FX override for May 2026, customer merge pairs
- `web/src/lib/`: JSON contract, metrics, formatting. `web/src/pages/SalesOverview.tsx`: the page

## Rules

- Never edit anything in `data/`.
- `DESIGN.md` is the source of truth. If a change breaks a decision there, update `DESIGN.md` in the same commit.
- The finance reconciliation test must stay green: Ridgeback 21/21 months, Wexcombe 20/21 with exactly −6,400.00 at 2026-03.
- Money is `DECIMAL`, never float, until the JSON export.
- Margin % = (costed revenue − cost) ÷ costed revenue. Sum first, then divide. Wexcombe `NS` cost stays NULL.
- Group numbers exclude intercompany; the finance check includes it.
- Running the build twice must give a byte-identical JSON.
- Docs use plain, short sentences; explain any jargon.

## Commits

- One short subject line, imperative, under ~60 characters. No body unless it is needed.
- No `Co-Authored-By` or other AI attribution lines.
