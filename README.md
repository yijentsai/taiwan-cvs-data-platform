# Taiwan Convenience Store Data Platform

An end-to-end data pipeline that collects Taiwan's convenience store branch registrations and district population data, models them with dbt, and visualizes store density and brand trends in Tableau Public.

**Dashboard:** [View on Tableau Public](https://public.tableau.com/views/Taiwan_Convenience_Store_Dashboard/TaiwanConvenienceStoreMarketDashboard)


## Business Questions

- How dense are convenience store branches across Taiwan's 22 cities and counties?
- How does each chain's share compare nationally?
- How have branch registrations changed over time?

## Data Sources

- **Business registration data** (經濟部商業司): branch registrations for 7-ELEVEN, FamilyMart, Hi-Life, OK Mart and PX Mart
- **Population by district** (內政部 RIS, ODRP048)
- **Road names by district** (內政部 RIS, ODRP049), used to match branch addresses to districts

## Architecture

```
CSV + RIS API
   → Python (pandas, SQLAlchemy)
   → PostgreSQL 16 (Docker): raw schema
   → dbt: staging and marts (analytics schema)
   → Google Sheets
   → Tableau Public
```

## Tech Stack

Python · PostgreSQL · Docker · dbt · Google Sheets API · Tableau

## Data Modeling

- **Staging:** clean and standardize raw tables; split city and district from address fields
- **Marts:**
  - `dim_branch`: assigns each branch to a district, first from its address, then by matching road names
  - `mart_store_density_by_city` / `_by_district`: branches per 10,000 residents, densified across all brand × area combinations so no combination is missing
  - `mart_branch_openings_by_year`: registrations by year, with a flag for branches still active
- **Seeds:** `city_codes.csv` maps Chinese city names to English names and ISO codes

## Data Quality

- Unique and not-null tests on keys; accepted values on district source
- Districts are unknown for about 1.65% of branches after address and road matching
- Missing brand × area combinations were a bug that understated denominators; fixed with a dbt cross join

## Running the Project

```bash
docker compose up -d postgres
python load_population.py
python load_roads.py
python load_raw.py
docker compose run --rm dbt build
python export_to_sheets.py
```

Create a `.env` file with `POSTGRES_PASSWORD`, `GOOGLE_SHEET_ID` and `GOOGLE_CREDENTIALS_PATH`. Do not commit it or the Google service account key.

## Data Limitations

- Registration data shows branches registered, not confirmed open stores; closures are not always reflected.
- Density is based on registered residents, so small districts can show volatile ratios.
- PX Mart is a supermarket, included for comparison.

## Future Improvements

- Monthly refresh with GitHub Actions and a Postgres service container
- District-level map using GeoJSON
- Business insights and analysis write-up
