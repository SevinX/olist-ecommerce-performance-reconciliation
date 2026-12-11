CREATE OR REPLACE TABLE olist_stg.dq_results AS
WITH checks AS (
  -- 1. Duplicate keys (issue_count = number of excess rows)
  SELECT
    'duplicate_key' AS check_type,
    'stg_orders' AS table_name,
    'order_id' AS detail,
    'high' AS severity,
    COUNT(*) - COUNT(DISTINCT order_id) AS issue_count,
    COUNT(*) AS total_rows
  FROM olist_stg.stg_orders

  UNION ALL
  SELECT
    'duplicate_key',
    'stg_customers',
    'customer_id',
    'high',
    COUNT(*) - COUNT(DISTINCT customer_id),
    COUNT(*)
  FROM olist_stg.stg_customers

  UNION ALL
  SELECT
    'duplicate_key',
    'stg_products',
    'product_id',
    'high',
    COUNT(*) - COUNT(DISTINCT product_id),
    COUNT(*)
  FROM olist_stg.stg_products

  UNION ALL
  SELECT
    'duplicate_key',
    'stg_sellers',
    'seller_id',
    'high',
    COUNT(*) - COUNT(DISTINCT seller_id),
    COUNT(*)
  FROM olist_stg.stg_sellers

  UNION ALL
  SELECT
    'duplicate_key',
    'stg_order_items',
    'order_id + order_item_id',
    'high',
    COUNT(*) - COUNT(DISTINCT CONCAT(order_id, '-', CAST(order_item_id AS STRING))),
    COUNT(*)
  FROM olist_stg.stg_order_items

  UNION ALL
  SELECT
    'duplicate_key',
    'stg_order_payments',
    'order_id + payment_sequential',
    'high',
    COUNT(*) - COUNT(DISTINCT CONCAT(order_id, '-', CAST(payment_sequential AS STRING))),
    COUNT(*)
  FROM olist_stg.stg_order_payments

  UNION ALL
  SELECT
    'duplicate_key',
    'stg_order_reviews',
    'review_id',
    'medium',
    COUNT(*) - COUNT(DISTINCT review_id),
    COUNT(*)
  FROM olist_stg.stg_order_reviews

  -- 2. Orphan keys (child rows without a parent)
  UNION ALL
  SELECT
    'orphan_key',
    'stg_orders',
    'customer_id not in stg_customers',
    'high',
    COUNTIF(c.customer_id IS NULL),
    COUNT(*)
  FROM olist_stg.stg_orders AS o
  LEFT JOIN olist_stg.stg_customers AS c
    ON o.customer_id = c.customer_id

  UNION ALL
  SELECT
    'orphan_key',
    'stg_order_items',
    'order_id not in stg_orders',
    'high',
    COUNTIF(o.order_id IS NULL),
    COUNT(*)
  FROM olist_stg.stg_order_items AS i
  LEFT JOIN olist_stg.stg_orders AS o
    ON i.order_id = o.order_id

  UNION ALL
  SELECT
    'orphan_key',
    'stg_order_items',
    'product_id not in stg_products',
    'high',
    COUNTIF(p.product_id IS NULL),
    COUNT(*)
  FROM olist_stg.stg_order_items AS i
  LEFT JOIN olist_stg.stg_products AS p
    ON i.product_id = p.product_id

  UNION ALL
  SELECT
    'orphan_key',
    'stg_order_items',
    'seller_id not in stg_sellers',
    'high',
    COUNTIF(s.seller_id IS NULL),
    COUNT(*)
  FROM olist_stg.stg_order_items AS i
  LEFT JOIN olist_stg.stg_sellers AS s
    ON i.seller_id = s.seller_id

  UNION ALL
  SELECT
    'orphan_key',
    'stg_order_payments',
    'order_id not in stg_orders',
    'high',
    COUNTIF(o.order_id IS NULL),
    COUNT(*)
  FROM olist_stg.stg_order_payments AS p
  LEFT JOIN olist_stg.stg_orders AS o
    ON p.order_id = o.order_id

  UNION ALL
  SELECT
    'orphan_key',
    'stg_order_reviews',
    'order_id not in stg_orders',
    'high',
    COUNTIF(o.order_id IS NULL),
    COUNT(*)
  FROM olist_stg.stg_order_reviews AS r
  LEFT JOIN olist_stg.stg_orders AS o
    ON r.order_id = o.order_id

  -- 3. Orders missing child rows
  UNION ALL
  SELECT
    'missing_child',
    'stg_orders',
    'order without rows in stg_order_items',
    'medium',
    COUNTIF(i.order_id IS NULL),
    COUNT(*)
  FROM olist_stg.stg_orders AS o
  LEFT JOIN (SELECT DISTINCT order_id FROM olist_stg.stg_order_items) AS i
    ON o.order_id = i.order_id

  UNION ALL
  SELECT
    'missing_child',
    'stg_orders',
    'order without rows in stg_order_payments',
    'high',
    COUNTIF(p.order_id IS NULL),
    COUNT(*)
  FROM olist_stg.stg_orders AS o
  LEFT JOIN (SELECT DISTINCT order_id FROM olist_stg.stg_order_payments) AS p
    ON o.order_id = p.order_id

  -- 4. Timestamp order
  UNION ALL
  SELECT
    'timestamp_logic',
    'stg_orders',
    'approved_at earlier than purchase',
    'medium',
    COUNTIF(order_approved_at < order_purchase_timestamp),
    COUNT(*)
  FROM olist_stg.stg_orders

  UNION ALL
  SELECT
    'timestamp_logic',
    'stg_orders',
    'delivered_carrier earlier than approved_at',
    'medium',
    COUNTIF(order_delivered_carrier_date < order_approved_at),
    COUNT(*)
  FROM olist_stg.stg_orders

  UNION ALL
  SELECT
    'timestamp_logic',
    'stg_orders',
    'delivered_customer earlier than delivered_carrier',
    'medium',
    COUNTIF(order_delivered_customer_date < order_delivered_carrier_date),
    COUNT(*)
  FROM olist_stg.stg_orders

  UNION ALL
  SELECT
    'timestamp_logic',
    'stg_orders',
    'estimated_delivery earlier than purchase',
    'medium',
    COUNTIF(order_estimated_delivery_date < order_purchase_timestamp),
    COUNT(*)
  FROM olist_stg.stg_orders

  -- 5. Status vs dates
  UNION ALL
  SELECT
    'status_consistency',
    'stg_orders',
    'status delivered but delivered_customer is NULL',
    'high',
    COUNTIF(order_status = 'delivered' AND order_delivered_customer_date IS NULL),
    COUNT(*)
  FROM olist_stg.stg_orders

  UNION ALL
  SELECT
    'status_consistency',
    'stg_orders',
    'status canceled/unavailable but delivered_customer is filled',
    'high',
    COUNTIF(order_status IN ('canceled', 'unavailable') AND order_delivered_customer_date IS NOT NULL),
    COUNT(*)
  FROM olist_stg.stg_orders

  -- 6. Invalid values
  UNION ALL
  SELECT
    'invalid_value',
    'stg_order_items',
    'price <= 0 or NULL',
    'high',
    COUNTIF(price IS NULL OR price <= 0),
    COUNT(*)
  FROM olist_stg.stg_order_items

  UNION ALL
  SELECT
    'invalid_value',
    'stg_order_items',
    'freight_value < 0 or NULL',
    'medium',
    COUNTIF(freight_value IS NULL OR freight_value < 0),
    COUNT(*)
  FROM olist_stg.stg_order_items

  UNION ALL
  SELECT
    'invalid_value',
    'stg_order_payments',
    'payment_value <= 0 or NULL',
    'low',
    COUNTIF(payment_value IS NULL OR payment_value <= 0),
    COUNT(*)
  FROM olist_stg.stg_order_payments

  UNION ALL
  SELECT
    'invalid_value',
    'stg_order_payments',
    'payment_installments < 1 or NULL',
    'medium',
    COUNTIF(payment_installments IS NULL OR payment_installments < 1),
    COUNT(*)
  FROM olist_stg.stg_order_payments

  UNION ALL
  SELECT
    'invalid_value',
    'stg_order_reviews',
    'review_score outside 1-5 or NULL',
    'medium',
    COUNTIF(review_score IS NULL OR review_score NOT BETWEEN 1 AND 5),
    COUNT(*)
  FROM olist_stg.stg_order_reviews

  UNION ALL
  SELECT
    'invalid_value',
    'stg_products',
    'product_category_name is NULL',
    'low',
    COUNTIF(product_category_name IS NULL),
    COUNT(*)
  FROM olist_stg.stg_products

  UNION ALL
  SELECT
    'invalid_value',
    'stg_products',
    'product_weight_g is NULL or 0',
    'low',
    COUNTIF(product_weight_g IS NULL OR product_weight_g = 0),
    COUNT(*)
  FROM olist_stg.stg_products
)
SELECT
  CURRENT_TIMESTAMP() AS run_ts,
  check_type,
  table_name,
  detail,
  severity,
  issue_count,
  total_rows,
  ROUND(SAFE_DIVIDE(issue_count, total_rows) * 100, 3) AS issue_pct,
  IF(issue_count = 0, 'pass', 'issue') AS status
FROM checks;

SELECT *
FROM olist_stg.dq_results
ORDER BY issue_count DESC, severity;
