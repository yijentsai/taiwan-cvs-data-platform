# Taiwan Convenience Store Data Platform

An end-to-end data pipeline that integrates government business registration records, population statistics, and geographic reference data to analyze retail branch distribution across Taiwan.

The platform consolidates multiple public datasets into a PostgreSQL data warehouse, applies modular transformations and data quality tests using dbt, and delivers analytics-ready datasets to Tableau Public through the Google Sheets API.

## Dashboard Preview

[![Taiwan Convenience Store Dashboard](docs/images/dashboard.png)](https://public.tableau.com/views/Taiwan_Convenience_Store_Dashboard/TaiwanConvenienceStoreMarketDashboard)

## Business Questions

- How does branch density vary across Taiwan after adjusting for population?
- How concentrated is the distribution of registered branches among major retail chains?
- How have branch registrations changed over time?

## Key Findings

- **Brand concentration** — 7-ELEVEN accounts for approximately 51.4% of active registered branches across the five selected retail chains.
- **Regional distribution** — Taipei City has 7.61 registered branches per 10,000 residents, approximately 29% above the nationwide rate of 5.89.
- **Population effects** — Lienchiang County records the highest branch density at 11.01 per 10,000 residents. Its relatively small population makes the metric sensitive to changes in branch counts.

> Figures count registered branches, which may differ from stores currently open.

## Data Sources

| Dataset | Provider | Format |
|---|---|---|
| Branch registrations of five retail chains | Ministry of Economic Affairs (data.gov.tw) | CSV |
| Population by district (ODRP048, 2025) | Ministry of the Interior (ris.gov.tw) | REST API |
| Road names by district (ODRP049, 2025) | Ministry of the Interior (ris.gov.tw) | REST API, paginated |

## System Architecture

```mermaid
flowchart TD
    subgraph Sources["Data Sources"]
        A[Business Registration CSV]
        B[Population API]
        C[Road Reference API]
    end

    subgraph Ingestion["Data Ingestion"]
        D[Python · Pandas · SQLAlchemy]
    end

    subgraph Storage["Data Warehouse"]
        E[(PostgreSQL 16 · Raw)]
    end

    subgraph Transformation["dbt Transformation"]
        F[Staging Models]
        S[City Codes Seed]
        G[Branch Dimension]
        H[Analytics Marts]
        I[Data Quality Tests]
    end

    subgraph Delivery["Data Delivery"]
        J[Google Sheets API]
        K[Tableau Public]
    end

    A --> D
    B --> D
    C --> D
    D --> E
    E --> F
    F --> G
    G --> H
    F --> H
    S --> H
    F -.-> I
    G -.-> I
    H -.-> I
    H --> J
    J --> K

    style D fill:#E8F1FB,stroke:#3776AB,color:#222
    style E fill:#DDEAF8,stroke:#4169E1,color:#222
    style S fill:#FFF0EA,stroke:#FF694B,color:#222
    style F fill:#FFF0EA,stroke:#FF694B,color:#222
    style G fill:#FFF0EA,stroke:#FF694B,color:#222
    style H fill:#FFF0EA,stroke:#FF694B,color:#222
    style I fill:#FFF6DD,stroke:#D8A12C,color:#222
    style J fill:#E7F4EA,stroke:#34A853,color:#222
    style K fill:#337553,stroke:#337553,color:#FFF
```

### Technology Stack

| Layer | Technology | Responsibility |
|---|---|---|
| Ingestion | Python, Pandas, SQLAlchemy | Extract and load government datasets |
| Storage | PostgreSQL 16 | Store raw and transformed data |
| Infrastructure | Docker Compose | Run PostgreSQL and dbt in containers |
| Transformation | dbt | Build modular SQL models and manage dependencies |
| Data Quality | dbt Tests | Check keys, nulls and accepted values |
| Data Delivery | Google Sheets API | Export aggregated analytical datasets |
| Visualization | Tableau Public | Deliver interactive business dashboards |

### Architecture Decisions

**PostgreSQL as the analytical warehouse**

The current data volume can be processed efficiently using a relational database. PostgreSQL supports the required joins, aggregations, and address matching without introducing unnecessary distributed computing infrastructure.

**SQL-based transformations with dbt**

Transformation logic is separated from Python ingestion scripts. This allows business rules to be maintained as modular, version-controlled SQL models with explicit dependencies and automated tests.

**Google Sheets as a serving layer**

Aggregated datasets are exported through the Google Sheets API, allowing Tableau Public to consume analytical results without requiring direct access to the local PostgreSQL instance.

## Data Modeling

| Model | Grain | Purpose |
|---|---|---|
| `dim_branch` | One row per branch | Cleaned branch data with an assigned district |
| `mart_store_density_by_city` | City × brand | Branches per 10,000 residents |
| `mart_store_density_by_district` | District × brand | Branches per 10,000 residents |
| `mart_branch_openings_by_year` | City × brand × year | Registrations by year and how many remain active |

## Engineering Challenges

**Assigning districts to incomplete addresses**

Some registered addresses omit the district. `dim_branch` first looks for a district name in the address, then matches the longest road name against the official road list. A road match is accepted only when that road belongs to a single district. This assigns a district to about 98.35% of 22,846 records; the rest are labeled `unknown` instead of being guessed.

**Keeping zero-store combinations**

Some chains have no branches in some cities. Without those rows, a chain's population denominator was too small and its density was overstated. A cross join of every area and brand keeps the zeros in the calculation.

## Data Quality

16 dbt tests cover unique keys, required fields and accepted values. Known source issues, such as addresses with no identifiable district, raise warnings and do not stop the build.

## Getting Started

Requirements: Python 3, Docker, and a Google service account with edit access to the target Google Sheet.

1. Copy `.env.example` to `.env` and fill in the values.
2. Download the branch registration CSV from data.gov.tw and save it as `cvs_branch.csv` in the project root.
3. Run the pipeline:

```bash
pip install -r requirements.txt
docker compose up -d postgres

python load_raw.py
python load_population.py
python load_roads.py

docker compose run --rm dbt build
python export_to_sheets.py
```
