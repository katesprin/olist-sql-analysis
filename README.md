# Olist E-Commerce: Business Questions Answered with SQL

**Eight business questions about a Brazilian online marketplace, answered with SQL (CTEs, window functions, cohorts) on 99k real orders**

![SQL](https://img.shields.io/badge/SQL-DuckDB-FFF000?logo=duckdb&logoColor=black)
![Python](https://img.shields.io/badge/Python-3.13-3776AB?logo=python&logoColor=white)
![pandas](https://img.shields.io/badge/pandas-150458?logo=pandas&logoColor=white)
![matplotlib](https://img.shields.io/badge/matplotlib-charts-11557C)

[Olist](https://olist.com/) connects small Brazilian sellers to large online stores. Using its public dataset of 99,441 orders across eight related tables, this project answers the questions an operations or growth team would ask: how the business is growing, what drives bad reviews, where deliveries fail, whether customers come back, and how concentrated revenue is. Every query is a standalone `.sql` file.

📓 **[Notebook](notebooks/olist_sql_analysis.ipynb)** · 🌐 **[Notebook with all outputs (HTML)](reports/olist_sql_analysis.html)** · 🗂️ **[SQL queries](sql/)**

---

## Key findings

| Question | Answer |
|---|---|
| **What drives bad reviews?** | **Late deliveries.** On-time orders get 9–10% bad (1–2★) reviews; orders 8+ days late get **80%**. Late orders are 6.8% of volume but produce **a third of all bad reviews**. |
| **Where do deliveries fail?** | North-east states (MA 17.5%, CE 13.8%, BA 12.2% late) and **Rio de Janeiro** (12.1%), versus 4.5% in São Paulo. RJ is close to the seller hub, which points to a last-mile problem. |
| **Do customers come back?** | Barely: only **3.0%** of 93k customers ever order again, and 30% of those "second orders" are same-day split baskets. Every monthly cohort has a 1.4–2.3% six-month repeat rate. |
| **How is revenue distributed?** | The top **1% of sellers (30) make 26%** of revenue; the top 10% make two-thirds. 18 of 74 categories make 80% of revenue. |
| **How did the business grow?** | Monthly revenue rose from R$110k to R$650k during 2017, spiked with Black Friday, then plateaued at R$830–980k. Average order value stayed flat (~R$140), so growth came from more orders, not bigger baskets. |

<p align="center">
  <img src="figures/late_delivery_reviews.png" width="49%" alt="Share of bad reviews by delivery timing">
  <img src="figures/late_by_state.png" width="49%" alt="Late-delivery rate by state">
</p>

## Example query

How much does lateness hurt the review? ([`sql/02_late_delivery_vs_reviews.sql`](sql/02_late_delivery_vs_reviews.sql))

```sql
SELECT
    CASE
        WHEN days_late <= -10 THEN '1. 10+ days early'
        WHEN days_late <= 0   THEN '2. 0-9 days early'
        WHEN days_late <= 3   THEN '3. 1-3 days late'
        WHEN days_late <= 7   THEN '4. 4-7 days late'
        ELSE                       '5. 8+ days late'
    END                                                        AS delivery_timing,
    COUNT(*)                                                   AS orders,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)         AS pct_of_orders,
    ROUND(AVG(review_score), 2)                                AS avg_review,
    ROUND(100.0 * AVG(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END), 1) AS pct_1_2_star
FROM delivered_orders
WHERE review_score IS NOT NULL
GROUP BY 1
ORDER BY 1;
```

| delivery_timing | orders | pct_of_orders | avg_review | pct_1_2_star |
|---|---|---|---|---|
| 10+ days early | 61,595 | 64.0 | 4.31 | 9.1 |
| 0-9 days early | 28,077 | 29.2 | 4.21 | 10.4 |
| 1-3 days late | 1,869 | 1.9 | 3.28 | 32.4 |
| 4-7 days late | 1,802 | 1.9 | 2.09 | 68.1 |
| 8+ days late | 2,860 | 3.0 | 1.69 | 79.5 |

## Questions and SQL techniques

| # | Question | Techniques |
|---|---|---|
| 00 | [Analysis-ready order view](sql/00_create_views.sql) | Multi-table joins, de-duplicating reviews with `ROW_NUMBER`, date arithmetic |
| 01 | [Monthly orders, revenue and order value](sql/01_monthly_kpis.sql) | `LAG` for month-over-month growth, running totals |
| 02 | [Late delivery vs review score](sql/02_late_delivery_vs_reviews.sql) | `CASE` bucketing, conditional aggregation, share of total with `SUM() OVER ()` |
| 03 | [Delivery performance by state](sql/03_delivery_by_state.sql) | `HAVING`, `MEDIAN`, `RANK` |
| 04 | [Repeat customers](sql/04_repeat_customers.sql) | `ROW_NUMBER` and `LEAD` per customer |
| 05 | [Cohort retention](sql/05_cohort_retention.sql) | First-purchase cohorts with `MIN() OVER`, month offsets, pivot by conditional aggregation |
| 06 | [Customer segments (RFM)](sql/06_rfm_segments.sql) | `NTILE` scoring, rule-based segments |
| 07 | [Category revenue and satisfaction](sql/07_category_performance.sql) | `COALESCE`, cumulative share (Pareto) |
| 08 | [Seller concentration](sql/08_seller_concentration.sql) | `PERCENT_RANK` |

A detail that matters: `customer_id` in the orders table is new for every order, and the real customer key is `customer_unique_id`. Using the wrong one makes the repeat rate look like 0%.

<p align="center">
  <img src="figures/monthly_revenue.png" width="49%" alt="Monthly revenue">
  <img src="figures/seller_concentration.png" width="49%" alt="Revenue share by seller group">
</p>

## Recommendations

1. **Fix late deliveries first, starting with Rio de Janeiro and the north-east.** That is where most bad reviews come from.
2. **Tighten overly conservative delivery estimates.** 64% of orders arrive 10+ days early; shorter, still-reliable estimates could lift conversion.
3. **Invest in retention.** With a 3% repeat rate, a win-back campaign for the 22k *lapsed high spenders* (average spend R$234) is the obvious first test.
4. **Investigate low-rated large categories** such as office furniture (3.51★) and bed/bath/table (3.90★), whose late rates are normal.
5. **Protect the top 30 sellers**, who generate a quarter of revenue.

## Data

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle, CC BY-NC-SA 4.0), stored in [`data/`](data/) as compressed Parquet (22 MB).

| Table | Rows |
|---|---|
| orders | 99,441 |
| order_items | 112,650 |
| customers | 99,441 |
| payments | 103,886 |
| reviews | 100,000 |
| products | 32,951 |
| sellers | 3,095 |

## Repository structure

```
.
├── sql/                         # one file per question; 00 builds the shared views
├── src/db.py                    # loads Parquet into DuckDB and runs the queries
├── notebooks/
│   └── olist_sql_analysis.ipynb # runs every query, charts and interprets the results
├── reports/                     # executed notebook as HTML
├── figures/
├── data/                        # Olist tables as Parquet
└── requirements.txt
```

## Running it

```bash
pip install -r requirements.txt
python src/db.py                       # print every query result
jupyter lab notebooks/olist_sql_analysis.ipynb
```

DuckDB runs in-process, so no database server is needed. The queries use standard SQL apart from a few DuckDB conveniences (`DATE_DIFF`, `MEDIAN`, `::` casts) that have direct equivalents in PostgreSQL.

## Limitations

- The data covers 2016–2018 for one marketplace; patterns may have changed.
- Lateness and review score are associated, but the analysis does not prove causation: late orders may also differ in product, seller or region.
- Revenue uses item list prices for delivered orders, excluding freight and vouchers.

## Author

**Kate Nikitina**

## License

Code is released under the [MIT License](LICENSE). The Olist data is licensed by Olist under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).
