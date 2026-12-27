-- Night order share since launch

SELECT 100.0 * COUNT(*) FILTER (
         WHERE EXTRACT(HOUR FROM created_ist) BETWEEN 0 AND 3
       ) / COUNT(*) AS night_order_share_pct
FROM cleaned_orders
WHERE status='DELIVERED'
  AND created_ist >= TIMESTAMP '2026-09-28 00:00:00';
