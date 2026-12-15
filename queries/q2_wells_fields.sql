-- Вопрос 2: скважины и месторождения с наибольшими потерями добычи
WITH lost AS (
    SELECT
        w.well_id,
        w.well_number,
        fl.field_name,
        SUM(
            EXTRACT(EPOCH FROM (f.restore_date - f.stop_date)) / 86400.0
            * f.stop_oil_rate
        ) AS lost_oil_tons
    FROM oilfield.failures f
    JOIN oilfield.equipment e ON e.equipment_id = f.equipment_id
    JOIN oilfield.wells w ON w.well_id = e.well_id
    JOIN oilfield.fields fl ON fl.field_id = w.field_id
    WHERE f.restore_date IS NOT NULL
      AND f.stop_oil_rate IS NOT NULL
    GROUP BY w.well_id, w.well_number, fl.field_name
)
SELECT field_name, well_number, ROUND(lost_oil_tons, 2) AS lost_oil_tons
FROM lost
ORDER BY lost_oil_tons DESC
LIMIT 10;