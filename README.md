# Olist E-Commerce Performance Dashboard

End-to-end analytics project: raw e-commerce data → BigQuery transformation → Looker Studio dashboard.

![Dashboard preview](Dashboard/Preview.PNG)

📄 [Full dashboard (PDF)](Dashboard/Olist_E-Commerce_Performance_Dashboard.pdf) · 🔗 [Live dashboard](https://datastudio.google.com/reporting/8f4a3db0-b74b-4f91-a51a-e6d97a5619c4)

## Business questions

- How are orders and revenue (GMV) growing over time?
- How healthy is fulfillment: cancellations, delivery time and late deliveries?
- Which customer states drive the most revenue, and how do they differ in order value and customer satisfaction?

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce): about 99K orders placed between 2016 and 2018 on the Olist marketplace in Brazil.
The raw files are not included in this repository. See `Data/README.md` for where to get them.

## Tech stack

Google BigQuery (SQL) · Looker Studio

## Pipeline

The SQL scripts in `sql/` build the tables in the BigQuery dataset `olist_stg`. They depend on each other, so run them in order.

| Step | Script | What it does |
|---|---|---|
| 1 | `Staging.sql` | Creates the staging tables (`stg_*`) from the raw Olist tables: fixes data types, trims and normalizes text, and corrects typos in source column names. No rows are removed. |
| 2 | `Data_Quality_Checks.sql` | Runs 28 data quality checks on the staging tables (duplicate keys, orphan keys, missing child rows, timestamp order, status vs dates, invalid values) and stores the results in `dq_results`. |
| 3 | `Findings.sql` | Exploratory queries on the flagged checks (for example shared review IDs, orders without items by status, carrier pickup before approval). Read-only: creates no tables. |
| 4 | `Clean_Layer.sql` | Builds `clean_orders` and `clean_order_reviews`. No order is dropped: quality issues are marked with flags (for example missing items, missing payment record, conflicting status and dates). Reviews are reduced to the latest one per order. |
| 5 | `Reconciliation.sql` | Builds `order_reconciliation`, which compares the amount paid with the expected amount (items + freight) per order, with a 0.01 BRL rounding tolerance, and classifies each order (match, overpaid, underpaid, paid without items, items without payment). Includes summary queries by installments and payment type. |
| 6 | `Dashboard.sql` | Builds the reporting marts: `mart_orders` (one row per order, the dashboard's main data source, with KPI columns) and `mart_order_items` (one row per item, for category and seller analysis). Ends with a row-count sanity check. |

Column-level documentation is in [`Docs/Data_Dictionary.md`](Docs/Data_Dictionary.md).

## Dashboard

A single-page dashboard with:

- Six KPI cards (Total Orders, GMV, Avg. Order Value, Cancel Rate, Avg. Delivery Days, Late Delivery Rate) with a year-over-year comparison and a monthly sparkline
- Monthly revenue trend
- Order status distribution (excluding delivered orders, so smaller statuses stay readable)
- Top 10 customer states by GMV
- Customer state summary table (orders, GMV, AOV, cancel rate, average review score)
- A Customer State filter

## KPI definitions

| KPI | Definition |
|---|---|
| Total Orders | All orders, regardless of status. |
| GMV (BRL) | Item value (price, excluding freight) of sales orders. A sales order has at least one item and is not `canceled` or `unavailable`. |
| Avg. Order Value | GMV divided by the number of sales orders. |
| Cancel Rate | Share of all orders with status `canceled`. |
| Avg. Delivery Days | Average days from purchase to delivery, over delivered orders. |
| Late Delivery Rate | Share of delivered orders that arrived after the estimated delivery date. |

Formulas and caveats are in [`Docs/KPI_Definitions.md`](Docs/KPI_Definitions.md).

## Key findings

KPI comparison is Jan–Aug 2018 vs Jan–Aug 2017.

- **Strong growth driven by volume.** Orders grew 135.1% to 54.0K and GMV grew 138.3% to R$ 7.34M, while AOV stayed almost flat (R$ 137.14, +0.4%).
- **Fulfillment is mixed.** The cancel rate fell 21.6% to 0.6% and average delivery time held steady at about 12 days, but the late delivery rate more than doubled to 9.4% (+124.0%).
- **Revenue is concentrated in a few states.** São Paulo (SP) alone contributes about 38% of total GMV (R$ 5.16M of R$ 13.49M). SP, RJ and MG together account for roughly 63%.
- **Satisfaction differs by state.** Among the top states, Rio de Janeiro has the lowest average review score (3.88), against 4.17 in SP and 4.14 in MG.
- **Monthly revenue levelled off.** After the 2017 ramp-up, monthly GMV stayed roughly between R$ 0.85M and R$ 1.0M through Aug 2018.
- **Almost all orders are delivered.** About 97% of orders have status `delivered`. Among the rest, `shipped` is the largest group, followed by `canceled` and `unavailable`.

## Notes & limitations

- Data for late 2016 is sparse and Sep 2018 is incomplete, so the monthly trend covers Jan 2017 – Aug 2018.
- KPI cards compare Jan–Aug 2018 with Jan–Aug 2017. The top-10 state chart and the state summary table cover all periods, so their totals do not match the KPI cards.
- GMV excludes freight. Cancel Rate counts only `canceled` orders, not `unavailable` ones.
- Late delivery is compared at timestamp level, so an order delivered on the promised day after midnight counts as late.
- Average review score only includes orders that have a review.

## Repository structure

```
.
├── README.md
├── LICENSE
├── .gitignore
├── SQL/
│   ├── Staging.sql
│   ├── Data_Quality_Checks.sql
│   ├── Clean_Layer.sql
│   ├── Reconciliation.sql
│   ├── Dashboard.sql
│   └── Findings.sql
├── Dashboard/
│   ├── Olist_Dashboard.pdf
│   └── Preview.png
├── Docs/
│   ├── data_dictionary.md
│   └── kpi_definitions.md
└── Data/
    └── README.md
```
## Evidence of execution

The SQL in this repository was run in Google BigQuery. Screenshots from the BigQuery console:

**Dataset `olist_stg` and the tables created by the pipeline**

![Dataset and tables](Evidence/Dataset_and_Table.PNG)

**Table metadata: row counts and creation timestamps**

![Table metadata](Evidence/Table_Metadata.PNG)

**Query job history**

![Job history](Evidence/Job_History.PNG)

## License & attribution

- Code: MIT License (see `LICENSE`).
- Data: the Olist dataset is © Olist and is subject to its own license. See the dataset page linked above for the terms.

## Author

Farrel Christian Sanjaya · https://www.linkedin.com/in/farrel-christian-sanjaya-6a6b1a298/
