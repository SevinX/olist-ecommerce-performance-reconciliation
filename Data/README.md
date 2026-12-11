# Data

This folder intentionally contains **no raw data**. The source files are large and come with their own license, so they are not redistributed in this repository.

## Source

**Brazilian E-Commerce Public Dataset by Olist**
https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

The dataset contains about 99K orders placed on the Olist marketplace in Brazil between 2016 and 2018, split across several related tables.

## Files in the dataset

| File | Content |
|---|---|
| `olist_orders_dataset.csv` | Orders, statuses and order timestamps |
| `olist_order_items_dataset.csv` | Items in each order, with price and freight |
| `olist_order_payments_dataset.csv` | Payment records per order |
| `olist_order_reviews_dataset.csv` | Customer reviews and scores |
| `olist_customers_dataset.csv` | Customers and their state and city |
| `olist_products_dataset.csv` | Product attributes and category |
| `olist_sellers_dataset.csv` | Sellers and their location |
| `olist_geolocation_dataset.csv` | Zip code coordinates |
| `product_category_name_translation.csv` | Product category names in English |

## How to use it with this project

1. Download the dataset from the Kaggle page above (a free Kaggle account is required).
2. Load the CSV files into BigQuery as tables, for example with **Create table → Upload** in the BigQuery console and schema auto-detect.
3. Run the scripts in `sql/` in the order described in the main [README](../README.md#pipeline).

Keep any local copies of the CSV files out of version control and do not commit them to this repository.

## License and attribution

The data belongs to Olist and is subject to the license shown on the Kaggle dataset page. Check those terms before reusing or redistributing the data, and credit Olist when you publish work based on it.
