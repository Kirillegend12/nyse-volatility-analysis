"""
Loads data/processed/Combined_file.csv into the MySQL table stock_data.

Steps:
1. Run sql/00_create_table.sql (drops and recreates stock_data)
2. Read the combined CSV with pandas
3. Append the rows into stock_data
4. Check the row count

Run from anywhere:  python src/load_to_mysql.py
Requires: MySQL running and DB_* credentials in .env (see database.py)
"""

from pathlib import Path

import pandas as pd
from sqlalchemy import text

from database import engine


# Paths are built from this file's location, so the script works
# no matter which folder you run it from
PROJECT_ROOT = Path(__file__).resolve().parent.parent
CREATE_TABLE_SQL = PROJECT_ROOT / "sql" / "00_create_table.sql"
CSV_PATH = PROJECT_ROOT / "data" / "processed" / "Combined_file.csv"


# 1. Create the table

sql_text = CREATE_TABLE_SQL.read_text(encoding="utf-8")

# Remove comment lines, then split into separate statements on ';'
sql_lines = [line for line in sql_text.splitlines() if not line.strip().startswith("--")]
statements = [s.strip() for s in "\n".join(sql_lines).split(";") if s.strip()]

with engine.begin() as conn:
    for statement in statements:
        conn.execute(text(statement))

print("Table stock_data created")


# 2. Read the CSV

df = pd.read_csv(CSV_PATH, parse_dates=["Date"])

print(f"Read {len(df)} rows from {CSV_PATH.name}")


# 3. Load into MySQL
# if_exists="append" keeps the table design from 00_create_table.sql
# ("replace" would let pandas create its own table without the primary key)

df.to_sql("stock_data", engine, if_exists="append", index=False, chunksize=1000)


# 4. Check the row count

with engine.connect() as conn:
    loaded = conn.execute(text("SELECT COUNT(*) FROM stock_data")).scalar()

status = "OK" if loaded == len(df) else "MISMATCH"
print(f"Loaded {loaded} rows into stock_data (expected {len(df)}) - {status}")
