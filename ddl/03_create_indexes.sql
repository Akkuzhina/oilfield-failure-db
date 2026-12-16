-- B-tree по скважине: JOIN failures->wells, топ скважин, повторные отказы
CREATE INDEX idx_failures_well_bt
    ON oilfield.failures USING btree (well_id);

COMMENT ON INDEX oilfield.idx_failures_well_bt
    IS 'B-tree по скважине: топ скважин, повторные отказы, JOIN с wells';

-- Составной B-tree: анализ по оборудованию и причине
CREATE INDEX idx_failures_equipment_cause_bt
    ON oilfield.failures USING btree (equipment_id, failure_cause_id);

COMMENT ON INDEX oilfield.idx_failures_equipment_cause_bt
    IS 'Составной B-tree: анализ отказов по оборудованию и причине';

-- BRIN по дате: диапазонные запросы, динамика по месяцам
CREATE INDEX idx_failures_stop_date_brin
    ON oilfield.failures USING brin (stop_date)
    WITH (pages_per_range = 32);

COMMENT ON INDEX oilfield.idx_failures_stop_date_brin
    IS 'BRIN по stop_date: диапазонные запросы, динамика по месяцам';