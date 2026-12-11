-- 1. Order grain: one row per order
CREATE OR REPLACE TABLE olist_stg.mart_orders AS
WITH item_totals AS (
  SELECT
    order_id,
    COUNT(*) AS item_count,
    SUM(price) AS items_value,
    SUM(freight_value) AS freight_value
  FROM olist_stg.stg_order_items
  GROUP BY order_id
),
base AS (
  SELECT
    o.order_id,
    o.order_status,
    DATE(o.order_purchase_timestamp) AS purchase_date,
    DATE_TRUNC(DATE(o.order_purchase_timestamp), MONTH) AS purchase_month,
    c.customer_state,
    c.customer_unique_id,
    COALESCE(i.item_count, 0) AS item_count,
    COALESCE(i.items_value, 0) AS items_value,
    COALESCE(i.freight_value, 0) AS freight_value,
    o.has_items AND o.order_status NOT IN ('canceled', 'unavailable') AS is_sales_order,
    o.usable_for_delivery_metrics,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    rv.review_score,
    r.paid_amount,
    r.reconciliation_status
  FROM olist_stg.clean_orders AS o
  LEFT JOIN item_totals AS i
    ON o.order_id = i.order_id
  LEFT JOIN olist_stg.stg_customers AS c
    ON o.customer_id = c.customer_id
  LEFT JOIN olist_stg.clean_order_reviews AS rv
    ON o.order_id = rv.order_id
  LEFT JOIN olist_stg.order_reconciliation AS r
    ON o.order_id = r.order_id
)
SELECT
  order_id,
  order_status,
  purchase_date,
  purchase_month,
  customer_state,
  customer_unique_id,
  item_count,
  items_value,
  freight_value,
  is_sales_order,
  review_score,
  paid_amount,
  reconciliation_status,
  1 AS order_count,
  IF(is_sales_order, 1, 0) AS sales_order_count,
  IF(is_sales_order, items_value, 0) AS gmv,
  IF(order_status = 'canceled', 1, 0) AS canceled_count,
  IF(usable_for_delivery_metrics, 1, 0) AS delivered_count,
  IF(usable_for_delivery_metrics AND order_delivered_customer_date > order_estimated_delivery_date, 1, 0) AS late_delivery_count,
  IF(
    usable_for_delivery_metrics,
    ROUND(TIMESTAMP_DIFF(order_delivered_customer_date, order_purchase_timestamp, HOUR) / 24, 1),
    NULL
  ) AS delivery_days
FROM base;

-- 2. Item grain: for category and seller analysis
CREATE OR REPLACE TABLE olist_stg.mart_order_items AS
SELECT
  i.order_id,
  i.order_item_id,
  m.purchase_month,
  m.order_status,
  m.is_sales_order,
  -- Fall back to the Portuguese name when there is no translation
  COALESCE(p.product_category_en, p.product_category_name, 'unknown') AS product_category,
  i.seller_id,
  s.seller_state,
  i.price,
  i.freight_value
FROM olist_stg.stg_order_items AS i
INNER JOIN olist_stg.mart_orders AS m
  ON i.order_id = m.order_id
LEFT JOIN olist_stg.stg_products AS p
  ON i.product_id = p.product_id
LEFT JOIN olist_stg.stg_sellers AS s
  ON i.seller_id = s.seller_id;

-- 3. Sanity check: orders should equal distinct_orders (99441)
SELECT
  COUNT(*) AS orders,
  COUNT(DISTINCT order_id) AS distinct_orders,
  SUM(sales_order_count) AS sales_orders,
  ROUND(SUM(gmv), 2) AS gmv
FROM olist_stg.mart_orders;