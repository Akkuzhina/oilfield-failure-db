-- Вопрос 1: какие 3 скважины дали наибольший суммарный простой
-- за 2024-2025 и какова их доля в общем простое?
-- Приём: оконные функции RANK() и SUM() OVER ().

WITH well_downtime AS (
    SELECT
        f.well_id,
        SUM(f.downtime_hours) AS total_downtime_hours
    FROM oilfield.failures f
    WHERE f.stop_date >= TIMESTAMP '2024-01-01'
      AND f.stop_date <  TIMESTAMP '2026-01-01'
    GROUP BY f.well_id
),
ranked AS (
    SELECT
        w.well_number,
        w.field_name,
        w.region,
        wd.total_downtime_hours,
        RANK() OVER (ORDER BY wd.total_downtime_hours DESC) AS rank,
        ROUND(
            100.0 * wd.total_downtime_hours
            / NULLIF(SUM(wd.total_downtime_hours) OVER (), 0),
            2
        ) AS share_pct
    FROM well_downtime wd
    JOIN oilfield.wells w ON w.well_id = wd.well_id
)
SELECT well_number,
       field_name,
       region,
       total_downtime_hours,
       share_pct,
       rank
FROM ranked
WHERE rank <= 3
ORDER BY rank;