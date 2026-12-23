with branch as (
    select
        *,
        substring(
            replace(replace(trim(branch_address), '巿', '市'), '台', '臺')
            from 4
        ) as address_after_city
    from {{ ref('stg_cvs_branch') }}
),

district as (
    select city, district, city_district
    from {{ ref('stg_population_district') }}
),

-- 方法 1：地址裡有寫行政區
address_match as (
    select b.branch_id, d.district, d.city_district
    from branch b
    join district d
      on b.city = d.city
     and b.address_after_city ~ ('^' || left(d.district, char_length(d.district) - 1) || '[區市鎮鄉]')
),

-- 方法 2：地址沒寫行政區，先把開頭的「XX里XX鄰」去掉
no_district as (
    select
        b.branch_id,
        b.city,
        regexp_replace(
            b.address_after_city,
            '^[^路街道段巷號]{1,4}里([0-9０-９一二三四五六七八九十]+鄰)?',
            ''
        ) as address_for_road
    from branch b
    where b.branch_id not in (select branch_id from address_match)
),

-- 找出地址開頭符合的所有路名
road_candidates as (
    select n.branch_id, r.road, r.district, r.city_district
    from no_district n
    join {{ ref('stg_road_district') }} r
      on n.city = r.city
     and n.address_for_road like r.road || '%'
),

-- 只留最長的路名
longest_road as (
    select branch_id, max(char_length(road)) as road_length
    from road_candidates
    group by branch_id
),

-- 這條路只在 1 個區才採用
road_match as (
    select
        c.branch_id,
        min(c.district)       as district,
        min(c.city_district)  as city_district
    from road_candidates c
    join longest_road l
      on c.branch_id = l.branch_id
     and char_length(c.road) = l.road_length
    group by c.branch_id
    having count(distinct c.district) = 1
)

select
    b.*,
    coalesce(a.district, r.district)            as district,
    coalesce(a.city_district, r.city_district)  as city_district,
    case
        when a.branch_id is not null then 'address'
        when r.branch_id is not null then 'road'
        else 'unknown'
    end as district_source
from branch b
left join address_match a on b.branch_id = a.branch_id
left join road_match r    on b.branch_id = r.branch_id