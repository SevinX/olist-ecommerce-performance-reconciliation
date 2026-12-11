# KPI Definitions

How each KPI on the dashboard is calculated. All KPIs are computed in Looker Studio on top of the order-level table `mart_orders` (one row per order). Column logic is documented in [`data_dictionary.md`](data_dictionary.md).

## Business rules behind the KPIs

| Rule | Definition |
|---|---|
| Order | Every row in `mart_orders`, regardless of status (`order_count = 1`). |
| Sales order | An order with at least one item whose status is not `canceled` or `unavailable`. |
| GMV | Item prices only, **excluding freight**, summed over sales orders. |
| Canceled order | An order with status `canceled`. Orders with status `unavailable` are not counted as canceled. |
| Delivered order (for delivery metrics) | An order with status `delivered` **and** a recorded customer delivery date. |
| Late delivery | A delivered order whose customer delivery timestamp is later than the estimated delivery timestamp. |
| Delivery time | Time from purchase to delivery to the customer, in days (hours / 24), rounded to 1 decimal. |

## KPI table

| KPI | Formula (Looker Studio) | Notes |
|---|---|---|
| **Total Orders** | `SUM(order_count)` | Counts all orders, including canceled and unavailable ones. Same value as Record Count because the grain is one row per order. |
| **GMV (BRL)** | `SUM(gmv)` | Item value of sales orders in BRL. Freight is not included. |
| **Avg. Order Value (AOV)** | `SUM(gmv) / SUM(sales_order_count)` | GMV divided by the number of sales orders, so canceled, unavailable and item-less orders do not dilute the average. Verify against the Looker Studio calculated field before publishing. |
| **Cancel Rate** | `SUM(canceled_count) / SUM(order_count)` | Share of all orders with status `canceled`. Verify against the Looker Studio calculated field before publishing. |
| **Avg. Delivery Days** | `AVG(delivery_days)` | Average over delivered orders only, because `delivery_days` is `NULL` for all other orders and `AVG` ignores `NULL`. |
| **Late Delivery Rate** | `SUM(late_delivery_count) / SUM(delivered_count)` | Share of delivered orders (with a delivery date) that arrived after the estimated date. |
| **Avg. Review Score** | `AVG(review_score)` | Average of the latest review per order. Orders without a review are excluded. Used in the state summary table. |

## Dashboard-level settings

- **KPI cards** show the period **Jan–Aug 2018** compared with the same period of the previous year (**Jan–Aug 2017**). The comparison arrows show the relative change.
- For **Cancel Rate**, **Avg. Delivery Days** and **Late Delivery Rate**, an increase is shown in red and a decrease in green, because higher values are worse.
- **Monthly revenue chart** covers Jan 2017 – Aug 2018. Late 2016 has very few orders and Sep 2018 is incomplete in the source data.
- **Order Status chart** excludes `delivered` so that the smaller statuses stay readable.
- **Top 10 states chart and the state summary table** cover all periods.

## Caveats

- Late delivery is compared at timestamp level. The source stores the estimated delivery date as a date at midnight, so an order delivered on the promised day after 00:00 is counted as late.
- Cancel Rate does not include `unavailable` orders. Including them would raise the rate noticeably, since there are roughly as many `unavailable` orders as `canceled` ones.
- Average review score covers only orders that have a review, which may not be representative of all customers.
