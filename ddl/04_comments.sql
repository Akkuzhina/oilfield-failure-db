-- =====================================================
-- 04_comments.sql
-- Комментарии к таблицам и ключевым полям
-- (дублируют комментарии из 02_create_tables.sql,
--  вынесены отдельно для наглядности)
-- =====================================================

-- =====================================================
-- fields
-- =====================================================
COMMENT ON TABLE oilfield.fields IS 'Месторождения, на которых расположены скважины';
COMMENT ON COLUMN oilfield.fields.field_id IS 'Идентификатор месторождения';
COMMENT ON COLUMN oilfield.fields.field_name IS 'Наименование месторождения';
COMMENT ON COLUMN oilfield.fields.region IS 'Регион расположения';

-- =====================================================
-- wells
-- =====================================================
COMMENT ON TABLE oilfield.wells IS 'Добывающие скважины';
COMMENT ON COLUMN oilfield.wells.well_id IS 'Идентификатор скважины';
COMMENT ON COLUMN oilfield.wells.field_id IS 'Ссылка на месторождение';
COMMENT ON COLUMN oilfield.wells.well_number IS 'Номер скважины';
COMMENT ON COLUMN oilfield.wells.well_status IS 'Статус: active, inactive, under_repair, conserved, abandoned';
COMMENT ON COLUMN oilfield.wells.commissioning_date IS 'Дата ввода в эксплуатацию';

-- =====================================================
-- equipment_types
-- =====================================================
COMMENT ON TABLE oilfield.equipment_types IS 'Справочник типов и моделей оборудования';
COMMENT ON COLUMN oilfield.equipment_types.equipment_type_id IS 'Идентификатор типа/модели';
COMMENT ON COLUMN oilfield.equipment_types.category IS 'Категория (ЭЦН, ШГН, пакер, кабель и т.д.)';
COMMENT ON COLUMN oilfield.equipment_types.model_name IS 'Наименование модели';
COMMENT ON COLUMN oilfield.equipment_types.manufacturer IS 'Производитель';
COMMENT ON COLUMN oilfield.equipment_types.qnom IS 'Номинальная подача (только для насосов)';
COMMENT ON COLUMN oilfield.equipment_types.hsp IS 'Напор (только для насосов)';
COMMENT ON COLUMN oilfield.equipment_types.description IS 'Описание';

-- =====================================================
-- equipment
-- =====================================================
COMMENT ON TABLE oilfield.equipment IS 'Конкретные единицы оборудования, установленные на скважинах';
COMMENT ON COLUMN oilfield.equipment.equipment_id IS 'Идентификатор единицы оборудования';
COMMENT ON COLUMN oilfield.equipment.equipment_type_id IS 'Ссылка на тип/модель';
COMMENT ON COLUMN oilfield.equipment.well_id IS 'Ссылка на скважину';
COMMENT ON COLUMN oilfield.equipment.serial_number IS 'Заводской номер';
COMMENT ON COLUMN oilfield.equipment.install_date IS 'Дата установки';
COMMENT ON COLUMN oilfield.equipment.removal_date IS 'Дата демонтажа (NULL, если не демонтировано)';

-- =====================================================
-- failure_types
-- =====================================================
COMMENT ON TABLE oilfield.failure_types IS 'Классификатор видов отказов (износ, перегрев, обрыв и т.д.)';
COMMENT ON COLUMN oilfield.failure_types.failure_type_id IS 'Идентификатор вида отказа';
COMMENT ON COLUMN oilfield.failure_types.failure_type_name IS 'Наименование вида отказа';
COMMENT ON COLUMN oilfield.failure_types.description IS 'Описание';

-- =====================================================
-- failure_reasons
-- =====================================================
COMMENT ON TABLE oilfield.failure_reasons IS 'Классификатор причин отказов';
COMMENT ON COLUMN oilfield.failure_reasons.failure_reason_id IS 'Идентификатор причины';
COMMENT ON COLUMN oilfield.failure_reasons.failure_reason_name IS 'Наименование причины';
COMMENT ON COLUMN oilfield.failure_reasons.cause_group IS 'Группа: technical, operational, maintenance, human, external, unknown';
COMMENT ON COLUMN oilfield.failure_reasons.description IS 'Описание';

