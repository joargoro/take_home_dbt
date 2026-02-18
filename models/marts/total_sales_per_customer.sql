select
  customer_id,
  sum(amount) as total_sales
from {{ ref('stg_sales_data') }}
group by customer_id
