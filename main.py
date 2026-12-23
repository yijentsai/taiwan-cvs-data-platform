import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.types import NVARCHAR

SERVER = r"DESKTOP-5APQVST\SQLEXPRESS"
DATABASE = "csv_Analytics"

conn_str = (
    f"mssql+pyodbc://@{SERVER}/{DATABASE}"
    "?driver=ODBC+Driver+17+for+SQL+Server"
    "&trusted_connection=yes"
)
engine = create_engine(conn_str)

df = pd.read_csv("cvs_branch.csv", dtype=str, encoding="utf-8-sig")

df["load_date"] = pd.Timestamp.today().strftime("%Y-%m-%d")

df.to_sql(
    name="raw_cvs_branch",
    con=engine,
    schema="dbo",
    if_exists="replace",
    index=False,
    dtype={col: NVARCHAR(200) for col in df.columns},
)

print("寫入完成：", len(df), "列")