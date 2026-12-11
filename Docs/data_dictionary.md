# Data Dictionary

Documentation for the mart tables that feed the Looker Studio dashboard. Both tables are built by `Dashboard.sql` in the BigQuery dataset `olist_stg`.

## Lineage

```
stg_orders ──► clean_orders ─────────────┐
stg_order_items ─► (item totals) ────────┤
stg_customers ───────────────────────────┼──► mart_orders ──► mart_order_items
stg_order_reviews ► clean_order_reviews ─┤
stg_order_payments ► order_reconciliation┘
```

---

## `mart_orders`

**Grain:** one row per order (99,441 rows, one for every order in the source data; no order is dropped, flags are used instead).
**Used by:** the Looker Studio dashboard (all KPI cards, charts and the state summary table).

| Column | Type | Description |
|---|---|---|
| `order_id` | STRING | Unique order identifier. |
| `order_status` | STRING | Order status from the source system: `delivered`, `shipped`, `canceled`, `unavailable`, `invoiced`, `processing`, `created`, `approved`. |
| `purchase_date` | DATE | Date the order was placed (date part of `order_purchase_timestamp`). Date dimension used by the dashboard. |
| `purchase_month` | DATE | First day of the purchase month. Used for monthly trends and sparklines. |
| `customer_state` | STRING | Two-letter Brazilian state code of the customer. |
| `customer_unique_id` | STRING | Persistent customer identifier. One customer can place several orders. |
| `item_count` | INT64 | Number of items in the order. `0` if the order has no items. |
| `items_value` | FLOAT64 | Sum of item prices in BRL, **excluding freight**. `0` if the order has no items. |
| `freight_value` | FLOAT64 | Sum of freight charged on the order's items in BRL. `0` if the order has no items. |
| `is_sales_order` | BOOL | `TRUE` when the order has at least one item **and** its status is not `canceled` or `unavailable`. |
| `review_score` | INT64 | Customer review score (1–5). One review per order: the most recent one is kept. `NULL` when the order has no review. |
| `paid_amount` | FLOAT64 | Total of all payment records for the order in BRL. `NULL` when no payment record exists. |
| `reconciliation_status` | STRING | Result of comparing `paid_amount` with the expected amount (items + freight). See values below. |
| `order_count` | INT64 | Always `1`. Helper column so orders can be summed. |
| `sales_order_count` | INT64 | `1` if `is_sales_order`, otherwise `0`. |
| `gmv` | FLOAT64 | `items_value` for sales orders, `0` for all other orders. |
| `canceled_count` | INT64 | `1` if `order_status = 'canceled'`, otherwise `0`. Orders with status `unavailable` are not counted here. |
| `delivered_count` | INT64 | `1` if the order is `delivered` **and** has a customer delivery date (the order can be used for delivery metrics), otherwise `0`. |
| `late_delivery_count` | INT64 | `1` if the order is usable for delivery metrics and was delivered after its estimated delivery date, otherwise `0`. |
| `delivery_days` | FLOAT64 | Days from purchase to delivery to the customer, rounded to 1 decimal (calculated from hours / 24). `NULL` when the order is not usable for delivery metrics. |

### `reconciliation_status` values

The expected amount is `SUM(price + freight_value)` of the order's items. The paid amount is the sum of its payment records. Differences of 0.01 BRL or less are treated as rounding.

| Value | Meaning |
|---|---|
| `match` | Paid amount equals the expected amount (within 0.01). |
| `overpaid` | Paid amount is higher than the expected amount. |
| `underpaid` | Paid amount is lower than the expected amount. |
| `paid_without_items` | Payment records exist, but the order has no items. |
| `items_without_payment` | The order has items, but no payment record. |
| `no_items_no_payment` | The order has neither items nor payment records. |

---

## `mart_order_items`

**Grain:** one row per order item.
**Purpose:** category and seller analysis. It is not used by the current dashboard page.
**Source:** `stg_order_items` joined to `mart_orders`, products and sellers.

| Column | Type | Description |
|---|---|---|
| `order_id` | STRING | Order identifier. Joins to `mart_orders.order_id`. |
| `order_item_id` | INT64 | Position of the item within its order. |
| `purchase_month` | DATE | First day of the order's purchase month. |
| `order_status` | STRING | Status of the parent order. |
| `is_sales_order` | BOOL | Sales-order flag of the parent order. |
| `product_category` | STRING | English category name. Falls back to the Portuguese name when no translation exists, and to `unknown` when the product has no category. |
| `seller_id` | STRING | Seller identifier. |
| `seller_state` | STRING | Two-letter state code of the seller. |
| `price` | FLOAT64 | Item price in BRL. |
| `freight_value` | FLOAT64 | Freight charged for the item in BRL. |

---

## Notes

- `delivered_count` is not a count of every order with status `delivered`. It only counts delivered orders that also have a customer delivery date, because only those can be used for delivery-time metrics.
- Review scores are deduplicated before the join: when an order has several reviews, the latest one (by creation date, then answer timestamp) is kept.
- Data quality flags such as `has_items`, `has_payment_record` and `status_date_conflict` are created in the clean layer (`Clean_Layer.sql`). Only `usable_for_delivery_metrics` and `has_items` are used when building the mart.
