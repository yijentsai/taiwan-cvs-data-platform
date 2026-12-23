with source as (
    select * from {{ source('raw', 'road_district') }}
),

final as (
    select distinct
        left(trim(site_id), 3)            as city,
        substring(trim(site_id) from 4)   as district,
        trim(site_id)                     as city_district,
        trim(road)                        as road
    from source
    where trim(road) <> ''
)

select * from final