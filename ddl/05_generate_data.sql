-- 01_generate_data.sql

TRUNCATE oilfield.equipment_runs, oilfield.repairs, oilfield.repair_brigades,
         oilfield.contractors, oilfield.repair_types, oilfield.failures,
         oilfield.failure_reasons, oilfield.failure_types,
         oilfield.equipment, oilfield.equipment_types,
         oilfield.wells, oilfield.fields
RESTART IDENTITY CASCADE;

-- Справочники

INSERT INTO oilfield.fields (field_name, region) VALUES
('Приобское', 'ХМАО'),
('Самотлорское', 'ХМАО'),
('Ромашкинское', 'Татарстан'),
('Арланское', 'Башкортостан'),
('Приразломное', 'Архангельская обл.');

INSERT INTO oilfield.wells (field_id, well_number, well_status, commissioning_date)
SELECT
    f.field_id,
    'W-' || f.field_id || '-' || gs,
    (ARRAY['active','active','active','under_repair','inactive'])[1 + (random()*4)::int],
    '2015-01-01'::date + (random() * 2000)::int
FROM oilfield.fields f
CROSS JOIN generate_series(1, 10) gs;

INSERT INTO oilfield.equipment_types (category, model_name, manufacturer, qnom, hsp) VALUES
('ЭЦН', 'ЭЦН-50', 'Новомет', 50, 2000),
('ЭЦН', 'ЭЦН-80', 'Новомет', 80, 2500),
('ЭЦН', 'ЭЦН-125', 'Борец', 125, 3000),
('ШГН', 'НСВ-44', 'Ижнефтемаш', NULL, NULL),
('ШГН', 'НСВ-57', 'Ижнефтемаш', NULL, NULL),
('Пакер', 'ПМ-100', 'Пакер', NULL, NULL),
('Кабель', 'КПБК-3х4', 'Камкабель', NULL, NULL),
('Станция управления', 'СУ-ЭЦН-01', 'Электон', NULL, NULL);

INSERT INTO oilfield.equipment (equipment_type_id, well_id, serial_number, install_date, removal_date)
SELECT
    et.equipment_type_id,
    w.well_id,
    'SN-' || et.equipment_type_id || '-' || w.well_id || '-' || gs,
    w.commissioning_date + (random() * 365)::int,
    CASE WHEN random() < 0.1 THEN w.commissioning_date + (random() * 1500 + 500)::int ELSE NULL END
FROM oilfield.wells w
CROSS JOIN generate_series(1, 3) gs
JOIN oilfield.equipment_types et ON et.equipment_type_id = 1 + ((w.well_id + gs) % 8);

INSERT INTO oilfield.failure_types (failure_type_name, description) VALUES
('Износ', 'Потеря работоспособности вследствие износа элементов'),
('Перегрев', 'Превышение допустимой температуры работы'),
('Повреждение', 'Механическое повреждение оборудования'),
('Нарушение герметичности', 'Потеря герметичности соединений'),
('Обрыв', 'Разрушение или обрыв конструктивного элемента');

INSERT INTO oilfield.failure_reasons (failure_reason_name, cause_group, description) VALUES
('Коррозия', 'technical', 'Химическое разрушение металла'),
('Абразивный износ', 'technical', 'Истирание механическими примесями'),
('Заводской дефект', 'technical', 'Брак изготовителя'),
('Нарушение режима эксплуатации', 'operational', 'Работа вне допустимых параметров'),
('Ошибка при обслуживании', 'maintenance', 'Неверные действия персонала'),
('Нарушение регламента', 'human', 'Несоблюдение инструкций'),
('Причина не установлена', 'unknown', 'Причина не определена');

INSERT INTO oilfield.repair_types (repair_type_name, is_major) VALUES
('Текущий ремонт', FALSE),
('Капитальный ремонт', TRUE),
('Подземный ремонт', FALSE),
('Наземный ремонт', FALSE);

INSERT INTO oilfield.contractors (contractor_name) VALUES
('ООО «Нефтесервис»'),
('ООО «РемНефть»'),
('АО «СервисБур»'),
('ООО «ТехСервис»'),
('ООО «ПромРемонт»');

INSERT INTO oilfield.repair_brigades (contractor_id, brigade_name)
SELECT
    c.contractor_id,
    'Бригада №' || gs
FROM oilfield.contractors c
CROSS JOIN generate_series(1, 2) gs;

-- Отказы: 150 единиц оборудования × 10 = 1500

