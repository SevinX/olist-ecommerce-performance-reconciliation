-- 1. Per-order reconciliation table (expected = items + freight, paid = sum of payments)
CREATE OR REPLACE TABLE olist_stg.order_reconciliation AS
WITH item_totals AS (
  SELECT
    order_id,
    SUM(price + freight_value) AS expected_amount
  FROM olist_stg.stg_order_items
  GROUP BY order_id
),
payment_totals AS (
  SELECT
    order_id,
    SUM(payment_value) AS paid_amount,
    MAX(payment_installments) AS max_installments,
    COUNT(*) AS payment_rows,
    STRING_AGG(DISTINCT payment_type, '+' ORDER BY payment_type) AS payment_types_used
  FROM olist_stg.stg_order_payments
  GROUP BY order_id
),
joined AS (
  SELECT
    o.order_id,
    o.order_status,
    i.expected_amount,
    p.paid_amount,
    p.max_installments,
    p.payment_rows,
    p.payment_types_used,
    ROUND(p.paid_amount - i.expected_amount, 2) AS difference
  FROM olist_stg.clean_orders AS o
  LEFT JOIN item_totals AS i
    ON o.order_id = i.order_id
  LEFT JOIN payment_totals AS p
    ON o.order_id = p.order_id
)
SELECT
  *,
  -- Differences of 1 cent or less are treated as rounding
  CASE
    WHEN expected_amount IS NULL AND paid_amount IS NULL THEN 'no_items_no_payment'
    WHEN expected_amount IS NULL THEN 'paid_without_items'
    WHEN paid_amount IS NULL THEN 'items_without_payment'
    WHEN ABS(difference) <= 0.01 THEN 'match'
    WHEN difference > 0 THEN 'overpaid'
    ELSE 'underpaid'
  END AS reconciliation_status
FROM joined;

-- 2. Overall result
SELECT
  reconciliation_status,
  COUNT(*) AS orders,
  ROUND(SUM(difference), 2) AS total_difference
FROM olist_stg.order_reconciliation
GROUP BY reconciliation_status
ORDER BY orders DESC;

-- 3. Mismatches: installments or not?
SELECT
  reconciliation_status,
  max_installments > 1 AS uses_installments,
  COUNT(*) AS orders,
  ROUND(AVG(difference), 2) AS avg_difference
FROM olist_stg.order_reconciliation
WHERE reconciliation_status IN ('overpaid', 'underpaid')
GROUP BY reconciliation_status, uses_installments
ORDER BY orders DESC;

-- 4. Mismatches by payment types used
SELECT
  payment_types_used,
  reconciliation_status,
  COUNT(*) AS orders,
  ROUND(AVG(difference), 2) AS avg_difference
FROM olist_stg.order_reconciliation
WHERE reconciliation_status IN ('overpaid', 'underpaid')
GROUP BY payment_types_used, reconciliation_status
ORDER BY orders DESC;

-- 5. Overpaid rate grow with the number of installments
SELECT
  max_installments,
  COUNT(*) AS orders,
  COUNTIF(reconciliation_status = 'overpaid') AS overpaid_orders,
  ROUND(COUNTIF(reconciliation_status = 'overpaid') / COUNT(*) * 100, 2) AS overpaid_pct,
  ROUND(AVG(IF(reconciliation_status = 'overpaid', difference / expected_amount * 100, NULL)), 2) AS avg_overpaid_pct_of_expected
FROM olist_stg.order_reconciliation
WHERE reconciliation_status IN ('match', 'overpaid', 'underpaid')
GROUP BY max_installments
ORDER BY max_installments;

-- 6. Payment records on orders without items, by status
SELECT
  order_status,
  COUNT(*) AS orders,
  ROUND(SUM(paid_amount), 2) AS total_paid_amount
FROM olist_stg.order_reconciliation
WHERE reconciliation_status = 'paid_without_items'
GROUP BY order_status
ORDER BY total_paid_amount DESC;

-- 7. The order with items but no payment record
SELECT
  order_id,
  order_status,
  expected_amount
FROM olist_stg.order_reconciliation
WHERE reconciliation_status = 'items_without_payment';

-- 8. Largest mismatches
SELECT
  order_id,
  payment_types_used,
  max_installments,
  expected_amount,
  paid_amount,
  difference
FROM olist_stg.order_reconciliation
WHERE reconciliation_status IN ('overpaid', 'underpaid')
ORDER BY ABS(difference) DESC
LIMIT 20;

-- 9. Net gap against total expected amount
SELECT
  ROUND(SUM(expected_amount), 2) AS total_expected,
  ROUND(SUM(difference), 2) AS net_difference,
  ROUND(SUM(difference) / SUM(expected_amount) * 100, 3) AS net_difference_pct
FROM olist_stg.order_reconciliation
WHERE reconciliation_status IN ('match', 'overpaid', 'underpaid');