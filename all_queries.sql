-- Run 00_cleaning_setup.sql first, after importing source CSVs.

-- Assumes the CSV files have been imported into raw_orders,
-- stores, cost_rider_by_hour and experiment_assignment.
-- Timestamp convention: Z = UTC; timestamps without Z = IST.

CREATE TEMP TABLE cleaned_orders AS
WITH parsed AS (
  SELECT o.*,
         CASE
           WHEN RIGHT(created_at, 1) = 'Z'
             THEN (created_at::timestamptz AT TIME ZONE 'Asia/Kolkata')
           ELSE created_at::timestamp
         END AS created_ist,
         CASE
           WHEN LOWER(TRIM(city)) IN ('bengaluru','bangalore','blr') THEN 'Bengaluru'
           WHEN LOWER(TRIM(city)) IN ('mumbai','bombay') THEN 'Mumbai'
           WHEN LOWER(TRIM(city)) IN ('gurugram','gurgaon') THEN 'Gurugram'
           WHEN LOWER(TRIM(city)) IN ('hyderabad','hyd') THEN 'Hyderabad'
           ELSE TRIM(city)
         END AS city_clean,
         ROW_NUMBER() OVER (
           PARTITION BY order_id
           ORDER BY CASE WHEN source_system='app' THEN 0 ELSE 1 END
         ) AS rn
  FROM raw_orders o
)
SELECT order_id, customer_id, store_id, rider_id, city_clean,
       created_ist, status, gmv, discount, delivery_fee,
       promised_minutes, delivered_minutes, is_test
FROM parsed
WHERE rn=1 AND COALESCE(is_test,FALSE)=FALSE;

-- The source files also need these table names and columns:
-- stores(store_id, city, night_enabled)
-- cost_rider_by_hour(hour, rider_cost_per_order)
-- experiment_assignment(customer_id, experiment_group, assigned_at)



-- Q1: Delivered orders (all 16 weeks)
SELECT COUNT(*) AS delivered_orders
FROM cleaned_orders
WHERE status = 'DELIVERED';


-- Q2: Net GMV by city since launch (ranked)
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


-- Q3: Night order share since launch
SELECT 100.0 * COUNT(*) FILTER (
         WHERE EXTRACT(HOUR FROM created_ist) BETWEEN 0 AND 3
       ) / COUNT(*) AS night_order_share_pct
FROM cleaned_orders
WHERE status='DELIVERED'
  AND created_ist >= TIMESTAMP '2026-09-28 00:00:00';


-- Q4: Night and day AOV since launch
SELECT CASE WHEN EXTRACT(HOUR FROM created_ist) BETWEEN 0 AND 3
              THEN 'night' ELSE 'day' END AS period,
       AVG(gmv) AS average_order_value
FROM cleaned_orders
WHERE status='DELIVERED'
  AND created_ist >= TIMESTAMP '2026-09-28 00:00:00'
GROUP BY 1;


-- Q5: On-time delivery % since launch
SELECT CASE WHEN EXTRACT(HOUR FROM created_ist) BETWEEN 0 AND 3
              THEN 'night' ELSE 'day' END AS period,
       100.0 * AVG((delivered_minutes <= promised_minutes)::int) AS on_time_pct
FROM cleaned_orders
WHERE status='DELIVERED'
  AND created_ist >= TIMESTAMP '2026-09-28 00:00:00'
GROUP BY 1;


-- Q6: Contribution margin/order: night vs day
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


-- Q7: City with most negative night contribution margin/order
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


-- Q8: Night repeat rate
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


-- Q9: Refund rate: night vs day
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


-- Q10: Duplicate order rows removed
SELECT COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_order_rows
FROM raw_orders;


-- Q11: Raw rows with UTC-stamped timestamps
SELECT COUNT(*) AS utc_stamped_raw_rows
FROM raw_orders
WHERE RIGHT(created_at,1)='Z';


-- Q12: Experiment night orders per assigned user and lift
WITH night_counts AS (
  SELECT customer_id, COUNT(*) AS night_orders
  FROM cleaned_orders
  WHERE status='DELIVERED'
    AND created_ist >= TIMESTAMP '2026-09-28 00:00:00'
    AND EXTRACT(HOUR FROM created_ist) BETWEEN 0 AND 3
  GROUP BY customer_id
), group_rates AS (
  SELECT a.experiment_group,
         COUNT(*) AS assigned_users,
         SUM(COALESCE(n.night_orders,0)) AS night_orders,
         AVG(COALESCE(n.night_orders,0)::numeric) AS orders_per_assigned_user
  FROM experiment_assignment a
  LEFT JOIN night_counts n USING(customer_id)
  GROUP BY a.experiment_group
)
SELECT *,
       100.0 * (
         MAX(orders_per_assigned_user) FILTER
           (WHERE experiment_group='free_delivery') /
         MAX(orders_per_assigned_user) FILTER
           (WHERE experiment_group='control') - 1
       ) OVER () AS lift_pct
FROM group_rates;

