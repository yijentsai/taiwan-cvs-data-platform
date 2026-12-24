import json
import os
import time
import urllib.request

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, inspect, text
from sqlalchemy.engine import URL

YEAR = "114"
BASE_URL = f"https://www.ris.gov.tw/rs-opendata/api/v1/datastore/ODRP048/{YEAR}"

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


def fetch_page(page):
    api_url = f"{BASE_URL}?page={page}"
    with urllib.request.urlopen(api_url, timeout=30) as response:
        return json.loads(response.read().decode("utf-8"))


# 先抓第 1 頁，知道總共幾頁
first = fetch_page(1)
total_page = int(first["totalPage"])
total_size = int(first["totalDataSize"])
print("總筆數：", total_size, "／總頁數：", total_page)

all_rows = list(first["responseData"])

# 從第 2 頁抓到最後一頁
for page in range(2, total_page + 1):
    payload = fetch_page(page)

    if payload["page"] != str(page):
        raise ValueError(f"要第 {page} 頁，但拿到第 {payload['page']} 頁")

    all_rows.extend(payload["responseData"])
    print(f"第 {page}/{total_page} 頁：{len(payload['responseData'])} 筆")
    time.sleep(1)

df = pd.DataFrame(all_rows)

if len(df) != total_size:
    raise ValueError(f"筆數不符：應該 {total_size}，實際 {len(df)}")

df["load_date"] = pd.Timestamp.today().strftime("%Y-%m-%d")

# 表已存在就清空再寫入，不刪表，這樣 dbt 的 view 不會擋住更新
with engine.begin() as conn:
    conn.execute(text("CREATE SCHEMA IF NOT EXISTS raw"))

    if inspect(conn).has_table("population_district", schema="raw"):
        conn.execute(text("TRUNCATE TABLE raw.population_district"))

    df.to_sql(
        name="population_district",
        con=conn,
        schema="raw",
        if_exists="append",
        index=False,
        method="multi",
        chunksize=1000,
    )

print("寫入完成：", len(df), "列")
