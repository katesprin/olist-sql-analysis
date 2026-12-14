-- Q4. How many customers come back, and how quickly?
-- Techniques: ROW_NUMBER to order each customer's purchases, LEAD for the next purchase.

WITH ranked AS (
    SELECT
        customer_id,
        purchased_at,
        items_value,
        ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY purchased_at)      AS purchase_number,
        LEAD(purchased_at) OVER (PARTITION BY customer_id ORDER BY purchased_at) AS next_purchase_at
    FROM delivered_orders
),
per_customer AS (
    SELECT
        customer_id,
        COUNT(*)          AS orders,
        SUM(items_value)  AS total_spend,
        MAX(CASE WHEN purchase_number = 1
                 THEN DATE_DIFF('day', purchased_at, next_purchase_at) END) AS days_to_second_order
    FROM ranked
    GROUP BY customer_id
)
SELECT
    COUNT(*)                                                       AS customers,
    SUM(CASE WHEN orders >= 2 THEN 1 ELSE 0 END)                   AS repeat_customers,
    ROUND(100.0 * AVG(CASE WHEN orders >= 2 THEN 1 ELSE 0 END), 2) AS repeat_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN orders >= 2 THEN total_spend END) / SUM(total_spend), 1)
                                                                   AS repeat_share_of_revenue_pct,
    MEDIAN(days_to_second_order)                                   AS median_days_to_second_order,
    ROUND(100.0 * AVG(CASE WHEN days_to_second_order = 0 THEN 1.0
                           WHEN days_to_second_order IS NOT NULL THEN 0.0 END), 1)
                                                                   AS pct_second_order_same_day
FROM per_customer;
