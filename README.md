# AHRMS Database - Animal Harassment Records Management System

Group XI | Database Administration | PUP BSIT

Members: A Jose, Justin Gabriel - Bajada, Michael - Murillo, Jan Manuel - Sajuela, Renz Kerby - Reyes, Danly

All data in this repo is **synthetic (fictional)**. Demo password for every user: `Password123!`

## Repository layout

| Path | What it is |
|---|---|
| `sql/01_schema.sql` | Creates the `ahrms` database and 9 tables (drops `ahrms` first!) |
| `sql/02_seed_data.sql` | Loads the synthetic data |
| `sql/03_queries.sql` | Our problem statements, code, and outputs (add yours here) |
| `data/csv/` | One CSV per table (UTF-8) |
| `data/ahrms_seed_data.xlsx` | Same data, one sheet per table |

## Setup (MySQL Workbench, MySQL 8.0.31+)

1. Open and run `sql/01_schema.sql`
2. Open and run `sql/02_seed_data.sql`
3. Check: `USE ahrms; SELECT COUNT(*) FROM incidents;` -> 60

## Team rules

- Do **not** edit `01_schema.sql` or `02_seed_data.sql` directly. Tell the group first.
- Put your own queries, procedures, triggers and views in `sql/03_queries.sql` (or your own file, e.g. `sql/03_renz.sql`).
- Never re-run `01_schema.sql` after creating your own objects: it wipes the database.

