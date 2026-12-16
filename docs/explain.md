# EXPLAIN до/после индексов

## B-tree: `idx_failures_well_bt`

Запрос:
```sql
SELECT well_id, count(*), sum(downtime_hours)
FROM oilfield.failures WHERE well_id = 1 GROUP BY well_id;
```

**ДО** (Seq Scan):
```
GroupAggregate  (cost=0.00..340.51 rows=1 width=24) (actual time=12.899..12.901 rows=1 loops=1)
  ->  Seq Scan on failures  (cost=0.00..338.00 rows=500 width=12) (actual time=0.033..12.755 rows=500 loops=1)
        Filter: (well_id = 1)
        Rows Removed by Filter: 9500
        Buffers: shared hit=213 dirtied=2
Execution Time: 13.076 ms
```

**ПОСЛЕ** (Bitmap Index Scan):
```
GroupAggregate  (cost=8.16..229.92 rows=1 width=24) (actual time=0.889..0.890 rows=1 loops=1)
  ->  Bitmap Heap Scan on failures  (cost=8.16..227.41 rows=500 width=12) (actual time=0.392..0.752 rows=500 loops=1)
        Recheck Cond: (well_id = 1)
        ->  Bitmap Index Scan on idx_failures_well_bt  (cost=0.00..8.04 rows=500 width=0) (actual time=0.355..0.355 rows=500 loops=1)
              Index Cond: (well_id = 1)
Execution Time: 1.050 ms
```

**Ускорение**: 13.076 ms → 1.050 ms, **~12.5×**. Прочитано строк: 10 000 → 500.

## Составной B-tree: `idx_failures_equipment_cause_bt`

Запрос:
```sql
SELECT equipment_id, failure_cause_id, count(*)
FROM oilfield.failures
WHERE equipment_id = 1 AND failure_cause_id = 1
GROUP BY equipment_id, failure_cause_id;
```

**ДО** (Seq Scan):
```
GroupAggregate  (cost=0.00..363.01 rows=1 width=24) (actual time=2.151..2.154 rows=1 loops=1)
  ->  Seq Scan on failures  (cost=0.00..363.00 rows=1 width=16) (actual time=0.021..2.143 rows=17 loops=1)
        Filter: ((equipment_id = 1) AND (failure_cause_id = 1))
        Rows Removed by Filter: 9983
        Buffers: shared hit=213
Execution Time: 2.238 ms
```

**ПОСЛЕ** (Index Only Scan):
```
GroupAggregate  (cost=0.29..8.32 rows=1 width=24) (actual time=0.317..0.318 rows=1 loops=1)
  ->  Index Only Scan using idx_failures_equipment_cause_bt on failures  (cost=0.29..8.30 rows=1 width=16) (actual time=0.304..0.307 rows=17 loops=1)
        Index Cond: ((equipment_id = 1) AND (failure_cause_id = 1))
        Heap Fetches: 1
        Buffers: shared hit=5 read=2
Execution Time: 0.360 ms
```

**Ускорение**: 2.238 ms → 0.360 ms, **~6.2×**. `Index Only Scan`: все нужные поля в индексе, к таблице обращение 1 раз (`Heap Fetches: 1`).

## BRIN: `idx_failures_stop_date_brin`

Запрос:
```sql
SELECT date_trunc('month', stop_date) AS month, count(*)
FROM oilfield.failures
WHERE stop_date >= '2024-01-01' AND stop_date < '2024-02-01'
GROUP BY 1;
```

**ДО** (Seq Scan):
```
HashAggregate  (cost=366.81..373.16 rows=508 width=16) (actual time=2.551..2.553 rows=1 loops=1)
  ->  Seq Scan on failures  (cost=0.00..364.27 rows=508 width=8) (actual time=0.272..2.458 rows=509 loops=1)
        Filter: ((stop_date >= '2024-01-01 00:00:00+05'::timestamptz) AND (stop_date < '2024-02-01 00:00:00+05'::timestamptz))
        Rows Removed by Filter: 9491
        Buffers: shared hit=213
Execution Time: 2.622 ms
```

**ПОСЛЕ** (Bitmap Index Scan on BRIN):
```
HashAggregate  (cost=258.65..265.00 rows=508 width=16) (actual time=1.278..1.279 rows=1 loops=1)
  ->  Bitmap Heap Scan on failures  (cost=12.14..256.11 rows=508 width=8) (actual time=0.108..1.212 rows=509 loops=1)
        Recheck Cond: ((stop_date >= '2024-01-01 00:00:00+05'::timestamptz) AND (stop_date < '2024-02-01 00:00:00+05'::timestamptz))
        Rows Removed by Index Recheck: 5525
        Heap Blocks: lossy=128
        ->  Bitmap Index Scan on idx_failures_stop_date_brin  (cost=0.00..12.01 rows=1980 width=0) (actual time=0.022..0.022 rows=1280 loops=1)
Execution Time: 1.330 ms
```

**Ускорение**: 2.622 ms → 1.330 ms, **~2.0×**. BRIN — lossy-индекс по диапазонам блоков; на 10 000 строк даёт умеренный эффект, но занимает в разы меньше места и эффективен на миллионах строк с монотонным временем.

## Сводная таблица

| Индекс | Вид | До, мс | После, мс | Ускорение |
|---|---|---|---|---|
| `idx_failures_well_bt` | B-tree | 13.076 | 1.050 | ~12.5× |
| `idx_failures_equipment_cause_bt` | составной B-tree | 2.238 | 0.360 | ~6.2× |
| `idx_failures_stop_date_brin` | BRIN | 2.622 | 1.330 | ~2.0× |