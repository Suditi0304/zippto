-- Contribution margin/order: night vs day

WITH base AS (
  SELECT o.*,
         CASE WHEN EXTRACT(HOUR FROM created_ist) BETWEEN 0 AND 3
              THEN 'night' ELSE 'day' END AS period,
         0.22 * (gmv - discount) + delivery_fee AS net_revenue,
         rc.rider_cost_per_order
  FROM cleaned_orders o
  JOIN cost_rider_by_hour rc
    ON rc.hour = EXTRACT(HOUR FROM o.created_ist)::int
  WHERE o.status='DELIVERED'
    AND o.created_ist >= TIMESTAMP '2026-09-28 00:00:00'
), refund_effect AS (
  SELECT CASE WHEN EXTRACT(HOUR FROM d.created_ist) BETWEEN 0 AND 3
              THEN 'night' ELSE 'day' END AS period,
         SUM(0.22 * r.gmv) AS refund_revenue_effect
  FROM cleaned_orders r
  JOIN cleaned_orders d
    ON d.order_id = REGEXP_REPLACE(r.order_id, '-R$', '')
   AND d.status='DELIVERED'
  WHERE r.status='REFUNDED'
    AND d.created_ist >= TIMESTAMP '2026-09-28 00:00:00'
  GROUP BY 1
), store_nights AS (
  SELECT COUNT(*) AS store_night_count
  FROM stores s
  CROSS JOIN GENERATE_SERIES(
    DATE '2026-09-28',
    (SELECT MAX(created_ist::date) FROM base),
    INTERVAL '1 day'
  ) n(night_date)
  WHERE s.night_enabled = TRUE
), totals AS (
  SELECT period, COUNT(*) AS orders,
         SUM(net_revenue) AS revenue,
         SUM(rider_cost_per_order) AS rider_cost
  FROM base GROUP BY period
)
SELECT t.period,
       (t.revenue + COALESCE(r.refund_revenue_effect,0)
        - t.rider_cost - 7.0*t.orders
        - CASE WHEN t.period='night'
               THEN sn.store_night_count*2300.0 ELSE 0 END
       ) / t.orders AS contribution_margin_per_order
FROM totals t
LEFT JOIN refund_effect r USING(period)
CROSS JOIN store_nights sn;
