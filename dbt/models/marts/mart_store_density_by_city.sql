with branches as (
    select city, brand
    from {{ ref('dim_branch') }}
    where status_name = 'Active'
),

population as (
    select city, sum(population) as population
    from {{ ref('stg_population_district') }}
    group by city
),

-- 所有品牌 + All Brands
brand_list as (
    select distinct brand from branches
    union all
    select 'All Brands'
),

counts as (
    select city, brand, count(*) as active_branches
    from branches
    group by city, brand

    union all

    select city, 'All Brands', count(*)
    from branches
    group by city
)

select
    p.city,
    c.city_en,
    c.city_code,
    b.brand,
    coalesce(n.active_branches, 0)                                as active_branches,
    p.population,
    round(coalesce(n.active_branches, 0) * 10000.0 / p.population, 2) as stores_per_10k
from population p
cross join brand_list b
left join counts n
  on p.city = n.city
 and b.brand = n.brand
join {{ ref('city_codes') }} c
  on p.city = c.city