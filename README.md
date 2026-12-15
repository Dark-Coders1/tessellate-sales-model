# Data Engineer case study

Thank you for taking the time to do this. The exercise is a small version of the job itself: raw data from two
business units comes in, and a number that leadership can trust comes out, on a page they can open.

Everything here is fictional. Tessellate Scientific Group, its business units, its customers and all of the
figures were invented for this exercise.

## The ground rules

**Time.** Spend no more than **four hours** of working time, and return your work by **the end of Sunday
13 December 2026**, your local time. Reading this brief, looking through the data and sending us questions does not count
towards the four hours, so do that first and start your clock afterwards.

**There is more here than fits in four hours. That is deliberate.** We want to see what you choose to do first,
what you leave out, and how far you get. Stop at four hours and tell us what you would do next. A smaller
submission whose numbers have been checked beats a broad one whose numbers have not.

**Use AI coding tools.** Claude Code, Codex, or whatever you would use on the job. We expect it and we work
this way ourselves. You are responsible for everything you submit: in the follow-up session you will explain
it and change it live.

**Ask questions.** Send them to agabriel@alchemyag.co.uk, with Chris Schwartz
(cschwartz@alchemyag.com) in copy. Asking good questions is part of the job and never
counts against you. We answer within a few working hours. If you would rather not wait, write down the
assumption you made and carry on.

**Tools.** Use any SQL engine you like (DuckDB on your laptop is fine, Databricks Free Edition if you prefer)
and Python wherever it helps. The front end must stay React and TypeScript.

## The situation

Tessellate Scientific Group makes laboratory consumables. It has grown by acquisition and has two business
units, each on its own ERP:

| Unit | Country | Currency | Data |
|---|---|---|---|
| Ridgeback Analytical Supply | United States | USD | `data/ridgeback/` |
| Wexcombe Labware | United Kingdom | GBP | `data/wexcombe/` |

A replication tool lands each ERP's sales tables as they are. You have those extracts as CSV files, covering
January 2025 to September 2026, plus a few reference files from the finance team in `data/reference/`.
[`data/README.md`](data/README.md) describes the files.

The request comes from the chief executive:

> "I want to see monthly group revenue and margin, by customer and by product family, and I need to be able to
> trust the number. Finance have given you their totals to check against."

That is all the specification there is.

## What we would like you to build

### 1. The model

Take the raw extracts through to a reporting layer: raw, then cleaned, then a dimensional model for sales that
can answer the chief executive's request. Choose a grain you can defend. Add tests for the things that matter.
It should run from a clean checkout with one command, and running it twice should give the same result.

### 2. Three answers

Put these in `ANSWERS.md`, in US dollars:

1. What was **group net revenue for Q3 2026** (July to September), in total and for each unit? How much
   **freight** did the group bill its customers in the same quarter?
2. Who are the **top five group customers by net revenue in 2026 so far** (January to September), and what
   gross margin % does the group make on each?
3. What is **gross margin % by product family** for 2026 so far, and which family's margin has fallen the most
   against the same nine months of 2025?

### 3. The page

`web/` holds a small React app with one page, "Group sales". It was written quickly and has not been reviewed.
Treat it as code you have inherited: you now own it, including anything wrong with it.

Make it show, from **your** model's output:

- group revenue and gross margin % for the period,
- revenue by month,
- a way to switch between the group and each unit.

The app reads `web/public/data/sales_monthly.json`, which stands in for the API over the serving database. The
file there now is sample data. You own the contract for that file: change it if it does not serve the page
well.

### 4. A page of notes

`NOTES.md`, one page, plainly written:

- the assumptions you made, and the questions you would put to the business,
- how you checked your numbers, and anything that does not reconcile,
- what you left out and why, and what you would do next,
- how you used AI: where it helped, and where it was wrong and how you caught it,
- how long you actually spent.

## If you are deciding what to do first

| Priority | Scope |
|---|---|
| **First** | Numbers you would put your name to for the three questions. The page showing group revenue and margin from your model. Your notes. |
| **Then** | Tests on the model. The unit switch on the page. When the data was last loaded, shown on the page. A sensible page when data is missing or fails to load. |
| **If there is time** | A top customers table. Product family breakdown. A front-end test or two. Continuous integration. |

## What to send back

A zip of your Git repository, **including the `.git` folder**, emailed to agabriel@alchemyag.co.uk. We read the
commit history, so commit as you go as you normally would. Leave `node_modules` and any build output out of
the zip to keep it small.

It should contain your model code, `ANSWERS.md`, `NOTES.md`, the updated `web/` app, and a short note on how
to run it all.

## How we assess it

| We look at | Which means |
|---|---|
| Correctness | The numbers are right, and you can show how you know. |
| Judgement and pace | What you chose to do in the time, the assumptions you made, the questions you asked. |
| Data modelling | A model someone else could build the next report on. |
| The front end | The page works, shows the right figures, and the logic lives in the right place. |
| Engineering habits | Version control, tests, a pipeline that can be re-run safely. |
| Working with AI | You direct it and check it. |
| Communication | Someone who is not an engineer can read your notes and know where things stand. |

## What happens next

A 75-minute video call. You walk us through what you built, make a change or two to it live using your own
tools, and talk through a situation you would meet in the role. There is nothing to prepare beyond having your
project running.
