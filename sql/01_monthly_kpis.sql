-- Q1. How did orders, revenue and order value develop month by month?
-- Techniques: aggregation, LAG for month-over-month growth, running total window.

WITH monthly AS (
    SELECT
        order_month,
        COUNT(*)                     AS orders,
        COUNT(DISTINCT customer_id)  AS customers,
        SUM(items_value)             AS revenue,
        AVG(items_value)             AS avg_order_value
    FROM delivered_orders
    GROUP BY order_month
)
SELECT
    order_month,
    orders,
    customers,
    ROUND(revenue, 0)                                                   AS revenue,
    ROUND(avg_order_value, 2)                                           AS avg_order_value,
    ROUND(100.0 * (revenue / LAG(revenue) OVER (ORDER BY order_month) - 1), 1) AS revenue_mom_pct,
    ROUND(SUM(revenue) OVER (ORDER BY order_month), 0)                  AS cumulative_revenue
FROM monthly
ORDER BY order_month;
