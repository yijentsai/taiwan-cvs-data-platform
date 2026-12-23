with source as (

    select * from {{ source('raw', 'cvs_branch') }}

),

cleaned as (

    select
        company_id,
        company_name,
        case company_id
            when '22555003' then '7-ELEVEN'
            when '23060248' then 'FamilyMart'
            when '23285582' then 'Hi-Life'
            when '22853565' then 'OK Mart'
            when '16740494' then 'PX Mart'
        end as brand,
        case when company_id = '16740494'
             then 'Supermarket'
             else 'Convenience Store'
        end as channel_type,

        branch_id,
        branch_name,
        branch_address,

        left(trim(branch_address), 3) as city_raw,
        replace(replace(left(trim(branch_address), 3), '巿', '市'), '台', '臺') as city_clean,

        branch_status as status_code,
        case branch_status
            when '01' then 'Active'
            when '02' then 'Suspended'
            when '03' then 'Dissolved'
            when '06' then 'Revoked'
        end as status_name,

        nullif(trim(approved_date_roc), '') as approved_roc,
        nullif(trim(last_changed_date_roc), '') as last_changed_roc,

        cast(load_date as date) as load_date

    from source

)

select
    company_id,
    company_name,
    brand,
    channel_type,
    branch_id,
    branch_name,
    branch_address,
    city_raw,
    case city_clean
        when '臺北縣' then '新北市'
        when '臺中縣' then '臺中市'
        when '臺南縣' then '臺南市'
        when '高雄縣' then '高雄市'
        when '桃園縣' then '桃園市'
        when '彰化市' then '彰化縣'
        when '苗栗市' then '苗栗縣'
        else city_clean
    end as city,
    status_code,
    status_name,
    make_date(
        left(approved_roc, 3)::int + 1911,
        substring(approved_roc, 4, 2)::int,
        right(approved_roc, 2)::int
    ) as approved_date,
    make_date(
        left(last_changed_roc, 3)::int + 1911,
        substring(last_changed_roc, 4, 2)::int,
        right(last_changed_roc, 2)::int
    ) as last_changed_date,
    load_date
from cleaned