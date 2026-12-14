-- Analysis-ready views built on the raw Olist tables.
-- Analysis window: January 2017 to August 2018 (months before and after are sparse).

CREATE OR REPLACE VIEW order_items_agg AS
SELECT
    order_id,
    COUNT(*)              AS n_items,
    SUM(price)            AS items_value,
    SUM(freight_value)    AS freight_value
FROM order_items
GROUP BY order_id;

-- Some orders have several reviews; keep the latest one per order.
CREATE OR REPLACE VIEW order_review AS
SELECT order_id, review_score
FROM (
    SELECT
        order_id,
        review_score,
        ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY review_answer_timestamp DESC) AS rn
    FROM reviews
)
WHERE rn = 1;

-- One row per order with customer, value, delivery and review fields.
CREATE OR REPLACE VIEW fct_orders AS
SELECT
    o.order_id,
    c.customer_unique_id                                   AS customer_id,
    c.customer_state                                       AS state,
    o.order_status                                         AS status,
    o.order_purchase_timestamp                             AS purchased_at,
    DATE_TRUNC('month', o.order_purchase_timestamp)::DATE  AS order_month,
    o.order_delivered_customer_date                        AS delivered_at,
    o.order_estimated_delivery_date                        AS estimated_at,
    i.n_items,
    i.items_value,
    i.freight_value,
    DATE_DIFF('day', o.order_purchase_timestamp, o.order_delivered_customer_date) AS delivery_days,
    DATE_DIFF('day', o.order_estimated_delivery_date::DATE,
                     o.order_delivered_customer_date::DATE)                        AS days_late,
    r.review_score
FROM orders o
JOIN customers c        USING (customer_id)
LEFT JOIN order_items_agg i USING (order_id)
LEFT JOIN order_review r    USING (order_id)
WHERE o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01';

-- Delivered orders only: the basis for revenue, delivery and customer metrics.
CREATE OR REPLACE VIEW delivered_orders AS
SELECT *, days_late > 0 AS is_late
FROM fct_orders
WHERE status = 'delivered'
  AND delivered_at IS NOT NULL
  AND items_value IS NOT NULL;
