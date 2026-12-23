# Taiwan Convenience Store Data Platform

An end-to-end data pipeline that integrates government business registration records, population statistics, and geographic reference data to analyze retail branch distribution across Taiwan.

The platform consolidates multiple public datasets into a PostgreSQL data warehouse, applies modular transformations and data quality tests using dbt, and delivers analytics-ready datasets to Tableau Public through the Google Sheets API.

[![Tableau Dashboard](https://img.shields.io/badge/Tableau-Interactive_Dashboard-337553?style=for-the-badge&logo=tableau&logoColor=white)](https://public.tableau.com/views/Taiwan_Convenience_Store_Dashboard/TaiwanConvenienceStoreMarketDashboard)

![Python](https://img.shields.io/badge/Python-3776AB?style=flat&logo=python&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=flat&logo=postgresql&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat&logo=docker&logoColor=white)
![dbt](https://img.shields.io/badge/dbt-FF694B?style=flat&logo=dbt&logoColor=white)
![Google Sheets](https://img.shields.io/badge/Google_Sheets-34A853?style=flat&logo=googlesheets&logoColor=white)
![Tableau](https://img.shields.io/badge/Tableau-E97627?style=flat&logo=tableau&logoColor=white)

## Dashboard Preview

[![Taiwan Convenience Store Dashboard](docs/images/dashboard.png)](https://public.tableau.com/views/Taiwan_Convenience_Store_Dashboard/TaiwanConvenienceStoreMarketDashboard)

## Project Highlights

| Metric | Result |
|---|---:|
| Branch registration records processed | 22,846 |
| Active registered branches | 13,730 |
| Retail chains covered | 5 |
| Cities and counties covered | 22 |
| District identification rate | ~98.35% |
| Registered branches per 10,000 residents | 5.89 |

## Business Context

Comparing retail networks using branch counts alone can lead to misleading conclusions, particularly across regions with different population sizes.

This project combines business registration records with population data to provide a consistent basis for evaluating regional coverage, brand concentration, and historical registration trends.

The dashboard supports three primary business questions:

- How does branch density vary across Taiwan after adjusting for population?
- How concentrated is the distribution of registered branches among major retail chains?
- How have branch registrations changed over time?

## Key Findings

- **Brand concentration** — 7-ELEVEN accounts for approximately 51.4% of active registered branches across the five selected retail chains.
- **Regional distribution** — Taipei City has 7.61 registered branches per 10,000 residents, approximately 29% above the national average of 5.89.
- **Population effects** — Lienchiang County records the highest branch density at 11.01 per 10,000 residents. Its relatively small population makes the metric sensitive to changes in branch counts.

These findings provide a starting point for regional market research. Further evaluation of expansion opportunities would require additional indicators such as consumer spending, foot traffic, and commercial rental costs.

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
    G -.-> I
    H -.-> I
    H --> J
    J --> K

    style D fill:#E8F1FB,stroke:#3776AB,color:#222
    style E fill:#DDEAF8,stroke:#4169E1,color:#222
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
| Infrastructure | Docker Compose | Manage reproducible database and dbt environments |
| Transformation | dbt | Build modular SQL models and manage dependencies |
| Data Quality | dbt Tests | Validate data integrity and business rules |
| Data Delivery | Google Sheets API | Export aggregated analytical datasets |
| Visualization | Tableau Public | Deliver interactive business dashboards |

### Architecture Decisions

**PostgreSQL as the analytical warehouse**

The current data volume can be processed efficiently using a relational database. PostgreSQL supports the required joins, aggregations, and geographic transformations without introducing unnecessary distributed computing infrastructure.

**SQL-based transformations with dbt**

Transformation logic is separated from Python ingestion scripts. This allows business rules to be maintained as modular, version-controlled SQL models with explicit dependencies and automated tests.

**Google Sheets as a serving layer**

Aggregated datasets are exported through the Google Sheets API, allowing Tableau Public to consume analytical results without requiring direct access to the local PostgreSQL instance.

## Engineering Challenges & Solutions

### 1. Geographic Data Resolution

Government registration records contain inconsistent address formats, legacy administrative names, and non-standard Chinese characters.

These inconsistencies make direct joins between branch registrations and population datasets unreliable.

#### Address standardization

| Original Value | Standardized Value | Issue |
|---|---|---|
| 臺北巿 | 臺北市 | Non-standard Unicode character |
| 台北市 | 臺北市 | Alternative character representation |
| 臺北縣 | 新北市 | Administrative restructuring |
| 臺中縣 | 臺中市 | Administrative restructuring |
| 桃園縣 | 桃園市 | Administrative restructuring |

#### District matching strategy

A two-stage geographic resolution process was implemented.

```mermaid
flowchart TD
    A[Raw Branch Address] --> B[Normalize Address]
    B --> C{District Identified?}
    C -->|Yes| D[Direct Address Match]
    C -->|No| E[Road Reference Lookup]
    E --> F{District Resolved?}
    F -->|Yes| G[Road Name Match]
    F -->|No| H[Unknown District]
    D --> I[Branch Dimension]
    G --> I
    H --> I

    style D fill:#E5F3E8,stroke:#337553,color:#222
    style G fill:#E5F3E8,stroke:#337553,color:#222
    style H fill:#FFF0DE,stroke:#E69F36,color:#222
    style I fill:#337553,stroke:#337553,color:#FFF
```

Unresolved records are retained and classified as unknown to preserve record counts and make geographic data quality measurable.

**Result:** Approximately 98.35% of branch records were successfully assigned to a district.

### 2. Preventing Population Denominator Bias

During validation, missing brand and geographic combinations were identified in the aggregated datasets.

When a brand had no registered branches in a district, the district was excluded from the aggregation. This also excluded its population from the denominator, potentially overstating branch density.

For example:

| Brand | District | Branches | Population |
|---|---|---:|---:|
| Brand A | District 1 | 10 | 20,000 |
| Brand A | District 2 | 0 | 30,000 |
| Brand A | District 3 | 5 | 10,000 |

*Illustrative data.*

Excluding District 2 would produce a density of 5.0 branches per 10,000 residents instead of the correct value of 2.5.

To resolve this issue, a complete set of brand and geographic combinations was generated using a `CROSS JOIN`, followed by a `LEFT JOIN` to aggregated branch counts.

The following simplified SQL illustrates the modeling approach.

```sql
SELECT
    b.brand,
    d.city,
    d.district,
    COALESCE(s.active_branches, 0) AS active_branches,
    d.population
FROM brands AS b
CROSS JOIN districts AS d
LEFT JOIN branch_counts AS s
    ON b.brand = s.brand
    AND d.city = s.city
    AND d.district = s.district
```

**Result:** Districts with zero registered branches remain represented in the analytical dataset, ensuring consistent population coverage across brand comparisons.

### 3. Preserving Source Data Integrity

Business registration identifiers and status codes contain leading zeros that can be lost through automatic data type conversion.

| Source Value | Incorrect Conversion |
|---|---|
| `00000716` | `716` |
| `01` | `1` |
| `0870908` | `870908` |

The ingestion pipeline explicitly reads source fields as strings to preserve their original representation.

```python
df = pd.read_csv(
    "cvs_branch.csv",
    dtype=str,
    encoding="utf-8-sig"
)
```

Data type conversion is handled downstream in the staging layer, where transformation rules can be maintained and validated consistently.

### 4. Standardizing Local Date Formats

Business registration dates are provided in the Republic of China (ROC) calendar format.

The staging layer converts these values into standard Gregorian dates for time-series analysis.

| Source Date | Standardized Date |
|---|---|
| `1131001` | `2024-10-01` |
| `0870908` | `1998-09-08` |
| Whitespace | `NULL` |

This ensures that registration dates can be consistently used in SQL aggregations and Tableau visualizations.

## Data Modeling

The project follows a layered ELT architecture, separating source ingestion from data standardization and analytical modeling.

### Raw Layer

Preserves source records before applying business transformations.

- Business registration records
- District population statistics
- Road reference data
- Ingestion metadata

### Staging Layer

Standardizes source data into consistent analytical structures.

- Normalize geographic names and address formats
- Convert ROC dates into Gregorian dates
- Map company identifiers to retail brands
- Standardize branch registration statuses
- Classify convenience stores and supermarkets

### Analytics Marts

| Model | Grain | Purpose |
|---|---|---|
| `dim_branch` | One row per branch | Consolidated branch attributes and geographic matching |
| `mart_store_density_by_city` | City × Brand | Regional branch density analysis |
| `mart_store_density_by_district` | District × Brand | District-level coverage analysis |
| `mart_branch_openings_by_year` | Annual registration cohorts | Historical branch registration analysis |

### Reference Data

The `city_codes.csv` dbt seed provides standardized geographic mappings between Chinese city names, English names, and ISO subdivision codes.

## Metric Definitions

| Metric | Definition |
|---|---|
| Active Registered Branches | Branch registrations with status code `01` |
| Branch Density | Active registered branches per 10,000 residents |
| Brand Share | Active registered branches of a brand divided by total active registered branches across the selected chains |
| Geographic Coverage | Number of cities and counties with active registered branches |
| Annual Registrations | Branches grouped by their original registration approval year |
| Currently Active by Registration Year | Registrations from each year that remain active in the current dataset |

### Branch Density

```sql
active_branches * 10000.0 / NULLIF(population, 0)
```

Population is counted once per geographic area when calculating aggregate density. Pre-aggregated `All Brands` records must be handled separately from individual brand records to prevent double counting.

## Data Quality

Data validation is integrated into the dbt transformation workflow.

| Test | Validation Objective |
|---|---|
| `unique` | Detect duplicate identifiers |
| `not_null` | Identify missing required keys |
| `accepted_values` | Validate district matching classifications |

Additional data quality checks and modeling considerations include:

- Preservation of leading zeros in registration identifiers
- Consistent geographic naming conventions
- Retention of unresolved geographic records
- Complete brand and geographic combinations
- Prevention of population double counting

Run the dbt models and associated tests:

```bash
docker compose run --rm dbt build
```

## Data Sources

| Dataset | Provider | Purpose |
|---|---|---|
| [Business Registration Records](https://data.gov.tw/dataset/32086) | Ministry of Economic Affairs | Branch registrations, addresses and registration statuses |
| District Population (`ODRP048`) | Ministry of the Interior | Population-based density calculations |
| Road Reference Data (`ODRP049`) | Ministry of the Interior | District identification and address matching |

The business registration dataset covers five retail chains.

| Brand | Retail Channel |
|---|---|
| 7-ELEVEN | Convenience Store |
| FamilyMart | Convenience Store |
| Hi-Life | Convenience Store |
| OK Mart | Convenience Store |
| PX Mart | Supermarket |

## Data Limitations

The following considerations should be taken into account when interpreting the results.

- Business registration records may not represent the complete physical store network, particularly for franchised locations.
- PX Mart is included as a supermarket comparison brand.
- Brand share represents the distribution of registered branches within the selected dataset, rather than revenue-based market share.
- Registration approval dates may differ from actual store opening dates.
- Historical registration cohorts cannot reconstruct historical operating status without periodic snapshots.
- Approximately 1.65% of branch records remain unresolved at the district level.
- Population-based density does not directly measure commercial demand or store profitability.

## Getting Started

### Prerequisites

- Python
- Docker Desktop
- Docker Compose
- Google Cloud service account with Google Sheets API access
- PostgreSQL environment configuration

### Environment Configuration

Configure the PostgreSQL connection using a local `.env` file.

```env
POSTGRES_USER=cvs_user
POSTGRES_PASSWORD=your_password
POSTGRES_DB=cvs_dw
```

Google service account credentials and environment variables should be stored outside version control.

### 1. Start PostgreSQL

```bash
docker compose up -d postgres
```

### 2. Ingest Source Data

```bash
python load_population.py
python load_roads.py
python load_raw.py
```

### 3. Build and Validate dbt Models

```bash
docker compose run --rm dbt build
```

### 4. Export Analytics Marts

```bash
python export_to_sheets.py
```

The resulting datasets are exported to Google Sheets for consumption by Tableau Public.

## Future Improvements

| Enhancement | Objective |
|---|---|
| Historical Snapshots | Track monthly changes in branch registration status |
| Incremental Loading | Reduce unnecessary full-table reloads |
| Apache Airflow | Automate pipeline scheduling, dependencies and retries |
| ETL Monitoring | Track execution times, row counts and pipeline failures |
| GitHub Actions | Automate model validation and regression testing |
| Cloud Deployment | Evaluate deployment using AWS-managed infrastructure |

## Author

**Yi-Jen Tsai (Melody)**

Data Engineer | SQL · Python · Data Modeling · Business Intelligence

[GitHub](https://github.com/Melody-boop-gif) · [Tableau Dashboard](https://public.tableau.com/views/Taiwan_Convenience_Store_Dashboard/TaiwanConvenienceStoreMarketDashboard)
