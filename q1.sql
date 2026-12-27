-- Delivered orders (all 16 weeks)

SELECT COUNT(*) AS delivered_orders
FROM cleaned_orders
WHERE status = 'DELIVERED';
