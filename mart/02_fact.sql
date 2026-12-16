-- таблица фактов
-- fact_failures — денормализованный факт отказов со ссылками на измерения

DROP TABLE IF EXISTS oilfield.fact_failures CASCADE;

CREATE TABLE oilfield.fact_failures (
    failure_sk      BIGSERIAL PRIMARY KEY,
    failure_id      BIGINT NOT NULL,
    date_id         INTEGER NOT NULL,
    well_id_sk      BIGINT NOT NULL,
    equipment_id_sk BIGINT NOT NULL,
    cause_id        BIGINT NOT NULL,
    downtime_hours  INTEGER,
    repair_cost     NUMERIC(12,2),
    severity        VARCHAR(16) NOT NULL,
    failure_status  VARCHAR(16) NOT NULL
);

INSERT INTO oilfield.fact_failures (
    failure_id, date_id, well_id_sk, equipment_id_sk, cause_id,
    downtime_hours, repair_cost, severity, failure_status
)
SELECT
    f.failure_id,
    TO_CHAR(f.stop_date, 'YYYYMMDD')::int AS date_id,
    dw.well_id_sk,
    de.equipment_id_sk,
    f.failure_cause_id,
    f.downtime_hours,
    f.repair_cost,
    f.severity,
    f.failure_status
FROM oilfield.failures f
JOIN oilfield.dim_well dw
  ON dw.well_id = f.well_id
 AND f.stop_date::date >= dw.valid_from
 AND (dw.valid_to IS NULL OR f.stop_date::date < dw.valid_to)
JOIN oilfield.dim_equipment de
  ON de.equipment_id = f.equipment_id;