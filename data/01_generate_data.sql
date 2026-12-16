-- Сброс перед заполнением
TRUNCATE oilfield.failure_status_history,
         oilfield.repairs,
         oilfield.failures,
         oilfield.equipment,
         oilfield.personnel,
         oilfield.failure_causes,
         oilfield.equipment_models,
         oilfield.equipment_types,
         oilfield.wells
RESTART IDENTITY CASCADE;

-- Скважины: 20
INSERT INTO oilfield.wells (
    well_id, well_number, field_name, well_type, well_status, region, commissioning_date
)
OVERRIDING SYSTEM VALUE
SELECT
    g,
    'Скв-' || LPAD(g::text, 3, '0'),
    (ARRAY['Северное','Восточное','Западное','Южное'])[1 + (g % 4)],
    (ARRAY['oil','gas','injection','monitoring'])[1 + (g % 4)],
    (ARRAY['active','active','active','repair','mothballed','decommissioned'])[1 + (g % 6)],
    (ARRAY['Тюменская','ХМАО','ЯНАО','Татарстан'])[1 + (g % 4)],
    DATE '2010-01-01' + (g * 90)
FROM generate_series(1, 20) g;

-- Типы оборудования: 8
INSERT INTO oilfield.equipment_types (equipment_type_id, type_code, type_name)
OVERRIDING SYSTEM VALUE
VALUES
    (1, 'ESP', 'Электроцентробежный насос'),
    (2, 'SRP', 'Штанговый глубинный насос'),
    (3, 'PCP', 'Винтовой насос'),
    (4, 'GL',  'Газлифт'),
    (5, 'WH',  'Устьевая арматура'),
    (6, 'PK',  'Пакер'),
    (7, 'TB',  'НКТ'),
    (8, 'SN',  'Датчик телеметрии');

-- Модели: 120 (по 15 на тип)
INSERT INTO oilfield.equipment_models (
    model_id, model_code, model_name, manufacturer, equipment_type_id, nominal_life_h
)
OVERRIDING SYSTEM VALUE
SELECT
    g,
    'MDL-' || LPAD(g::text, 4, '0'),
    'Модель ' || g,
    (ARRAY['Производитель А','Производитель Б','Производитель В','Производитель Г','Производитель Д'])[1 + (g % 5)],
    1 + ((g - 1) / 15),
    1000 + ((g * 137) % 10000)
FROM generate_series(1, 120) g;

-- Причины: 120 (3 группы × 40)
INSERT INTO oilfield.failure_causes (
    failure_cause_id, cause_code, cause_group, cause_name
)
OVERRIDING SYSTEM VALUE
SELECT
    g,
    CASE WHEN g <= 40  THEN 'MECH-' || LPAD(g::text, 3, '0')
         WHEN g <= 80  THEN 'ELEC-' || LPAD((g - 40)::text, 3, '0')
         ELSE               'TECH-' || LPAD((g - 80)::text, 3, '0')
    END,
    CASE WHEN g <= 40  THEN 'mechanical'
         WHEN g <= 80  THEN 'electrical'
         ELSE               'technological'
    END,
    CASE WHEN g <= 40
         THEN (ARRAY['Износ','Коррозия','Производственный дефект','Перегрузка'])
              [1 + (g % 4)] || ', мех. тип ' || g
         WHEN g <= 80
         THEN (ARRAY['Отказ электропитания','Отказ управления','Отказ датчика','Короткое замыкание'])
              [1 + ((g - 40) % 4)] || ', эл. тип ' || (g - 40)
         ELSE (ARRAY['Солеотложения','Пескопроявление','Парафиноотложения','Гидратообразование'])
              [1 + ((g - 80) % 4)] || ', тех. тип ' || (g - 80)
    END
FROM generate_series(1, 120) g;

-- Сотрудники: 100
INSERT INTO oilfield.personnel (employee_id, full_name, position, brigade)
OVERRIDING SYSTEM VALUE
SELECT
    g,
    'Сотрудник ' || LPAD(g::text, 3, '0') || ' ' ||
        (ARRAY['Иванов','Петров','Сидоров','Кузнецов','Смирнов'])[1 + (g % 5)] || ' ' ||
        (ARRAY['А.','Б.','В.','Г.','Д.'])[1 + (g % 5)] || '.',
    (ARRAY['Оператор','Мастер','Инженер','Механик'])[1 + (g % 4)],
    (ARRAY['Бригада 1','Бригада 2','Бригада 3'])[1 + (g % 3)]
FROM generate_series(1, 100) g;

-- Оборудование: 100 (5 на скважину)
INSERT INTO oilfield.equipment (
    equipment_id, well_id, equipment_type_id, model_id,
    serial_number, install_date, decommission_date
)
OVERRIDING SYSTEM VALUE
SELECT
    g,
    1 + ((g - 1) / 5),
    1 + ((g - 1) % 8),
    ((1 + ((g - 1) % 8)) - 1) * 15 + 1 + ((g * 7) % 15),
    'SN-' || LPAD(g::text, 6, '0'),
    DATE '2020-01-01' + ((g * 7) % 1500),
    CASE WHEN g % 10 = 0
         THEN (DATE '2020-01-01' + ((g * 7) % 1500) + 365)::date
    END
FROM generate_series(1, 100) g;

