-- Q5. Of customers who first bought in a given month, what share buy again in later months?
-- Techniques: first-purchase cohort via MIN() OVER, month offsets, pivot by conditional aggregation.

WITH first_purchase AS (
    SELECT
        customer_id,
        order_month,
        MIN(order_month) OVER (PARTITION BY customer_id) AS cohort_month
    FROM delivered_orders
),
activity AS (
    SELECT DISTINCT
        customer_id,
        cohort_month,
        DATE_DIFF('month', cohort_month, order_month) AS month_offset
    FROM first_purchase
),
cohort_size AS (
    SELECT cohort_month, COUNT(DISTINCT customer_id) AS customers
    FROM activity
    GROUP BY cohort_month
)
SELECT
    a.cohort_month,
    s.customers,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN month_offset = 1 THEN customer_id END) / s.customers, 2) AS m1_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN month_offset = 2 THEN customer_id END) / s.customers, 2) AS m2_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN month_offset = 3 THEN customer_id END) / s.customers, 2) AS m3_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN month_offset BETWEEN 1 AND 6 THEN customer_id END) / s.customers, 2)
                                                                                                     AS any_m1_to_m6_pct
FROM activity a
JOIN cohort_size s USING (cohort_month)
WHERE a.cohort_month <= DATE '2018-02-01'   -- cohorts with a full 6-month follow-up window
GROUP BY a.cohort_month, s.customers
ORDER BY a.cohort_month;
