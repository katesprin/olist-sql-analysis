-- Q8. How concentrated is revenue among sellers?
-- Techniques: PERCENT_RANK to place each seller in the distribution, bucketed shares.

WITH seller_revenue AS (
    SELECT oi.seller_id, SUM(oi.price) AS revenue
    FROM order_items oi
    JOIN delivered_orders d USING (order_id)
    GROUP BY oi.seller_id
),
ranked AS (
    SELECT
        seller_id,
        revenue,
        PERCENT_RANK() OVER (ORDER BY revenue DESC) AS pct_rank
    FROM seller_revenue
)
SELECT
    CASE
        WHEN pct_rank < 0.01 THEN '1. Top 1%'
        WHEN pct_rank < 0.10 THEN '2. Next 9% (top 1-10%)'
        WHEN pct_rank < 0.50 THEN '3. Next 40% (top 10-50%)'
        ELSE                      '4. Bottom 50%'
    END                                                       AS seller_group,
    COUNT(*)                                                  AS sellers,
    ROUND(SUM(revenue), 0)                                    AS revenue,
    ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS pct_revenue,
    ROUND(MEDIAN(revenue), 0)                                 AS median_seller_revenue
FROM ranked
GROUP BY 1
ORDER BY 1;
