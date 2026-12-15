DROP TABLE IF EXISTS oilfield.equipment_runs CASCADE;
DROP TABLE IF EXISTS oilfield.repairs CASCADE;
DROP TABLE IF EXISTS oilfield.repair_brigades CASCADE;
DROP TABLE IF EXISTS oilfield.contractors CASCADE;
DROP TABLE IF EXISTS oilfield.repair_types CASCADE;
DROP TABLE IF EXISTS oilfield.failures CASCADE;
DROP TABLE IF EXISTS oilfield.failure_reasons CASCADE;
DROP TABLE IF EXISTS oilfield.failure_types CASCADE;
DROP TABLE IF EXISTS oilfield.equipment CASCADE;
DROP TABLE IF EXISTS oilfield.equipment_types CASCADE;
DROP TABLE IF EXISTS oilfield.wells CASCADE;
DROP TABLE IF EXISTS oilfield.fields CASCADE;

-- 1. fields

CREATE TABLE oilfield.fields (
    field_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    field_name VARCHAR(150) NOT NULL,
    region VARCHAR(100) NOT NULL
);

ALTER TABLE oilfield.fields
    ADD CONSTRAINT pk_fields PRIMARY KEY (field_id);
ALTER TABLE oilfield.fields
    ADD CONSTRAINT uq_fields_name_region UNIQUE (field_name, region);

COMMENT ON TABLE oilfield.fields IS 'Месторождения, на которых расположены скважины';
COMMENT ON COLUMN oilfield.fields.field_id IS 'Идентификатор месторождения';
COMMENT ON COLUMN oilfield.fields.field_name IS 'Наименование месторождения';
COMMENT ON COLUMN oilfield.fields.region IS 'Регион расположения';

-- 2. wells

CREATE TABLE oilfield.wells (
    well_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    field_id BIGINT NOT NULL,
    well_number VARCHAR(30) NOT NULL,
    well_status VARCHAR(30) NOT NULL DEFAULT 'active',
    commissioning_date DATE
);

ALTER TABLE oilfield.wells
    ADD CONSTRAINT pk_wells PRIMARY KEY (well_id);
