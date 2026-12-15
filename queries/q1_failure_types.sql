-- Вопрос 1: какие типы и причины отказов дают наибольший простой и потери
SELECT
    ft.failure_type_name,
    fr.failure_reason_name,
    COUNT(*) AS failure_count,
    SUM(f.restore_date - f.stop_date) AS total_downtime,
    ROUND(SUM(
        EXTRACT(EPOCH FROM (f.restore_date - f.stop_date)) / 86400.0
        * f.stop_oil_rate
    ), 2) AS lost_oil_tons
FROM oilfield.failures f
JOIN oilfield.failure_types ft ON ft.failure_type_id = f.failure_type_id
JOIN oilfield.failure_reasons fr ON fr.failure_reason_id = f.failure_reason_id
WHERE f.restore_date IS NOT NULL
  AND f.stop_oil_rate IS NOT NULL
GROUP BY ft.failure_type_name, fr.failure_reason_name
ORDER BY total_downtime DESC
LIMIT 10;