-- Отказы: 10 000 (6000 в 2024, 4000 в 2025)
INSERT INTO oilfield.failures (
    failure_id, equipment_id, well_id, failure_cause_id,
    stop_date, detection_date, restore_date, downtime_hours,
    severity, failure_status, repair_cost, description
)
OVERRIDING SYSTEM VALUE
SELECT
    g,
    1 + ((g - 1) % 100),
    1 + (((g - 1) % 100) / 5),
    1 + ((g - 1) % 120),
    CASE WHEN g <= 6000
         THEN TIMESTAMP '2024-01-01' + ((g * 7) % 365) * INTERVAL '1 day'
              + ((g * 13) % 24) * INTERVAL '1 hour'
         ELSE TIMESTAMP '2025-01-01' + ((g * 7) % 365) * INTERVAL '1 day'
              + ((g * 13) % 24) * INTERVAL '1 hour'
    END,
    CASE WHEN g <= 6000
         THEN TIMESTAMP '2024-01-01' + ((g * 7) % 365) * INTERVAL '1 day'
              + ((g * 13) % 24) * INTERVAL '1 hour'
         ELSE TIMESTAMP '2025-01-01' + ((g * 7) % 365) * INTERVAL '1 day'
              + ((g * 13) % 24) * INTERVAL '1 hour'
    END + ((g % 24) + 1) * INTERVAL '1 hour',
    CASE WHEN (g % 20) <= 12
         THEN (CASE WHEN g <= 6000
                    THEN TIMESTAMP '2024-01-01' + ((g * 7) % 365) * INTERVAL '1 day'
                         + ((g * 13) % 24) * INTERVAL '1 hour'
                    ELSE TIMESTAMP '2025-01-01' + ((g * 7) % 365) * INTERVAL '1 day'
                         + ((g * 13) % 24) * INTERVAL '1 hour'
               END) + (((g * 5) % 168) + 1) * INTERVAL '1 hour'
    END,
    CASE WHEN (g % 20) <= 12 THEN ((g * 5) % 168) + 1 END,
    CASE WHEN g % 100 <= 49 THEN 'minor'
         WHEN g % 100 <= 84 THEN 'major'
         ELSE 'critical'
    END,
    CASE WHEN g % 20 <= 12 THEN 'closed'
         WHEN g % 20 <= 16 THEN 'in_repair'
         WHEN g % 20 <= 18 THEN 'open'
         ELSE 'cancelled'
    END,
    CASE WHEN (g % 20) <= 12 THEN (1000 + ((g * 13) % 50000))::numeric(12,2) END,
    'Отказ оборудования #' || g || ': ' ||
        CASE g % 3
            WHEN 0 THEN 'коррозия'
            WHEN 1 THEN 'износ'
            ELSE 'сбой электроники'
        END
FROM generate_series(1, 10000) g;

-- Ремонты: 5 000 (по первым 5000 закрытых)
INSERT INTO oilfield.repairs (
    repair_id, failure_id, well_id, start_date, end_date,
    repair_type, employee_id, cost, result
)
OVERRIDING SYSTEM VALUE
SELECT
    ROW_NUMBER() OVER (ORDER BY failure_id),
    failure_id,
    well_id,
    stop_date + INTERVAL '30 minutes',
    restore_date,
    CASE WHEN failure_id % 3 = 0 THEN 'current'
         WHEN failure_id % 3 = 1 THEN 'major'
         ELSE 'emergency'
    END,
    1 + (failure_id % 100),
    (500 + (failure_id * 7) % 30000)::numeric(12,2),
    CASE WHEN failure_id % 10 <= 1 THEN 'replaced'
         WHEN failure_id % 10 = 2 THEN 'deferred'
         ELSE 'fixed'
    END
FROM (
    SELECT failure_id, well_id, stop_date, restore_date
    FROM oilfield.failures
    WHERE failure_status = 'closed'
    ORDER BY failure_id
    LIMIT 5000
) AS closed_failures;

-- История статусов: ~25 000
INSERT INTO oilfield.failure_status_history (
    history_id, failure_id, well_id, failure_status,
    changed_at, changed_by, comment
)
OVERRIDING SYSTEM VALUE
SELECT
    ROW_NUMBER() OVER (ORDER BY changed_at, failure_id, failure_status),
    failure_id,
    well_id,
    failure_status,
    changed_at,
    1 + (failure_id % 100),
    comment
FROM (
    SELECT failure_id, well_id, 'open'::varchar AS failure_status,
           stop_date AS changed_at, 'Отказ зарегистрирован' AS comment
    FROM oilfield.failures
    UNION ALL
    SELECT failure_id, well_id, 'in_repair',
           stop_date + INTERVAL '2 hours', 'Передан в ремонт'
    FROM oilfield.failures
    WHERE failure_status IN ('in_repair', 'closed')
    UNION ALL
    SELECT failure_id, well_id, 'closed',
           restore_date, 'Отказ закрыт'
    FROM oilfield.failures
    WHERE failure_status = 'closed'
    UNION ALL
    SELECT failure_id, well_id, 'cancelled',
           stop_date + INTERVAL '1 hour', 'Отказ отменён'
    FROM oilfield.failures
    WHERE failure_status = 'cancelled'
) AS all_events;

-- Статистика для планировщика
ANALYZE oilfield.wells;
ANALYZE oilfield.equipment_types;
ANALYZE oilfield.equipment_models;
ANALYZE oilfield.failure_causes;
ANALYZE oilfield.personnel;
ANALYZE oilfield.equipment;
ANALYZE oilfield.failures;
ANALYZE oilfield.repairs;
ANALYZE oilfield.failure_status_history;