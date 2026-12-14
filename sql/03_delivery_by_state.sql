-- Q3. Which states have the slowest and least reliable deliveries?
-- Techniques: HAVING, MEDIAN, RANK window function.

SELECT
    state,
    COUNT(*)                                          AS orders,
    MEDIAN(delivery_days)                             AS median_delivery_days,
    ROUND(100.0 * AVG(is_late::INT), 1)               AS late_pct,
    ROUND(AVG(review_score), 2)                       AS avg_review,
    RANK() OVER (ORDER BY AVG(is_late::INT) DESC)     AS late_rank
FROM delivered_orders
GROUP BY state
HAVING COUNT(*) >= 500
ORDER BY late_pct DESC;
