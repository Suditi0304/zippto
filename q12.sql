-- Experiment night orders per assigned user and lift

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
