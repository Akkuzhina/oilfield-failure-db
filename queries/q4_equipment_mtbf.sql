-- Вопрос 4: оборудование с наибольшим числом отказов и наименьшим MTBF
WITH failure_stats AS (
    SELECT
        e.equipment_id,
        et.category,
        et.model_name,
        COUNT(*) AS failure_count,
        AVG(EXTRACT(EPOCH FROM (f.stop_date - er.start_date)) / 86400.0) AS avg_run_days
    FROM oilfield.failures f
    JOIN oilfield.equipment e ON e.equipment_id = f.equipment_id
    JOIN oilfield.equipment_types et ON et.equipment_type_id = e.equipment_type_id
    LEFT JOIN oilfield.equipment_runs er
        ON er.equipment_id = e.equipment_id
       AND er.start_date <= f.stop_date
       AND (er.end_date IS NULL OR er.end_date >= f.stop_date)
    GROUP BY e.equipment_id, et.category, et.model_name
)
SELECT
    category,
    model_name,
    COUNT(*) AS equipment_count,
    SUM(failure_count) AS total_failures,
    ROUND(AVG(avg_run_days), 2) AS avg_mtbf_days
FROM failure_stats
GROUP BY category, model_name
ORDER BY total_failures DESC, avg_mtbf_days ASC
LIMIT 10;