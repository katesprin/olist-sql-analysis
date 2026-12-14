-- Q6. Segment customers by recency and spend (RFM), and size each segment.
-- Frequency is almost always 1 on this marketplace (see Q4), so segments use recency and monetary value,
-- with repeat buyers flagged separately.
-- Techniques: NTILE scoring, CASE rules, segment-level aggregation.

WITH snapshot AS (
    SELECT MAX(purchased_at)::DATE + 1 AS as_of FROM delivered_orders
),
customer_rfm AS (
    SELECT
        customer_id,
        DATE_DIFF('day', MAX(purchased_at)::DATE, (SELECT as_of FROM snapshot)) AS recency_days,
        COUNT(*)                                                                AS frequency,
        SUM(items_value)                                                        AS monetary
    FROM delivered_orders
    GROUP BY customer_id
),
scored AS (
    SELECT
        *,
        NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score,   -- 4 = most recent
        NTILE(4) OVER (ORDER BY monetary)          AS m_score    -- 4 = highest spend
    FROM customer_rfm
),
segmented AS (
    SELECT
        *,
        CASE
            WHEN frequency >= 2                   THEN 'Repeat buyers'
            WHEN r_score >= 3 AND m_score >= 3    THEN 'Recent high spenders'
            WHEN r_score >= 3                     THEN 'Recent low spenders'
            WHEN m_score >= 3                     THEN 'Lapsed high spenders'
            ELSE                                       'Lapsed low spenders'
        END AS segment
    FROM scored
)
SELECT
    segment,
    COUNT(*)                                               AS customers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)     AS pct_customers,
    ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_revenue,
    ROUND(AVG(monetary), 0)                                AS avg_spend,
    ROUND(AVG(recency_days), 0)                            AS avg_recency_days
FROM segmented
GROUP BY segment
ORDER BY pct_revenue DESC;
