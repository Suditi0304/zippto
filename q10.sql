-- Duplicate order rows removed

SELECT COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_order_rows
FROM raw_orders;