-- =====================================================
-- failures
-- =====================================================
COMMENT ON TABLE oilfield.failures IS 'События отказов оборудования';
COMMENT ON COLUMN oilfield.failures.failure_id IS 'Идентификатор отказа';
COMMENT ON COLUMN oilfield.failures.equipment_id IS 'Ссылка на оборудование';
COMMENT ON COLUMN oilfield.failures.failure_type_id IS 'Ссылка на вид отказа';
COMMENT ON COLUMN oilfield.failures.failure_reason_id IS 'Ссылка на причину отказа';
COMMENT ON COLUMN oilfield.failures.stop_date IS 'Дата и время остановки';
COMMENT ON COLUMN oilfield.failures.restore_date IS 'Дата и время фактического восстановления (NULL, если отказ не устранён)';
COMMENT ON COLUMN oilfield.failures.stop_oil_rate IS 'Дебит нефти до остановки, тонн в сутки';
COMMENT ON COLUMN oilfield.failures.description IS 'Описание события';

-- =====================================================
-- repair_types
-- =====================================================
COMMENT ON TABLE oilfield.repair_types IS 'Классификатор видов ремонтных работ';
COMMENT ON COLUMN oilfield.repair_types.repair_type_id IS 'Идентификатор вида ремонта';
COMMENT ON COLUMN oilfield.repair_types.repair_type_name IS 'Наименование вида ремонта';
COMMENT ON COLUMN oilfield.repair_types.is_major IS 'Признак капитального ремонта';
COMMENT ON COLUMN oilfield.repair_types.description IS 'Описание';

-- =====================================================
-- contractors
-- =====================================================
COMMENT ON TABLE oilfield.contractors IS 'Подрядные организации, выполняющие ремонты';
COMMENT ON COLUMN oilfield.contractors.contractor_id IS 'Идентификатор подрядчика';
COMMENT ON COLUMN oilfield.contractors.contractor_name IS 'Наименование организации';
COMMENT ON COLUMN oilfield.contractors.description IS 'Описание';

-- =====================================================
-- repair_brigades
-- =====================================================
COMMENT ON TABLE oilfield.repair_brigades IS 'Ремонтные бригады, принадлежащие подрядчикам';
COMMENT ON COLUMN oilfield.repair_brigades.brigade_id IS 'Идентификатор бригады';
COMMENT ON COLUMN oilfield.repair_brigades.contractor_id IS 'Ссылка на подрядчика';
COMMENT ON COLUMN oilfield.repair_brigades.brigade_name IS 'Наименование или номер бригады';
COMMENT ON COLUMN oilfield.repair_brigades.description IS 'Описание';

-- =====================================================
-- repairs
-- =====================================================
COMMENT ON TABLE oilfield.repairs IS 'Ремонтные мероприятия по устранению отказов';
COMMENT ON COLUMN oilfield.repairs.repair_id IS 'Идентификатор ремонта';
COMMENT ON COLUMN oilfield.repairs.failure_id IS 'Ссылка на отказ';
COMMENT ON COLUMN oilfield.repairs.repair_type_id IS 'Ссылка на вид ремонта';
COMMENT ON COLUMN oilfield.repairs.brigade_id IS 'Ссылка на ремонтную бригаду';
COMMENT ON COLUMN oilfield.repairs.repair_start_date IS 'Дата и время начала ремонтных работ';
COMMENT ON COLUMN oilfield.repairs.repair_end_date IS 'Дата и время завершения ремонтных работ';
COMMENT ON COLUMN oilfield.repairs.repair_status IS 'Статус: planned, in_progress, completed, cancelled';

-- =====================================================
-- equipment_runs
-- =====================================================
COMMENT ON TABLE oilfield.equipment_runs IS 'Интервалы фактической работы оборудования для расчёта MTBF';
COMMENT ON COLUMN oilfield.equipment_runs.run_id IS 'Идентификатор интервала';
COMMENT ON COLUMN oilfield.equipment_runs.equipment_id IS 'Ссылка на оборудование';
COMMENT ON COLUMN oilfield.equipment_runs.start_date IS 'Дата и время начала интервала';
COMMENT ON COLUMN oilfield.equipment_runs.end_date IS 'Дата и время окончания (NULL, если оборудование продолжает работать)';