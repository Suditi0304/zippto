-- City with most negative night contribution margin/order

WITH night_orders AS (
  SELECT o.city_clean AS city, COUNT(*) AS orders,
         SUM(0.22*(o.gmv-o.discount)+o.delivery_fee) AS revenue,
         SUM(rc.rider_cost_per_order) AS rider_cost
  FROM cleaned_orders o
  JOIN cost_rider_by_hour rc
    ON rc.hour=EXTRACT(HOUR FROM o.created_ist)::int
  WHERE o.status='DELIVERED'
    AND o.created_ist >= TIMESTAMP '2026-09-28 00:00:00'
    AND EXTRACT(HOUR FROM o.created_ist) BETWEEN 0 AND 3
  GROUP BY o.city_clean
), refunds AS (
  SELECT d.city_clean AS city, SUM(0.22*r.gmv) AS refund_effect
  FROM cleaned_orders r
  JOIN cleaned_orders d
    ON d.order_id=REGEXP_REPLACE(r.order_id,'-R$','')
   AND d.status='DELIVERED'
  WHERE r.status='REFUNDED'
    AND d.created_ist >= TIMESTAMP '2026-09-28 00:00:00'
    AND EXTRACT(HOUR FROM d.created_ist) BETWEEN 0 AND 3
  GROUP BY d.city_clean
), fixed AS (
  SELECT s.city AS city,
         COUNT(*) * 2300.0 *
         ((SELECT MAX(created_ist::date) FROM cleaned_orders
           WHERE status='DELIVERED'
             AND created_ist >= TIMESTAMP '2026-09-28 00:00:00')
          - DATE '2026-09-28' + 1) AS store_cost
  FROM stores s
  WHERE s.night_enabled=TRUE
  GROUP BY s.city_clean
)
SELECT n.city,
       (n.revenue+COALESCE(r.refund_effect,0)-n.rider_cost-7.0*n.orders
        -f.store_cost)/n.orders AS night_cm_per_order
FROM night_orders n
LEFT JOIN refunds r USING(city)
JOIN fixed f USING(city)
ORDER BY night_cm_per_order ASC
LIMIT 1;
