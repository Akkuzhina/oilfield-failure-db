-- Вопрос 5: виды ремонтов по количеству и суммарной продолжительности
SELECT
    rt.repair_type_name,
    COUNT(*) AS repair_count,
    SUM(
        EXTRACT(EPOCH FROM (r.repair_end_date - r.repair_start_date)) / 86400.0
    ) AS total_repair_days,
    ROUND(AVG(
        EXTRACT(EPOCH FROM (r.repair_end_date - r.repair_start_date)) / 86400.0
    ), 2) AS avg_repair_days
FROM oilfield.repairs r
JOIN oilfield.repair_types rt ON rt.repair_type_id = r.repair_type_id
WHERE r.repair_status = 'completed'
  AND r.repair_start_date IS NOT NULL
  AND r.repair_end_date IS NOT NULL
GROUP BY rt.repair_type_name
ORDER BY total_repair_days DESC;