WITH base1 AS (
    SELECT
        e.equipment_id,
        e.install_date + (n * 60 + (random() * 20)::int) * INTERVAL '1 day' AS stop_dt
    FROM oilfield.equipment e
    CROSS JOIN generate_series(1, 5) n
)
INSERT INTO oilfield.failures (
    equipment_id, failure_type_id, failure_reason_id,
    stop_date, restore_date, stop_oil_rate, description
)
SELECT
    equipment_id,
    1 + (random() * 4)::int,
    1 + (random() * 6)::int,
    stop_dt,
    stop_dt + (random() * 60 + 1)::int * INTERVAL '1 day',
    50 + (random() * 200)::numeric(12,3),
    'Сгенерированный отказ'
FROM base1;

WITH base2 AS (
    SELECT
        e.equipment_id,
        e.install_date + (random() * 1000)::int * INTERVAL '1 day' AS stop_dt
    FROM oilfield.equipment e
    CROSS JOIN generate_series(1, 3) n
)
INSERT INTO oilfield.failures (
    equipment_id, failure_type_id, failure_reason_id,
    stop_date, restore_date, stop_oil_rate, description
)
SELECT
    equipment_id,
    1 + (random() * 4)::int,
    1 + (random() * 6)::int,
    stop_dt,
    stop_dt + (random() * 60 + 10)::int * INTERVAL '1 day',
    50 + (random() * 200)::numeric(12,3),
    'Сгенерированный отказ (доп.)'
FROM base2;

WITH base3 AS (
    SELECT
        e.equipment_id,
        e.install_date + (random() * 1200)::int * INTERVAL '1 day' AS stop_dt
    FROM oilfield.equipment e
    CROSS JOIN generate_series(1, 2) n
)
INSERT INTO oilfield.failures (
    equipment_id, failure_type_id, failure_reason_id,
    stop_date, restore_date, stop_oil_rate, description
)
SELECT
    equipment_id,
    1 + (random() * 4)::int,
    1 + (random() * 6)::int,
    stop_dt,
    stop_dt + (random() * 60 + 5)::int * INTERVAL '1 day',
    50 + (random() * 200)::numeric(12,3),
    'Сгенерированный отказ (страховочный)'
FROM base3;

-- Интервалы работы

WITH ordered_failures AS (
    SELECT
        f.equipment_id,
        f.stop_date,
        f.restore_date,
        ROW_NUMBER() OVER (PARTITION BY f.equipment_id ORDER BY f.stop_date) AS rn,
        LAG(f.restore_date) OVER (PARTITION BY f.equipment_id ORDER BY f.stop_date) AS prev_restore
    FROM oilfield.failures f
),
candidate_runs AS (
    SELECT
        e.equipment_id,
        e.install_date AS start_date,
        MIN(of.stop_date) AS end_date
    FROM oilfield.equipment e
    JOIN ordered_failures of ON of.equipment_id = e.equipment_id AND of.rn = 1
    GROUP BY e.equipment_id, e.install_date
    HAVING MIN(of.stop_date) > e.install_date

    UNION ALL

    SELECT
        of.equipment_id,
        of.prev_restore,
        of.stop_date
    FROM ordered_failures of
    WHERE of.rn > 1
      AND of.prev_restore IS NOT NULL
      AND of.stop_date > of.prev_restore

    UNION ALL

    SELECT
        of.equipment_id,
        of.restore_date,
        NULL
    FROM ordered_failures of
    WHERE of.rn = (SELECT MAX(rn) FROM ordered_failures WHERE equipment_id = of.equipment_id)
      AND of.restore_date IS NOT NULL
)
INSERT INTO oilfield.equipment_runs (equipment_id, start_date, end_date)
SELECT equipment_id, start_date, end_date
FROM candidate_runs
WHERE end_date IS NULL OR end_date > start_date;

-- Ремонты

INSERT INTO oilfield.repairs (
    failure_id, repair_type_id, brigade_id,
    repair_start_date, repair_end_date, repair_status
)
SELECT
    f.failure_id,
    1 + (random() * 3)::int,
    1 + (random() * 9)::int,
    f.stop_date + (random() * 3)::int * INTERVAL '1 day',
    f.restore_date,
    'completed'
FROM oilfield.failures f
WHERE f.restore_date IS NOT NULL
  AND random() < 0.8;

INSERT INTO oilfield.repairs (
    failure_id, repair_type_id, brigade_id,
    repair_start_date, repair_end_date, repair_status
)
SELECT
    f.failure_id,
    1 + (random() * 3)::int,
    1 + (random() * 9)::int,
    f.stop_date + (random() * 3)::int * INTERVAL '1 day',
    NULL,
    'in_progress'
FROM oilfield.failures f
WHERE f.restore_date IS NULL
  AND random() < 0.5;

-- Проверка

SELECT 'failures' AS t, count(*) FROM oilfield.failures
UNION ALL SELECT 'equipment', count(*) FROM oilfield.equipment
UNION ALL SELECT 'repairs', count(*) FROM oilfield.repairs
UNION ALL SELECT 'equipment_runs', count(*) FROM oilfield.equipment_runs;