-- Вопрос 5: какие отказы произошли в течение 30 дней после предыдущего
-- ремонта на той же скважине (повторные отказы) и какова их доля?
-- Приём: CTE + оконная функция LAG().

WITH events AS (
    SELECT well_id, end_date AS event_time,
           'repair'::text AS event_type, failure_id AS ref_id
    FROM oilfield.repairs
    WHERE end_date IS NOT NULL
    UNION ALL
    SELECT well_id, stop_date AS event_time,
           'failure'::text AS event_type, failure_id AS ref_id
    FROM oilfield.failures
),
ordered AS (
    SELECT well_id, event_time, event_type, ref_id,
           LAG(event_time) OVER (PARTITION BY well_id ORDER BY event_time) AS prev_event_time,
           LAG(event_type) OVER (PARTITION BY well_id ORDER BY event_time) AS prev_event_type
    FROM events
),
repeat_failures AS (
    SELECT well_id,
           ref_id AS failure_id,
           event_time AS failure_time,
           prev_event_time AS prev_repair_end,
           EXTRACT(DAY FROM (event_time - prev_event_time))::int AS days_since_repair
    FROM ordered
    WHERE event_type = 'failure'
      AND prev_event_type = 'repair'
      AND event_time - prev_event_time <= INTERVAL '30 days'
)
SELECT w.well_number,
       r.failure_id,
       r.failure_time,
       r.prev_repair_end,
       r.days_since_repair,
       ROUND(
           100.0 * COUNT(*) OVER ()
           / NULLIF((SELECT COUNT(*) FROM oilfield.failures), 0),
           2
       ) AS repeat_share_pct
FROM repeat_failures r
JOIN oilfield.wells w ON w.well_id = r.well_id
ORDER BY r.failure_time;