ALTER TABLE oilfield.wells
    ADD CONSTRAINT fk_wells_field FOREIGN KEY (field_id)
        REFERENCES oilfield.fields(field_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.wells
    ADD CONSTRAINT uq_wells_field_number UNIQUE (field_id, well_number);
ALTER TABLE oilfield.wells
    ADD CONSTRAINT chk_wells_status CHECK (well_status IN (
        'active', 'inactive', 'under_repair', 'conserved', 'abandoned'
    ));

COMMENT ON TABLE oilfield.wells IS 'Добывающие скважины';
COMMENT ON COLUMN oilfield.wells.well_status IS 'Статус: active, inactive, under_repair, conserved, abandoned';

-- 3. equipment_types

CREATE TABLE oilfield.equipment_types (
    equipment_type_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    category VARCHAR(80) NOT NULL,
    model_name VARCHAR(120) NOT NULL,
    manufacturer VARCHAR(120) NOT NULL,
    qnom NUMERIC(12,3),
    hsp NUMERIC(12,3),
    description TEXT
);

ALTER TABLE oilfield.equipment_types
    ADD CONSTRAINT pk_equipment_types PRIMARY KEY (equipment_type_id);
ALTER TABLE oilfield.equipment_types
    ADD CONSTRAINT uq_equipment_type_model UNIQUE (category, model_name, manufacturer);
ALTER TABLE oilfield.equipment_types
    ADD CONSTRAINT chk_equipment_qnom CHECK (qnom IS NULL OR qnom >= 0);
ALTER TABLE oilfield.equipment_types
    ADD CONSTRAINT chk_equipment_hsp CHECK (hsp IS NULL OR hsp >= 0);

COMMENT ON TABLE oilfield.equipment_types IS 'Справочник типов и моделей оборудования';
COMMENT ON COLUMN oilfield.equipment_types.qnom IS 'Номинальная подача (только для насосов)';
COMMENT ON COLUMN oilfield.equipment_types.hsp IS 'Напор (только для насосов)';

-- 4. equipment

CREATE TABLE oilfield.equipment (
    equipment_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    equipment_type_id BIGINT NOT NULL,
    well_id BIGINT NOT NULL,
    serial_number VARCHAR(100) NOT NULL,
    install_date DATE NOT NULL,
    removal_date DATE
);

ALTER TABLE oilfield.equipment
    ADD CONSTRAINT pk_equipment PRIMARY KEY (equipment_id);
ALTER TABLE oilfield.equipment
    ADD CONSTRAINT fk_equipment_type FOREIGN KEY (equipment_type_id)
        REFERENCES oilfield.equipment_types(equipment_type_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.equipment
    ADD CONSTRAINT fk_equipment_well FOREIGN KEY (well_id)
        REFERENCES oilfield.wells(well_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.equipment
    ADD CONSTRAINT uq_equipment_serial UNIQUE (serial_number);
ALTER TABLE oilfield.equipment
    ADD CONSTRAINT chk_equipment_dates CHECK (
        removal_date IS NULL OR removal_date >= install_date
    );

COMMENT ON TABLE oilfield.equipment IS 'Конкретные единицы оборудования на скважинах';

-- 5. failure_types

CREATE TABLE oilfield.failure_types (
    failure_type_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    failure_type_name VARCHAR(150) NOT NULL,
    description TEXT
);

ALTER TABLE oilfield.failure_types
    ADD CONSTRAINT pk_failure_types PRIMARY KEY (failure_type_id);
ALTER TABLE oilfield.failure_types
    ADD CONSTRAINT uq_failure_type_name UNIQUE (failure_type_name);

COMMENT ON TABLE oilfield.failure_types IS 'Классификатор видов отказов';

-- 6. failure_reasons

CREATE TABLE oilfield.failure_reasons (
    failure_reason_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    failure_reason_name VARCHAR(150) NOT NULL,
    cause_group VARCHAR(50) NOT NULL,
    description TEXT
);

ALTER TABLE oilfield.failure_reasons
    ADD CONSTRAINT pk_failure_reasons PRIMARY KEY (failure_reason_id);
ALTER TABLE oilfield.failure_reasons
    ADD CONSTRAINT uq_failure_reason UNIQUE (failure_reason_name, cause_group);
ALTER TABLE oilfield.failure_reasons
    ADD CONSTRAINT chk_failure_cause_group CHECK (cause_group IN (
        'technical', 'operational', 'maintenance', 'human', 'external', 'unknown'
    ));

COMMENT ON TABLE oilfield.failure_reasons IS 'Классификатор причин отказов';

-- 7. failures

CREATE TABLE oilfield.failures (
    failure_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    equipment_id BIGINT NOT NULL,
    failure_type_id BIGINT NOT NULL,
    failure_reason_id BIGINT NOT NULL,
    stop_date TIMESTAMPTZ NOT NULL,
    restore_date TIMESTAMPTZ,
    stop_oil_rate NUMERIC(12,3),
    description TEXT
);

ALTER TABLE oilfield.failures
    ADD CONSTRAINT pk_failures PRIMARY KEY (failure_id);
ALTER TABLE oilfield.failures
    ADD CONSTRAINT fk_failures_equipment FOREIGN KEY (equipment_id)
        REFERENCES oilfield.equipment(equipment_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.failures
    ADD CONSTRAINT fk_failures_type FOREIGN KEY (failure_type_id)
        REFERENCES oilfield.failure_types(failure_type_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.failures
    ADD CONSTRAINT fk_failures_reason FOREIGN KEY (failure_reason_id)
        REFERENCES oilfield.failure_reasons(failure_reason_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.failures
    ADD CONSTRAINT chk_failure_dates CHECK (
        restore_date IS NULL OR restore_date >= stop_date
    );
ALTER TABLE oilfield.failures
    ADD CONSTRAINT chk_failure_oil_rate CHECK (
        stop_oil_rate IS NULL OR stop_oil_rate >= 0
    );

COMMENT ON TABLE oilfield.failures IS 'События отказов оборудования';
COMMENT ON COLUMN oilfield.failures.stop_date IS 'Дата и время остановки';
COMMENT ON COLUMN oilfield.failures.restore_date IS 'Дата и время фактического восстановления (NULL, если отказ не устранён)';
COMMENT ON COLUMN oilfield.failures.stop_oil_rate IS 'Дебит нефти до остановки, тонн в сутки';

-- 8. repair_types

CREATE TABLE oilfield.repair_types (
    repair_type_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    repair_type_name VARCHAR(100) NOT NULL,
    is_major BOOLEAN NOT NULL DEFAULT FALSE,
    description TEXT
);

ALTER TABLE oilfield.repair_types
    ADD CONSTRAINT pk_repair_types PRIMARY KEY (repair_type_id);
ALTER TABLE oilfield.repair_types
    ADD CONSTRAINT uq_repair_type_name UNIQUE (repair_type_name);

COMMENT ON TABLE oilfield.repair_types IS 'Классификатор видов ремонтных работ';

-- 9. contractors

CREATE TABLE oilfield.contractors (
    contractor_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    contractor_name VARCHAR(200) NOT NULL,
    description TEXT
);

ALTER TABLE oilfield.contractors
    ADD CONSTRAINT pk_contractors PRIMARY KEY (contractor_id);
ALTER TABLE oilfield.contractors
    ADD CONSTRAINT uq_contractor_name UNIQUE (contractor_name);

COMMENT ON TABLE oilfield.contractors IS 'Подрядные организации, выполняющие ремонты';

-- 10. repair_brigades

CREATE TABLE oilfield.repair_brigades (
    brigade_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    contractor_id BIGINT NOT NULL,
    brigade_name VARCHAR(100) NOT NULL,
    description TEXT
);

ALTER TABLE oilfield.repair_brigades
    ADD CONSTRAINT pk_repair_brigades PRIMARY KEY (brigade_id);
ALTER TABLE oilfield.repair_brigades
    ADD CONSTRAINT fk_brigade_contractor FOREIGN KEY (contractor_id)
        REFERENCES oilfield.contractors(contractor_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.repair_brigades
    ADD CONSTRAINT uq_brigade_name UNIQUE (contractor_id, brigade_name);

COMMENT ON TABLE oilfield.repair_brigades IS 'Ремонтные бригады, принадлежащие подрядчикам';

-- 11. repairs

CREATE TABLE oilfield.repairs (
    repair_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    failure_id BIGINT NOT NULL,
    repair_type_id BIGINT NOT NULL,
    brigade_id BIGINT NOT NULL,
    repair_start_date TIMESTAMPTZ,
    repair_end_date TIMESTAMPTZ,
    repair_status VARCHAR(30) NOT NULL DEFAULT 'planned'
);

ALTER TABLE oilfield.repairs
    ADD CONSTRAINT pk_repairs PRIMARY KEY (repair_id);
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT fk_repairs_failure FOREIGN KEY (failure_id)
        REFERENCES oilfield.failures(failure_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT fk_repairs_type FOREIGN KEY (repair_type_id)
        REFERENCES oilfield.repair_types(repair_type_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT fk_repairs_brigade FOREIGN KEY (brigade_id)
        REFERENCES oilfield.repair_brigades(brigade_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT chk_repair_dates CHECK (
        repair_end_date IS NULL OR (
            repair_start_date IS NOT NULL AND repair_end_date >= repair_start_date
        )
    );
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT chk_repair_status CHECK (repair_status IN (
        'planned', 'in_progress', 'completed', 'cancelled'
    ));
ALTER TABLE oilfield.repairs
    ADD CONSTRAINT chk_completed_repair CHECK (
        repair_status <> 'completed' OR (
            repair_start_date IS NOT NULL AND repair_end_date IS NOT NULL
        )
    );

COMMENT ON TABLE oilfield.repairs IS 'Ремонтные мероприятия по устранению отказов';
COMMENT ON COLUMN oilfield.repairs.repair_status IS 'Статус: planned, in_progress, completed, cancelled';

-- 12. equipment_runs

CREATE TABLE oilfield.equipment_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY NOT NULL,
    equipment_id BIGINT NOT NULL,
    start_date TIMESTAMPTZ NOT NULL,
    end_date TIMESTAMPTZ
);

ALTER TABLE oilfield.equipment_runs
    ADD CONSTRAINT pk_equipment_runs PRIMARY KEY (run_id);
ALTER TABLE oilfield.equipment_runs
    ADD CONSTRAINT fk_equipment_runs_equipment FOREIGN KEY (equipment_id)
        REFERENCES oilfield.equipment(equipment_id) ON DELETE RESTRICT;
ALTER TABLE oilfield.equipment_runs
    ADD CONSTRAINT chk_equipment_run_dates CHECK (
        end_date IS NULL OR end_date > start_date
    );
ALTER TABLE oilfield.equipment_runs
    ADD CONSTRAINT uq_equipment_run_start UNIQUE (equipment_id, start_date);

COMMENT ON TABLE oilfield.equipment_runs IS 'Интервалы фактической работы оборудования для расчёта MTBF';
COMMENT ON COLUMN oilfield.equipment_runs.end_date IS 'NULL, если оборудование продолжает работать';