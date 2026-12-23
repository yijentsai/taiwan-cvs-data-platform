select
    brand,
    channel_type,
    city,
    extract(year from approved_date)::int as open_year,
    count(*) as branches_opened,
    count(*) filter (where status_name = 'Active') as still_active
from {{ ref('stg_cvs_branch') }}
where approved_date is not null
group by brand, channel_type, city, open_year