-- Night and day AOV since launch

SELECT CASE WHEN EXTRACT(HOUR FROM created_ist) BETWEEN 0 AND 3
              THEN 'night' ELSE 'day' END AS period,
       AVG(gmv) AS average_order_value
FROM cleaned_orders
WHERE status='DELIVERED'
  AND created_ist >= TIMESTAMP '2026-09-28 00:00:00'
GROUP BY 1;
