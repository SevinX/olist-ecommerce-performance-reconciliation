-- 1. Orders: keep every row, add flags instead of dropping anything
CREATE OR REPLACE TABLE olist_stg.clean_orders AS
WITH item_orders AS (
  SELECT DISTINCT
    order_id
  FROM olist_stg.stg_order_items
),
payment_orders AS (
  SELECT DISTINCT
    order_id
  FROM olist_stg.stg_order_payments
)
SELECT
  o.*,
  i.order_id IS NOT NULL AS has_items,
  p.order_id IS NOT NULL AS has_payment_record,
  COALESCE(o.order_delivered_carrier_date < o.order_approved_at, FALSE) AS carrier_before_approval,
  COALESCE(o.order_delivered_customer_date < o.order_delivered_carrier_date, FALSE) AS delivered_before_carrier,
  COALESCE(
    (o.order_status = 'delivered' AND o.order_delivered_customer_date IS NULL)
    OR (o.order_status IN ('canceled', 'unavailable') AND o.order_delivered_customer_date IS NOT NULL),
    FALSE
  ) AS status_date_conflict,
  (o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL) AS usable_for_delivery_metrics
FROM olist_stg.stg_orders AS o
LEFT JOIN item_orders AS i
  ON o.order_id = i.order_id
LEFT JOIN payment_orders AS p
  ON o.order_id = p.order_id;

-- 2. Reviews: one review per order, keep the latest
CREATE OR REPLACE TABLE olist_stg.clean_order_reviews AS
SELECT
  review_id,
  order_id,
  review_score,
  review_creation_date,
  review_answer_timestamp
FROM (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY order_id
      ORDER BY review_creation_date DESC, review_answer_timestamp DESC, review_id
    ) AS review_rank
  FROM olist_stg.stg_order_reviews
)
WHERE review_rank = 1;