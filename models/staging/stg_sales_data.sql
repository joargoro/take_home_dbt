with src as (
  select * from {{ ref('sales_data') }}
)

select
  order_id,
  customer_id,
  order_date::date as order_date,

  -- Strict cast (fail fast). If amount is not numeric-clean, this will error.
  amount::numeric as amount
from src
