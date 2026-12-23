with branches as (
    select city_district, brand
    from {{ ref('dim_branch') }}
    where status_name = 'Active'
      and district_source <> 'unknown'
),

districts as (
    select city, district, city_district, population
    from {{ ref('stg_population_district') }}
),

brand_list as (
    select distinct brand from branches
    union all
    select 'All Brands'
),

counts as (
    select city_district, brand, count(*) as active_branches
    from branches
    group by city_district, brand

    union all

    select city_district, 'All Brands', count(*)
    from branches
    group by city_district
)

select
    d.city,
    d.district,
    d.city_district,
    b.brand,
    coalesce(n.active_branches, 0)                                as active_branches,
    d.population,
    round(coalesce(n.active_branches, 0) * 10000.0 / d.population, 2) as stores_per_10k
from districts d
cross join brand_list b
left join counts n
  on d.city_district = n.city_district
 and b.brand = n.brand