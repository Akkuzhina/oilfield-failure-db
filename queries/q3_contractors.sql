-- Вопрос 3: подрядчики и бригады с наименьшей продолжительностью ремонтов
SELECT
    c.contractor_name,
    rb.brigade_name,
    rt.repair_type_name,
    COUNT(*) AS repair_count,
    ROUND(AVG(
        EXTRACT(EPOCH FROM (r.repair_end_date - r.repair_start_date)) / 86400.0
    ), 2) AS avg_repair_days
FROM oilfield.repairs r
JOIN oilfield.repair_brigades rb ON rb.brigade_id = r.brigade_id
JOIN oilfield.contractors c ON c.contractor_id = rb.contractor_id
JOIN oilfield.repair_types rt ON rt.repair_type_id = r.repair_type_id
WHERE r.repair_status = 'completed'
  AND r.repair_start_date IS NOT NULL
  AND r.repair_end_date IS NOT NULL
GROUP BY c.contractor_name, rb.brigade_name, rt.repair_type_name
HAVING COUNT(*) >= 3
ORDER BY avg_repair_days ASC
LIMIT 10;