-- 1. Duplicate review_id
SELECT
  COUNT(*) AS duplicated_review_ids,
  COUNTIF(distinct_orders > 1) AS shared_across_orders,
  COUNTIF(distinct_orders = 1) AS repeated_on_same_order
FROM (
  SELECT
    review_id,
    COUNT(DISTINCT order_id) AS distinct_orders
  FROM olist_stg.stg_order_reviews
  GROUP BY review_id
  HAVING COUNT(*) > 1
);

-- 1b. Orders with more than one review
SELECT
  COUNT(*) AS orders_with_multiple_reviews
FROM (
  SELECT
    order_id
  FROM olist_stg.stg_order_reviews
  GROUP BY order_id
  HAVING COUNT(*) > 1
);

-- 2. Orders without items, by status
SELECT
  o.order_status,
  COUNT(*) AS orders_without_items
FROM olist_stg.stg_orders AS o
LEFT JOIN (SELECT DISTINCT order_id FROM olist_stg.stg_order_items) AS i
  ON o.order_id = i.order_id
WHERE i.order_id IS NULL
GROUP BY o.order_status
ORDER BY orders_without_items DESC;

-- 3. Carrier pickup before approval: how big is the gap
SELECT
  CASE
    WHEN gap_hours < 1 THEN '< 1 hour'
    WHEN gap_hours < 24 THEN '1-24 hours'
    ELSE '>= 24 hours'
  END AS gap_bucket,
  COUNT(*) AS orders
FROM (
  SELECT
    TIMESTAMP_DIFF(order_approved_at, order_delivered_carrier_date, SECOND) / 3600 AS gap_hours
  FROM olist_stg.stg_orders
  WHERE order_delivered_carrier_date < order_approved_at
)
GROUP BY gap_bucket
ORDER BY orders DESC;

-- 3b. Same orders, by payment type
SELECT
  p.payment_type,
  COUNT(DISTINCT o.order_id) AS orders
FROM olist_stg.stg_orders AS o
INNER JOIN olist_stg.stg_order_payments AS p
  ON o.order_id = p.order_id
WHERE o.order_delivered_carrier_date < o.order_approved_at
GROUP BY p.payment_type
ORDER BY orders DESC;

-- 4. Status vs delivery date conflicts
SELECT
  order_id,
  order_status,
  order_delivered_customer_date
FROM olist_stg.stg_orders
WHERE (order_status = 'delivered' AND order_delivered_customer_date IS NULL)
  OR (order_status IN ('canceled', 'unavailable') AND order_delivered_customer_date IS NOT NULL)
ORDER BY order_status;

-- 5. The order without payment rows
SELECT
  o.order_id,
  o.order_status
FROM olist_stg.stg_orders AS o
LEFT JOIN (SELECT DISTINCT order_id FROM olist_stg.stg_order_payments) AS p
  ON o.order_id = p.order_id
WHERE p.order_id IS NULL;

-- 6. Payment rows with zero/NULL value or invalid installments
SELECT
  order_id,
  payment_sequential,
  payment_type,
  payment_installments,
  payment_value
FROM olist_stg.stg_order_payments
WHERE payment_value IS NULL
  OR payment_value <= 0
  OR payment_installments < 1
ORDER BY payment_type;
