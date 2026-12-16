-- Вопрос 4: какова динамика отказов по месяцам за 2024-2025 годы
-- и растёт ли число отказов (с накопленным итогом)?
-- Приём: CTE + оконные функции SUM() OVER (ORDER BY ...) и LAG().

WITH monthly AS (
    SELECT
        DATE_TRUNC('month', f.stop_date)::date AS month,
        COUNT(*) AS failures_cnt,
        SUM(f.downtime_hours) AS total_downtime_hours,
        SUM(f.repair_cost) AS total_repair_cost
    FROM oilfield.failures f
    WHERE f.stop_date >= TIMESTAMP '2024-01-01'
      AND f.stop_date <  TIMESTAMP '2026-01-01'
    GROUP BY DATE_TRUNC('month', f.stop_date)
)
SELECT
    month,
    failures_cnt,
    total_downtime_hours,
    total_repair_cost,
    SUM(failures_cnt) OVER (ORDER BY month) AS cumulative_failures,
    ROUND(
        100.0 * (failures_cnt - LAG(failures_cnt) OVER (ORDER BY month))
        / NULLIF(LAG(failures_cnt) OVER (ORDER BY month), 0),
        2
    ) AS mom_change_pct
FROM monthly
ORDER BY month;