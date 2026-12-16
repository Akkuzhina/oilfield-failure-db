-- Вопрос 3: каково среднее время восстановления (MTTR) по каждому типу
-- оборудования и какие типы восстанавливаются дольше всего?
-- Приём: коррелированный подзапрос.

SELECT
    et.type_code,
    et.type_name,
    (
        SELECT COUNT(*)
        FROM oilfield.failures f
        JOIN oilfield.equipment e ON e.equipment_id = f.equipment_id
        WHERE e.equipment_type_id = et.equipment_type_id
          AND f.downtime_hours IS NOT NULL
    ) AS failures_cnt,
    (
        SELECT ROUND(AVG(f.downtime_hours), 2)
        FROM oilfield.failures f
        JOIN oilfield.equipment e ON e.equipment_id = f.equipment_id
        WHERE e.equipment_type_id = et.equipment_type_id
          AND f.downtime_hours IS NOT NULL
    ) AS mttr_hours,
    (
        SELECT MAX(f.downtime_hours)
        FROM oilfield.failures f
        JOIN oilfield.equipment e ON e.equipment_id = f.equipment_id
        WHERE e.equipment_type_id = et.equipment_type_id
          AND f.downtime_hours IS NOT NULL
    ) AS max_downtime_hours
FROM oilfield.equipment_types et
ORDER BY mttr_hours DESC NULLS LAST;