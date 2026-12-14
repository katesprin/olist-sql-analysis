"""Load the Olist Parquet files into DuckDB and run the SQL files in ../sql."""
from pathlib import Path

import duckdb
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
DATA_DIR = ROOT / "data"
SQL_DIR = ROOT / "sql"

TABLES = ["orders", "order_items", "customers", "payments", "reviews",
          "products", "sellers", "category_translation"]


def connect() -> duckdb.DuckDBPyConnection:
    """In-memory DuckDB with raw tables loaded and analysis views created."""
    con = duckdb.connect()
    for table in TABLES:
        con.execute(f"CREATE TABLE {table} AS SELECT * FROM read_parquet('{DATA_DIR / table}.parquet')")
    con.execute((SQL_DIR / "00_create_views.sql").read_text())
    return con


def run(con: duckdb.DuckDBPyConnection, name: str) -> pd.DataFrame:
    """Run sql/<name>.sql (name may omit the .sql suffix) and return a DataFrame."""
    path = SQL_DIR / (name if name.endswith(".sql") else f"{name}.sql")
    return con.execute(path.read_text()).df()


def show_sql(name: str) -> str:
    """Return the text of a query file, for display in the notebook."""
    path = SQL_DIR / (name if name.endswith(".sql") else f"{name}.sql")
    return path.read_text()


if __name__ == "__main__":
    con = connect()
    for path in sorted(SQL_DIR.glob("0[1-9]_*.sql")):
        print(f"\n=== {path.stem} ===")
        print(run(con, path.name).to_string(index=False))
