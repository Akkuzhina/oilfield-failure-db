-- Тесты функции oilfield.calc_cost_per_hour: 4 сценария
-- 1) обычный случай, 2) несуществующий ID, 3) NULL-поля, 4) деление на 0

-- 1. Обычный случай: отказ с repair_cost и downtime_hours
SELECT failure_id,
       repair_cost,
       downtime_hours,
       oilfield.calc_cost_per_hour(failure_id) AS cost_per_hour
FROM oilfield.failures
WHERE repair_cost IS NOT NULL
  AND downtime_hours IS NOT NULL
ORDER BY failure_id
LIMIT 3;

-- 2. NULL: несуществующий failure_id
SELECT oilfield.calc_cost_per_hour(-1) AS cost_per_hour;

-- 3. NULL: отказ без стоимости или без простоя (open / cancelled / in_repair)
SELECT failure_id,
       repair_cost,
       downtime_hours,
       failure_status,
       oilfield.calc_cost_per_hour(failure_id) AS cost_per_hour
FROM oilfield.failures
WHERE repair_cost IS NULL OR downtime_hours IS NULL
ORDER BY failure_id
LIMIT 3;

-- 4. Деление на 0: искусственно, с откатом
BEGIN;
UPDATE oilfield.failures SET downtime_hours = 0 WHERE failure_id = 1;
SELECT oilfield.calc_cost_per_hour(1) AS cost_per_hour_zero;
ROLLBACK;