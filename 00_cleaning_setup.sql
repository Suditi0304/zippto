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
