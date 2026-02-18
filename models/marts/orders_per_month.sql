select
  date_trunc('month', order_date)::date as month,
  count(*) as order_count
from {{ ref('stg_sales_data') }}
group by 1
order by 1
