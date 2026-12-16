DROP TABLE IF EXISTS oilfield.failure_status_history CASCADE;
DROP TABLE IF EXISTS oilfield.repairs CASCADE;
DROP TABLE IF EXISTS oilfield.failures CASCADE;
DROP TABLE IF EXISTS oilfield.equipment CASCADE;
DROP TABLE IF EXISTS oilfield.personnel CASCADE;
DROP TABLE IF EXISTS oilfield.failure_causes CASCADE;
DROP TABLE IF EXISTS oilfield.equipment_models CASCADE;
DROP TABLE IF EXISTS oilfield.equipment_types CASCADE;
DROP TABLE IF EXISTS oilfield.wells CASCADE;

-- 1. wells — Скважины
CREATE TABLE oilfield.wells (
    well_id            BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    well_number        VARCHAR(32) NOT NULL,
    field_name         VARCHAR(64) NOT NULL,
    well_type          VARCHAR(16) NOT NULL,
    well_status        VARCHAR(16) NOT NULL DEFAULT 'active',
    region             VARCHAR(64),
    commissioning_date DATE
);

ALTER TABLE oilfield.wells
    ADD CONSTRAINT pk_wells PRIMARY KEY (well_id);
ALTER TABLE oilfield.wells
    ADD CONSTRAINT uq_wells_number UNIQUE (well_number);
ALTER TABLE oilfield.wells
    ADD CONSTRAINT chk_wells_type CHECK (well_type IN (
        'oil', 'gas', 'injection', 'monitoring'
    ));
ALTER TABLE oilfield.wells
    ADD CONSTRAINT chk_wells_status CHECK (well_status IN (
        'active', 'repair', 'mothballed', 'decommissioned'
    ));

COMMENT ON TABLE  oilfield.wells IS 'Реестр скважин — центральный объект предметной области';
COMMENT ON COLUMN oilfield.wells.well_id            IS 'Идентификатор скважины';
COMMENT ON COLUMN oilfield.wells.well_number        IS 'Номер скважины (уникальный, формат «Скв-NNN»)';
COMMENT ON COLUMN oilfield.wells.field_name         IS 'Месторождение';
COMMENT ON COLUMN oilfield.wells.well_type          IS 'Тип: oil, gas, injection, monitoring';
COMMENT ON COLUMN oilfield.wells.well_status        IS 'Статус: active, repair, mothballed, decommissioned';
COMMENT ON COLUMN oilfield.wells.region             IS 'Регион (область / автономный округ)';
COMMENT ON COLUMN oilfield.wells.commissioning_date IS 'Дата ввода в эксплуатацию';

-- 2. equipment_types — Типы оборудования
CREATE TABLE oilfield.equipment_types (
    equipment_type_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    type_code         VARCHAR(32) NOT NULL,
    type_name         VARCHAR(64) NOT NULL
);

ALTER TABLE oilfield.equipment_types
    ADD CONSTRAINT pk_equipment_types PRIMARY KEY (equipment_type_id);
ALTER TABLE oilfield.equipment_types
    ADD CONSTRAINT uq_equipment_types_code UNIQUE (type_code);

COMMENT ON TABLE  oilfield.equipment_types IS 'Классификатор типов оборудования (ЭЦН, ШГН, ВНП, газлифт, ...)';
COMMENT ON COLUMN oilfield.equipment_types.type_code IS 'Код типа (уникальный)';
COMMENT ON COLUMN oilfield.equipment_types.type_name IS 'Наименование типа';

-- 3. equipment_models — Модели оборудования
CREATE TABLE oilfield.equipment_models (
    model_id          BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    model_code        VARCHAR(32) NOT NULL,
    model_name        VARCHAR(64) NOT NULL,
    manufacturer      VARCHAR(64) NOT NULL,
    equipment_type_id BIGINT NOT NULL,
    nominal_life_h    INTEGER
);

ALTER TABLE oilfield.equipment_models
    ADD CONSTRAINT pk_equipment_models PRIMARY KEY (model_id);
ALTER TABLE oilfield.equipment_models
    ADD CONSTRAINT uq_equipment_models_code UNIQUE (model_code);
