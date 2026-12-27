-- On-time delivery % since launch

SELECT CASE WHEN EXTRACT(HOUR FROM created_ist) BETWEEN 0 AND 3
              THEN 'night' ELSE 'day' END AS period,
       100.0 * AVG((delivered_minutes <= promised_minutes)::int) AS on_time_pct
FROM cleaned_orders
WHERE status='DELIVERED'
  AND created_ist >= TIMESTAMP '2026-09-28 00:00:00'
GROUP BY 1;
