{{ config(
    materialized='incremental',
    unique_key='month'
) }}

select
  month,
  sum(order_count) as order_count
from {{ ref('orders_per_month') }}

{% if is_incremental() %}
where month > coalesce((select max(month) from {{ this }}), date '1900-01-01')
{% endif %}

group by month
order by month
