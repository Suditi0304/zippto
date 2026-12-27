-- Raw rows with UTC-stamped timestamps

SELECT COUNT(*) AS utc_stamped_raw_rows
FROM raw_orders
WHERE RIGHT(created_at,1)='Z';
