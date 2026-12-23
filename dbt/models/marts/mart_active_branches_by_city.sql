select
    brand,
    channel_type,
    city,
    count(*) as active_branches
from {{ ref('stg_cvs_branch') }}
where status_name = 'Active'
group by brand, channel_type, city