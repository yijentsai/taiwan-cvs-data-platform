import os
import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, inspect, text
from sqlalchemy.engine import URL

load_dotenv()

url = URL.create(
    drivername="postgresql+pg8000",
    username=os.getenv("POSTGRES_USER"),
    password=os.getenv("POSTGRES_PASSWORD"),
    host="localhost",
    port=5432,
    database=os.getenv("POSTGRES_DB"),
)
engine = create_engine(url)

column_map = {
    "公司統一編號": "company_id",
    "公司名稱": "company_name",
    "分公司統一編號": "branch_id",
    "分公司名稱": "branch_name",
    "分公司地址": "branch_address",
    "分公司狀態": "branch_status",
    "分公司核准設立日期": "approved_date_roc",
    "分公司最後核准變更日期": "last_changed_date_roc",
}

df = pd.read_csv("cvs_branch.csv", dtype=str, encoding="utf-8-sig")
df = df.rename(columns=column_map)
df["load_date"] = pd.Timestamp.today().strftime("%Y-%m-%d")

# 表已存在就清空再寫入，不刪表，這樣 dbt 的 view 不會擋住更新
with engine.begin() as conn:
    conn.execute(text("CREATE SCHEMA IF NOT EXISTS raw"))

    if inspect(conn).has_table("cvs_branch", schema="raw"):
        conn.execute(text("TRUNCATE TABLE raw.cvs_branch"))

    df.to_sql(
        name="cvs_branch",
        con=conn,
        schema="raw",
        if_exists="append",
        index=False,
        method="multi",
        chunksize=1000,
    )

print("寫入完成：", len(df), "列")
