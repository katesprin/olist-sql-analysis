-- Q7. Which product categories drive revenue, and how satisfied are their customers?
-- Techniques: multi-table joins, COALESCE for missing translations, cumulative share (Pareto) with windows.

WITH category_sales AS (
    SELECT
        COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
        COUNT(DISTINCT oi.order_id)  AS orders,
        SUM(oi.price)                AS revenue,
        AVG(d.review_score)          AS avg_review,
        AVG(d.is_late::INT)          AS late_rate
    FROM order_items oi
    JOIN delivered_orders d          USING (order_id)
    JOIN products p                  USING (product_id)
    LEFT JOIN category_translation t USING (product_category_name)
    GROUP BY 1
)
SELECT
    category,
    orders,
    ROUND(revenue, 0)                                                         AS revenue,
    ROUND(100.0 * revenue / SUM(revenue) OVER (), 1)                          AS pct_revenue,
    ROUND(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 1)
                                                                              AS cumulative_pct_revenue,
    ROUND(avg_review, 2)                                                      AS avg_review,
    ROUND(100.0 * late_rate, 1)                                               AS late_pct
FROM category_sales
ORDER BY revenue DESC;
