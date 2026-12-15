CREATE INDEX idx_failures_stop_date
    ON oilfield.failures USING btree (stop_date);

CREATE INDEX idx_failures_equipment_type
    ON oilfield.failures USING btree (equipment_id, failure_type_id);

CREATE INDEX idx_failures_stop_date_brin
    ON oilfield.failures USING brin (stop_date);

COMMENT ON INDEX oilfield.idx_failures_stop_date
    IS 'B-tree по дате остановки: фильтрация отказов по периодам';
COMMENT ON INDEX oilfield.idx_failures_equipment_type
    IS 'Составной B-tree: анализ отказов по оборудованию и виду отказа';
COMMENT ON INDEX oilfield.idx_failures_stop_date_brin
    IS 'BRIN по дате остановки: для больших таблиц с естественной сортировкой';