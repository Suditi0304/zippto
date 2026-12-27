-- Night repeat rate

WITH customer_night_orders AS (
  SELECT customer_id, COUNT(*) AS night_orders
  FROM cleaned_orders
  WHERE status='DELIVERED'
    AND created_ist >= TIMESTAMP '2026-09-28 00:00:00'
    AND EXTRACT(HOUR FROM created_ist) BETWEEN 0 AND 3
  GROUP BY customer_id
)
SELECT 100.0 * COUNT(*) FILTER (WHERE night_orders >= 2)
       / COUNT(*) AS night_repeat_rate_pct
FROM customer_night_orders;
