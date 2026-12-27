-- Refund rate: night vs day

WITH delivered AS (
  SELECT CASE WHEN EXTRACT(HOUR FROM created_ist) BETWEEN 0 AND 3
              THEN 'night' ELSE 'day' END AS period,
         SUM(gmv) AS gmv
  FROM cleaned_orders
  WHERE status='DELIVERED'
    AND created_ist >= TIMESTAMP '2026-09-28 00:00:00'
  GROUP BY 1
), refunds AS (
  SELECT CASE WHEN EXTRACT(HOUR FROM d.created_ist) BETWEEN 0 AND 3
              THEN 'night' ELSE 'day' END AS period,
         SUM(-r.gmv) AS refunded_gmv
  FROM cleaned_orders r
  JOIN cleaned_orders d
    ON d.order_id=REGEXP_REPLACE(r.order_id,'-R$','')
   AND d.status='DELIVERED'
  WHERE r.status='REFUNDED'
    AND d.created_ist >= TIMESTAMP '2026-09-28 00:00:00'
  GROUP BY 1
)
SELECT d.period, 100.0*r.refunded_gmv/d.gmv AS refund_rate_pct
FROM delivered d JOIN refunds r USING(period);
