with source as (
    select * from {{ source('raw', 'population_district') }}
),

final as (
    select
        trim(site_id)                         as city_district,
        left(trim(site_id), 3)                as city,
        substring(trim(site_id) from 4)       as district,
        statistic_yyy::int + 1911             as stat_year,
        people_total::int                     as population,
        area::numeric                         as area_km2,
        population_density::numeric           as population_density,
        cast(load_date as date)               as load_date
    from source
    where people_total <> '…'
)

select * from final