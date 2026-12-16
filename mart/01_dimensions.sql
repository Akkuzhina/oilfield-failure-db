-- dim_well — SCD-2 (история изменения статуса скважины)
-- dim_equipment, dim_cause, dim_date — обычные

DROP TABLE IF EXISTS oilfield.fact_failures CASCADE;
DROP TABLE IF EXISTS oilfield.dim_well CASCADE;
DROP TABLE IF EXISTS oilfield.dim_equipment CASCADE;
DROP TABLE IF EXISTS oilfield.dim_cause CASCADE;
DROP TABLE IF EXISTS oilfield.dim_date CASCADE;

-- dim_date: календарь 2024-2025
CREATE TABLE oilfield.dim_date (
    date_id     INTEGER PRIMARY KEY,
    full_date   DATE NOT NULL,
    year        INTEGER NOT NULL,
    quarter     INTEGER NOT NULL,
    month       INTEGER NOT NULL,
    month_name  VARCHAR(20) NOT NULL,
    day_of_week INTEGER NOT NULL,
    is_weekend  BOOLEAN NOT NULL
);

INSERT INTO oilfield.dim_date
SELECT
    TO_CHAR(d, 'YYYYMMDD')::int,
    d,
    EXTRACT(YEAR FROM d)::int,
    EXTRACT(QUARTER FROM d)::int,
    EXTRACT(MONTH FROM d)::int,
    CASE EXTRACT(MONTH FROM d)::int
        WHEN 1 THEN 'январь'   WHEN 2 THEN 'февраль'
        WHEN 3 THEN 'март'     WHEN 4 THEN 'апрель'
        WHEN 5 THEN 'май'      WHEN 6 THEN 'июнь'
        WHEN 7 THEN 'июль'     WHEN 8 THEN 'август'
        WHEN 9 THEN 'сентябрь' WHEN 10 THEN 'октябрь'
        WHEN 11 THEN 'ноябрь'  WHEN 12 THEN 'декабрь'
    END,
    EXTRACT(DOW FROM d)::int,
    EXTRACT(DOW FROM d)::int IN (0, 6)
FROM generate_series('2024-01-01'::date, '2025-12-31'::date, '1 day') AS d;

-- dim_cause
CREATE TABLE oilfield.dim_cause (
    cause_id    BIGINT PRIMARY KEY,
    cause_code  VARCHAR(32) NOT NULL,
    cause_group VARCHAR(32) NOT NULL,
    cause_name  VARCHAR(128) NOT NULL
);

INSERT INTO oilfield.dim_cause (cause_id, cause_code, cause_group, cause_name)
SELECT failure_cause_id, cause_code, cause_group, cause_name
FROM oilfield.failure_causes;

-- dim_equipment
CREATE TABLE oilfield.dim_equipment (
    equipment_id_sk   BIGSERIAL PRIMARY KEY,
    equipment_id      BIGINT NOT NULL,
    serial_number     VARCHAR(100) NOT NULL,
    equipment_type    VARCHAR(64) NOT NULL,
    type_code         VARCHAR(32) NOT NULL,
    model_name        VARCHAR(64),
    manufacturer      VARCHAR(64),
    install_date      DATE,
    decommission_date DATE
);

INSERT INTO oilfield.dim_equipment (
    equipment_id, serial_number, equipment_type, type_code,
    model_name, manufacturer, install_date, decommission_date
)
SELECT
    e.equipment_id,
    e.serial_number,
    et.type_name,
    et.type_code,
    em.model_name,
    em.manufacturer,
    e.install_date,
    e.decommission_date
FROM oilfield.equipment e
JOIN oilfield.equipment_types et ON et.equipment_type_id = e.equipment_type_id
LEFT JOIN oilfield.equipment_models em ON em.model_id = e.model_id;

-- dim_well, SCD-2 по well_status
CREATE TABLE oilfield.dim_well (
    well_id_sk         BIGSERIAL PRIMARY KEY,
    well_id            BIGINT NOT NULL,
    well_number        VARCHAR(32) NOT NULL,
    field_name         VARCHAR(64) NOT NULL,
    well_type          VARCHAR(16) NOT NULL,
    well_status        VARCHAR(16) NOT NULL,
    region             VARCHAR(64),
    commissioning_date DATE,
    valid_from         DATE NOT NULL,
    valid_to           DATE,
    is_current         BOOLEAN NOT NULL,
    version            INTEGER NOT NULL
);

-- Версия 1: начальный статус active
INSERT INTO oilfield.dim_well (
    well_id, well_number, field_name, well_type, well_status,
    region, commissioning_date, valid_from, valid_to, is_current, version
)
SELECT
    well_id, well_number, field_name, well_type,
    'active',
    region,
    commissioning_date,
    commissioning_date,
    CASE WHEN well_status <> 'active'
         THEN (commissioning_date + INTERVAL '2 years')::date
    END,
    CASE WHEN well_status <> 'active' THEN FALSE ELSE TRUE END,
    1
FROM oilfield.wells;

-- Версия 2: текущий статус (только если он отличается от active)
INSERT INTO oilfield.dim_well (
    well_id, well_number, field_name, well_type, well_status,
    region, commissioning_date, valid_from, valid_to, is_current, version
)
SELECT
    well_id, well_number, field_name, well_type,
    well_status,
    region,
    commissioning_date,
    (commissioning_date + INTERVAL '2 years')::date,
    NULL,
    TRUE,
    2
FROM oilfield.wells
WHERE well_status <> 'active';