# Taiwan Convenience Store Data Platform

This project collects public data about Taiwan's five biggest convenience store and supermarket chains, cleans it, and shows the results in a Tableau dashboard.

## Dashboard Preview

[![Taiwan Convenience Store Dashboard](docs/images/dashboard.png)](https://public.tableau.com/views/Taiwan_Convenience_Store_Dashboard/TaiwanConvenienceStoreMarketDashboard)

Click the image to open the interactive dashboard.

## Business Questions

- Which cities have the most stores for their population?
- What share of stores does each brand have?
- How has the number of new stores changed over the years?

## Key Findings

- **7-ELEVEN is the biggest chain.** It has 51.4% of all active stores in the five chains.
- **Taipei has many stores for its population.** It has 7.61 stores per 10,000 people. The number for all of Taiwan is 5.89, so Taipei is about 29% higher.
- **Lienchiang County ranks first, but its population is very small.** It has 11.01 stores per 10,000 people. Just a few new stores can change this number a lot.

## Data Sources

| Data | Source | Format |
|---|---|---|
| Store registrations for five chains | Ministry of Economic Affairs (data.gov.tw) | CSV |
| Population by district, 2025 (ODRP048) | Ministry of the Interior (ris.gov.tw) | API |
| Road names by district, 2025 (ODRP049) | Ministry of the Interior (ris.gov.tw) | API |

## How It Works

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
    H --> J
    J --> K

    style D fill:#E8F1FB,stroke:#3776AB,color:#222
    style E fill:#DDEAF8,stroke:#4169E1,color:#222
    style S fill:#FFF0EA,stroke:#FF694B,color:#222
    style F fill:#FFF0EA,stroke:#FF694B,color:#222
    style G fill:#FFF0EA,stroke:#FF694B,color:#222
    style H fill:#FFF0EA,stroke:#FF694B,color:#222
    style J fill:#E7F4EA,stroke:#34A853,color:#222
    style K fill:#337553,stroke:#337553,color:#FFF
```

### Tools

| Tool | What it does |
|---|---|
| Python, Pandas, SQLAlchemy | Get the data and load it into the database |
| PostgreSQL 16 | Store the raw and cleaned data |
| Docker Compose | Run PostgreSQL and dbt |
| dbt | Clean the data and build the final tables |
| Google Sheets API | Send the final tables to Google Sheets |
| Tableau Public | Show the dashboard |

### Why I Chose These Tools

**PostgreSQL:** The data is small, so one database is enough. A big data tool like Spark is not needed.

**dbt:** Python only loads the data. All the cleaning rules are in SQL, so they are easy to read and change.

**Google Sheets:** My database runs on my own computer, and Tableau Public cannot connect to it. Google Sheets is a free way to share the final tables.

## Data Tables

| Table | One row is | What it shows |
|---|---|---|
| `dim_branch` | One store | Cleaned store data with its district |
| `mart_store_density_by_city` | One city and one brand | Stores per 10,000 people |
| `mart_store_density_by_district` | One district and one brand | Stores per 10,000 people |
| `mart_branch_openings_by_year` | One city, one brand and one year | New stores each year, and how many are still active |

## Problems I Solved

**Some addresses have no district**

I first look for the district name in the address. If it is not there, I use the road name to find the district. I only use a road name if it belongs to one district. This works for about 98.35% of 22,846 records. The rest are marked as `unknown` because I did not want to guess.

**Some brands have no stores in some cities**

At first, these cities were missing from the table, so their population was not counted. This made the store density too high for some brands. I added a row with 0 stores for every missing city and brand.

**The loading scripts failed the second time**

The scripts deleted and rebuilt each table, but dbt views were using those tables, so PostgreSQL blocked it. Now the scripts empty the table and load the new data, so I can run them again at any time.
