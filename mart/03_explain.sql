-- Витрина Kimball, часть 3: проверка через EXPLAIN ANALYZE
-- Сравнение «звезда» (fact + dim) vs 3НФ-ядро, проверка SCD-2 «на дату»

-- 1. Звезда: топ-3 скважины по простоям через fact_failures + dim_well
EXPLAIN (ANALYZE, BUFFERS)
SELECT dw.well_number,
       dw.field_name,
       SUM(ff.downtime_hours) AS total_downtime_hours
FROM oilfield.fact_failures ff
JOIN oilfield.dim_well dw ON dw.well_id_sk = ff.well_id_sk
WHERE ff.date_id BETWEEN 20240101 AND 20251231
GROUP BY dw.well_number, dw.field_name
ORDER BY total_downtime_hours DESC
LIMIT 3;

-- 2. То же через 3НФ-ядро (failures + wells)
EXPLAIN (ANALYZE, BUFFERS)
SELECT w.well_number,
       w.field_name,
       SUM(f.downtime_hours) AS total_downtime_hours
FROM oilfield.failures f
JOIN oilfield.wells w ON w.well_id = f.well_id
WHERE f.stop_date >= TIMESTAMP '2024-01-01'
  AND f.stop_date <  TIMESTAMP '2026-01-01'
GROUP BY w.well_number, w.field_name
ORDER BY total_downtime_hours DESC
LIMIT 3;

-- 3. SCD-2 «на дату»: отчёт по статусам скважин на 2024-06-30
EXPLAIN (ANALYZE, BUFFERS)
SELECT dw.well_status,
       COUNT(*) AS failures_cnt,
       SUM(ff.downtime_hours) AS total_downtime_hours
FROM oilfield.fact_failures ff
JOIN oilfield.dim_well dw ON dw.well_id_sk = ff.well_id_sk
WHERE ff.date_id <= 20240630
GROUP BY dw.well_status
ORDER BY total_downtime_hours DESC;

-- 4. Сравнение: сколько строк fact_failures vs failures (должно совпадать)
SELECT 'fact_failures' AS t, COUNT(*) FROM oilfield.fact_failures
UNION ALL
SELECT 'failures', COUNT(*) FROM oilfield.failures;

-- 5. SCD-2: распределение версий dim_well
SELECT version,
       COUNT(*) AS wells,
       SUM(CASE WHEN is_current THEN 1 ELSE 0 END) AS current_versions
FROM oilfield.dim_well
GROUP BY version
ORDER BY version;