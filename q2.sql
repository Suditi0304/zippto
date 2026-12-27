-- Net GMV by city since launch (ranked)

WITH delivered AS (
  SELECT city_clean AS city, SUM(gmv) AS gmv
  FROM cleaned_orders
  WHERE status='DELIVERED' AND created_ist >= TIMESTAMP '2026-09-28 00:00:00'
  GROUP BY city_clean
), refunds AS (
  SELECT d.city_clean AS city, SUM(r.gmv) AS refund_gmv
  FROM cleaned_orders r
  JOIN cleaned_orders d
    ON d.order_id = REGEXP_REPLACE(r.order_id, '-R$', '')
   AND d.status='DELIVERED'
  WHERE r.status='REFUNDED'
    AND d.created_ist >= TIMESTAMP '2026-09-28 00:00:00'
  GROUP BY d.city_clean
)
SELECT d.city, d.gmv + COALESCE(r.refund_gmv,0) AS net_gmv
FROM delivered d LEFT JOIN refunds r USING(city)
ORDER BY net_gmv DESC;
