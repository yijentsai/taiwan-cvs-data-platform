import os
from decimal import Decimal

import gspread
import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine
from sqlalchemy.engine import URL

load_dotenv()

SHEET_ID = os.getenv("GOOGLE_SHEET_ID")
CREDENTIALS_PATH = os.getenv("GOOGLE_CREDENTIALS_PATH")

# 分頁名稱 : 要匯出的 mart 表
TABLES = {
    "store_density_by_city": "analytics.mart_store_density_by_city",
    "store_density_by_district": "analytics.mart_store_density_by_district",
    "branch_openings_by_year": "analytics.mart_branch_openings_by_year",
    "active_branches_by_city": "analytics.mart_active_branches_by_city",
}

url = URL.create(
    drivername="postgresql+pg8000",
    username=os.getenv("POSTGRES_USER"),
    password=os.getenv("POSTGRES_PASSWORD"),
    host="localhost",
    port=5432,
    database=os.getenv("POSTGRES_DB"),
)
engine = create_engine(url)


def to_cell(value):
    """把資料庫的值轉成 Google Sheets 看得懂的格式"""
    if pd.isna(value):
        return ""
    if isinstance(value, Decimal):
        return float(value)
    if hasattr(value, "item"):
        return value.item()
    return value


gc = gspread.service_account(filename=CREDENTIALS_PATH)
spreadsheet = gc.open_by_key(SHEET_ID)
existing_sheets = [ws.title for ws in spreadsheet.worksheets()]

for sheet_name, table in TABLES.items():
    df = pd.read_sql(f"select * from {table}", engine)

    rows = [df.columns.tolist()]
    for row in df.itertuples(index=False):
        rows.append([to_cell(v) for v in row])

    if sheet_name in existing_sheets:
        ws = spreadsheet.worksheet(sheet_name)
        ws.clear()
    else:
        ws = spreadsheet.add_worksheet(title=sheet_name, rows=1, cols=1)

    ws.resize(rows=len(rows), cols=len(df.columns))
    ws.update(rows)

    print(f"{sheet_name}：寫入 {len(df)} 筆")

print("全部完成")