ALTER TABLE oilfield.equipment_models
    ADD CONSTRAINT fk_equipment_models_type FOREIGN KEY (equipment_type_id)
        REFERENCES oilfield.equipment_types(equipment_type_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.equipment_models
    ADD CONSTRAINT chk_equipment_models_life CHECK (
        nominal_life_h IS NULL OR nominal_life_h > 0
    );

COMMENT ON TABLE  oilfield.equipment_models IS 'Справочник моделей оборудования с производителем и ресурсом';
COMMENT ON COLUMN oilfield.equipment_models.model_code        IS 'Код модели (уникальный)';
COMMENT ON COLUMN oilfield.equipment_models.model_name        IS 'Наименование модели';
COMMENT ON COLUMN oilfield.equipment_models.manufacturer      IS 'Производитель';
COMMENT ON COLUMN oilfield.equipment_models.equipment_type_id IS 'Тип оборудования';
COMMENT ON COLUMN oilfield.equipment_models.nominal_life_h    IS 'Номинальный ресурс, ч (NULL если не нормирован)';

-- 4. failure_causes — Причины отказов
CREATE TABLE oilfield.failure_causes (
    failure_cause_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    cause_code       VARCHAR(32) NOT NULL,
    cause_group      VARCHAR(32) NOT NULL,
    cause_name       VARCHAR(128) NOT NULL
);

ALTER TABLE oilfield.failure_causes
    ADD CONSTRAINT pk_failure_causes PRIMARY KEY (failure_cause_id);
ALTER TABLE oilfield.failure_causes
    ADD CONSTRAINT uq_failure_causes_code UNIQUE (cause_code);
ALTER TABLE oilfield.failure_causes
    ADD CONSTRAINT chk_failure_causes_group CHECK (cause_group IN (
        'mechanical', 'electrical', 'technological'
    ));

COMMENT ON TABLE  oilfield.failure_causes IS 'Справочник причин отказов с группировкой';
COMMENT ON COLUMN oilfield.failure_causes.cause_code  IS 'Код причины (уникальный)';
COMMENT ON COLUMN oilfield.failure_causes.cause_group IS 'Группа: mechanical, electrical, technological';
COMMENT ON COLUMN oilfield.failure_causes.cause_name  IS 'Наименование причины';

-- 5. personnel — Ремонтный персонал
CREATE TABLE oilfield.personnel (
    employee_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    full_name   VARCHAR(128) NOT NULL,
    position    VARCHAR(64),
    brigade     VARCHAR(32)
);

ALTER TABLE oilfield.personnel
    ADD CONSTRAINT pk_personnel PRIMARY KEY (employee_id);

COMMENT ON TABLE  oilfield.personnel IS 'Ремонтный персонал (сотрудники бригад)';
COMMENT ON COLUMN oilfield.personnel.full_name IS 'ФИО сотрудника';
COMMENT ON COLUMN oilfield.personnel.position  IS 'Должность: оператор, мастер, инженер, механик';
COMMENT ON COLUMN oilfield.personnel.brigade   IS 'Бригада';

-- 6. equipment — Единицы оборудования на скважинах
CREATE TABLE oilfield.equipment (
    equipment_id      BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    well_id           BIGINT NOT NULL,
    equipment_type_id BIGINT NOT NULL,
    model_id          BIGINT,
    serial_number     VARCHAR(100) NOT NULL,
    install_date      DATE NOT NULL,
    decommission_date DATE
);

ALTER TABLE oilfield.equipment
    ADD CONSTRAINT pk_equipment PRIMARY KEY (equipment_id);
ALTER TABLE oilfield.equipment
    ADD CONSTRAINT uq_equipment_serial UNIQUE (serial_number);
ALTER TABLE oilfield.equipment
    ADD CONSTRAINT fk_equipment_well FOREIGN KEY (well_id)
        REFERENCES oilfield.wells(well_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.equipment
    ADD CONSTRAINT fk_equipment_type FOREIGN KEY (equipment_type_id)
        REFERENCES oilfield.equipment_types(equipment_type_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.equipment
    ADD CONSTRAINT fk_equipment_model FOREIGN KEY (model_id)
        REFERENCES oilfield.equipment_models(model_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.equipment
    ADD CONSTRAINT chk_equipment_dates CHECK (
        decommission_date IS NULL OR decommission_date >= install_date
    );

COMMENT ON TABLE  oilfield.equipment IS 'Единицы оборудования, установленные на скважинах';
COMMENT ON COLUMN oilfield.equipment.well_id           IS 'Скважина';
COMMENT ON COLUMN oilfield.equipment.equipment_type_id IS 'Тип оборудования';
COMMENT ON COLUMN oilfield.equipment.model_id          IS 'Модель оборудования';
COMMENT ON COLUMN oilfield.equipment.serial_number     IS 'Серийный номер (уникальный)';
COMMENT ON COLUMN oilfield.equipment.install_date      IS 'Дата установки';
COMMENT ON COLUMN oilfield.equipment.decommission_date IS 'Дата вывода из эксплуатации (NULL — в работе)';

-- 7. failures — Отказы
CREATE TABLE oilfield.failures (
    failure_id       BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    equipment_id     BIGINT NOT NULL,
    well_id          BIGINT NOT NULL,
    failure_cause_id BIGINT NOT NULL,
    stop_date        TIMESTAMPTZ NOT NULL,
    detection_date   TIMESTAMPTZ,
    restore_date     TIMESTAMPTZ,
    downtime_hours   INTEGER,
    severity         VARCHAR(16) NOT NULL,
    failure_status   VARCHAR(16) NOT NULL DEFAULT 'open',
    repair_cost      NUMERIC(12,2),
    description      TEXT
);

ALTER TABLE oilfield.failures
    ADD CONSTRAINT pk_failures PRIMARY KEY (failure_id);
ALTER TABLE oilfield.failures
    ADD CONSTRAINT fk_failures_equipment FOREIGN KEY (equipment_id)
        REFERENCES oilfield.equipment(equipment_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.failures
    ADD CONSTRAINT fk_failures_well FOREIGN KEY (well_id)
        REFERENCES oilfield.wells(well_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.failures
    ADD CONSTRAINT fk_failures_cause FOREIGN KEY (failure_cause_id)
        REFERENCES oilfield.failure_causes(failure_cause_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.failures
    ADD CONSTRAINT chk_failures_severity CHECK (severity IN (
        'minor', 'major', 'critical'
    ));
ALTER TABLE oilfield.failures
    ADD CONSTRAINT chk_failures_status CHECK (failure_status IN (
        'open', 'in_repair', 'closed', 'cancelled'
    ));
ALTER TABLE oilfield.failures
    ADD CONSTRAINT chk_failures_downtime CHECK (
        downtime_hours IS NULL OR downtime_hours >= 0
    );
ALTER TABLE oilfield.failures
    ADD CONSTRAINT chk_failures_cost CHECK (
        repair_cost IS NULL OR repair_cost >= 0
    );
ALTER TABLE oilfield.failures
    ADD CONSTRAINT chk_failures_detection CHECK (
        detection_date IS NULL OR detection_date >= stop_date
    );
ALTER TABLE oilfield.failures
    ADD CONSTRAINT chk_failures_restore CHECK (
        restore_date IS NULL OR restore_date >= stop_date
    );

COMMENT ON TABLE  oilfield.failures IS 'Факт-таблица отказов оборудования на скважинах';
COMMENT ON COLUMN oilfield.failures.equipment_id     IS 'Единица оборудования';
COMMENT ON COLUMN oilfield.failures.well_id          IS 'Скважина (контролируемая денормализация — см. README)';
COMMENT ON COLUMN oilfield.failures.failure_cause_id IS 'Причина отказа';
COMMENT ON COLUMN oilfield.failures.stop_date        IS 'Дата и время отказа';
COMMENT ON COLUMN oilfield.failures.detection_date   IS 'Дата и время обнаружения (NULL — не зафиксировано)';
COMMENT ON COLUMN oilfield.failures.restore_date     IS 'Дата и время восстановления (NULL — не закрыт)';
COMMENT ON COLUMN oilfield.failures.downtime_hours   IS 'Простой в часах; NULL если отказ не закрыт';
COMMENT ON COLUMN oilfield.failures.severity         IS 'Критичность: minor, major, critical';
COMMENT ON COLUMN oilfield.failures.failure_status   IS 'Статус: open, in_repair, closed, cancelled';
COMMENT ON COLUMN oilfield.failures.repair_cost      IS 'Стоимость ремонта, руб.; NULL если не оценена';
COMMENT ON COLUMN oilfield.failures.description      IS 'Текстовое описание отказа';

-- 8. repairs — Ремонты
CREATE TABLE oilfield.repairs (
    repair_id   BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    failure_id  BIGINT NOT NULL,
    well_id     BIGINT NOT NULL,
    start_date  TIMESTAMPTZ NOT NULL,
    end_date    TIMESTAMPTZ,
    repair_type VARCHAR(16) NOT NULL,
    employee_id BIGINT,
    cost        NUMERIC(12,2),
    result      VARCHAR(16)
);

ALTER TABLE oilfield.repairs
    ADD CONSTRAINT pk_repairs PRIMARY KEY (repair_id);
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT fk_repairs_failure FOREIGN KEY (failure_id)
        REFERENCES oilfield.failures(failure_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT fk_repairs_well FOREIGN KEY (well_id)
        REFERENCES oilfield.wells(well_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT fk_repairs_employee FOREIGN KEY (employee_id)
        REFERENCES oilfield.personnel(employee_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT chk_repairs_type CHECK (repair_type IN (
        'current', 'major', 'emergency'
    ));
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT chk_repairs_result CHECK (
        result IS NULL OR result IN ('fixed', 'deferred', 'replaced')
    );
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT chk_repairs_cost CHECK (
        cost IS NULL OR cost >= 0
    );
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT chk_repairs_dates CHECK (
        end_date IS NULL OR end_date >= start_date
    );

COMMENT ON TABLE  oilfield.repairs IS 'Факт-таблица ремонтных работ по отказам';
COMMENT ON COLUMN oilfield.repairs.failure_id  IS 'Отказ, к которому относится ремонт';
COMMENT ON COLUMN oilfield.repairs.well_id     IS 'Скважина (контролируемая денормализация)';
COMMENT ON COLUMN oilfield.repairs.start_date  IS 'Время начала ремонта';
COMMENT ON COLUMN oilfield.repairs.end_date    IS 'Время окончания ремонта (NULL — ещё идёт)';
COMMENT ON COLUMN oilfield.repairs.repair_type IS 'Тип: current, major, emergency';
COMMENT ON COLUMN oilfield.repairs.employee_id IS 'Исполнитель';
COMMENT ON COLUMN oilfield.repairs.cost        IS 'Стоимость ремонта, руб.';
COMMENT ON COLUMN oilfield.repairs.result      IS 'Результат: fixed, deferred, replaced';

-- 9. failure_status_history — История статусов отказа
CREATE TABLE oilfield.failure_status_history (
    history_id     BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    failure_id     BIGINT NOT NULL,
    well_id        BIGINT NOT NULL,
    failure_status VARCHAR(16) NOT NULL,
    changed_at     TIMESTAMPTZ NOT NULL,
    changed_by     BIGINT,
    comment        TEXT
);

ALTER TABLE oilfield.failure_status_history
    ADD CONSTRAINT pk_failure_status_history PRIMARY KEY (history_id);
ALTER TABLE oilfield.failure_status_history
    ADD CONSTRAINT fk_history_failure FOREIGN KEY (failure_id)
        REFERENCES oilfield.failures(failure_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.failure_status_history
    ADD CONSTRAINT fk_history_well FOREIGN KEY (well_id)
        REFERENCES oilfield.wells(well_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.failure_status_history
    ADD CONSTRAINT fk_history_employee FOREIGN KEY (changed_by)
        REFERENCES oilfield.personnel(employee_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.failure_status_history
    ADD CONSTRAINT chk_history_status CHECK (failure_status IN (
        'open', 'in_repair', 'closed', 'cancelled'
    ));

COMMENT ON TABLE  oilfield.failure_status_history IS 'История изменения статусов отказа (аудит жизненного цикла)';
COMMENT ON COLUMN oilfield.failure_status_history.failure_id     IS 'Отказ';
COMMENT ON COLUMN oilfield.failure_status_history.well_id        IS 'Скважина (контролируемая денормализация)';
COMMENT ON COLUMN oilfield.failure_status_history.failure_status IS 'Новый статус: open, in_repair, closed, cancelled';
COMMENT ON COLUMN oilfield.failure_status_history.changed_at     IS 'Время смены статуса';
COMMENT ON COLUMN oilfield.failure_status_history.changed_by     IS 'Автор изменения';
COMMENT ON COLUMN oilfield.failure_status_history.comment        IS 'Комментарий к смене статуса'