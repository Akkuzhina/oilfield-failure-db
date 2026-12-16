-- PL/pgSQL-функция: стоимость ремонта на час простоя
-- Обрабатывает: отказ не найден, NULL-стоимость, NULL-простой, деление на 0

CREATE OR REPLACE FUNCTION oilfield.calc_cost_per_hour(p_failure_id BIGINT)
RETURNS NUMERIC AS $$
DECLARE
    v_cost  NUMERIC(12,2);
    v_hours INTEGER;
BEGIN
    SELECT repair_cost, downtime_hours
      INTO v_cost, v_hours
      FROM oilfield.failures
     WHERE failure_id = p_failure_id;

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    IF v_cost IS NULL OR v_hours IS NULL THEN
        RETURN NULL;
    END IF;

    IF v_hours = 0 THEN
        RETURN NULL;
    END IF;

    RETURN ROUND(v_cost / v_hours, 2);
END;
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION oilfield.calc_cost_per_hour(BIGINT)
    IS 'Стоимость ремонта на час простоя; NULL если отказ не найден, нет стоимости/простоя или простой = 0';