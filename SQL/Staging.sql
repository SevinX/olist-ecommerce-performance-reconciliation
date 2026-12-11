-- olist_stg harus satu region dengan olist_raw
-- kolom tanggal di-cast via string dulu karena bisa kebaca STRING atau DATETIME saat upload

create or replace table olist_stg.stg_orders as
select
  trim(order_id) as order_id,
  trim(customer_id) as customer_id,
  lower(trim(order_status)) as order_status,
  safe_cast(cast(order_purchase_timestamp as string) as timestamp) as order_purchase_timestamp,
  safe_cast(cast(order_approved_at as string) as timestamp) as order_approved_at,
  safe_cast(cast(order_delivered_carrier_date as string) as timestamp) as order_delivered_carrier_date,
  safe_cast(cast(order_delivered_customer_date as string) as timestamp) as order_delivered_customer_date,
  safe_cast(cast(order_estimated_delivery_date as string) as timestamp) as order_estimated_delivery_date
from olist_raw.olist_orders_dataset;

create or replace table olist_stg.stg_order_items as
select
  trim(order_id) as order_id,
  safe_cast(order_item_id as int64) as order_item_id,
  trim(product_id) as product_id,
  trim(seller_id) as seller_id,
  safe_cast(cast(shipping_limit_date as string) as timestamp) as shipping_limit_date,
  safe_cast(price as numeric) as price,
  safe_cast(freight_value as numeric) as freight_value
from olist_raw.olist_order_items_dataset;

-- 1 order bisa punya lebih dari 1 baris pembayaran (payment_sequential)
create or replace table olist_stg.stg_order_payments as
select
  trim(order_id) as order_id,
  safe_cast(payment_sequential as int64) as payment_sequential,
  lower(trim(payment_type)) as payment_type,
  safe_cast(payment_installments as int64) as payment_installments,
  safe_cast(payment_value as numeric) as payment_value
from olist_raw.olist_order_payments_dataset;

create or replace table olist_stg.stg_order_reviews as
select
  trim(review_id) as review_id,
  trim(order_id) as order_id,
  safe_cast(review_score as int64) as review_score,
  safe_cast(cast(review_creation_date as string) as timestamp) as review_creation_date,
  safe_cast(cast(review_answer_timestamp as string) as timestamp) as review_answer_timestamp
from olist_raw.olist_order_reviews_dataset;

-- kolom sumber typo: product_name_lenght, product_description_lenght
create or replace table olist_stg.stg_products as
select
  trim(p.product_id) as product_id,
  lower(trim(p.product_category_name)) as product_category_name,
  t.product_category_name_english as product_category_en,
  safe_cast(p.product_name_lenght as int64) as product_name_length,
  safe_cast(p.product_description_lenght as int64) as product_description_length,
  safe_cast(p.product_photos_qty as int64) as product_photos_qty,
  safe_cast(p.product_weight_g as float64) as product_weight_g,
  safe_cast(p.product_length_cm as float64) as product_length_cm,
  safe_cast(p.product_height_cm as float64) as product_height_cm,
  safe_cast(p.product_width_cm as float64) as product_width_cm
from olist_raw.olist_products_dataset as p
left join olist_raw.product_category_name_translation as t
  on lower(trim(p.product_category_name)) = lower(trim(t.product_category_name));

-- lpad: angka 0 di depan zip code hilang kalau kebaca sebagai angka
create or replace table olist_stg.stg_customers as
select
  trim(customer_id) as customer_id,
  trim(customer_unique_id) as customer_unique_id,
  lpad(cast(customer_zip_code_prefix as string), 5, '0') as customer_zip_code_prefix,
  lower(trim(customer_city)) as customer_city,
  upper(trim(customer_state)) as customer_state
from olist_raw.olist_customers_dataset;

create or replace table olist_stg.stg_sellers as
select
  trim(seller_id) as seller_id,
  lpad(cast(seller_zip_code_prefix as string), 5, '0') as seller_zip_code_prefix,
  lower(trim(seller_city)) as seller_city,
  upper(trim(seller_state)) as seller_state
from olist_raw.olist_sellers_dataset;
