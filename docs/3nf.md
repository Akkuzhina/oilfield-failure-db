# Нормализация: 3НФ

Схема приведена к **3НФ**: неключевые атрибуты зависят от полного ключа и только от него; транзитивных зависимостей нет.

## 1. Денормализованная таблица `failures_flat`

Одна широкая строка на отказ. Ремонты хранятся **списком в одной ячейке** (`repairs_text`), атрибуты скважины, оборудования, типа, причины, сотрудника дублируются в каждой строке.

| failure_id | stop_date | severity | equipment_id | model | type_code | well_id | well_number | region | cause_code | cause_group | repairs_text |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1001 | 2024-03-15 | major | 10 | M-1 | ESP | 1 | Скв-001 | Тюменская | wear | mechanical | текущий, капитальный |
| 1002 | 2024-06-20 | critical | 10 | M-1 | ESP | 1 | Скв-001 | Тюменская | corrosion | mechanical | аварийный |
| 1003 | 2024-09-05 | minor | 11 | M-2 | SRP | 2 | Скв-002 | ХМАО | power_failure | electrical | текущий |

В строке 1001 в одной ячейке `repairs_text` — **два ремонта** через запятую (`текущий, капитальный`). Это нарушение 1НФ — повторяющаяся группа.

## 2. Аномалии в `failures_flat`

**Аномалия вставки.**
- Нельзя добавить новую скважину без отказа — атрибуты скважины хранятся только в строках отказов.
- Нельзя добавить тип оборудования без отказа.
- Нельзя добавить сотрудника без ремонта.

**Аномалия обновления.**
- Смена региона скважины требует обновления **всех строк** с этим `well_id`. Пропуск → в БД два разных региона для одной скважины.
- Смена названия типа — то же для всех строк с этим `type_id`.
- Смена бригады сотрудника — то же для всех строк, где он упомянут.

**Аномалия удаления.**
- Удаление последнего отказа скважины → теряется информация о скважине (`well_number`, `field_name`, `region`).
- Удаление последнего ремонта сотрудника → теряется информация о сотруднике.
- Удаление всех отказов типа → теряется тип.

## 3. Шаг 1 — 1НФ (устранение повторяющихся групп)

**Что нарушает 1НФ**: ячейка `repairs_text` содержит список ремонтов (`текущий, капитальный`) — значение не атомарно.

**Действие**: выносим ремонты в отдельные строки. Составной ключ `(failure_id, repair_id)`.

| failure_id | repair_id | stop_date | severity | equipment_id | type_code | well_id | region | cause_code | repair_start | repair_end | repair_type | employee_name | position | brigade | repair_cost | repair_result |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1001 | R1 | 2024-03-15 | major | 10 | ESP | 1 | Тюменская | wear | 2024-03-16 | 2024-03-17 | current | Иванов | Оператор | Бригада 1 | 3000 | fixed |
| 1001 | R2 | 2024-03-15 | major | 10 | ESP | 1 | Тюменская | wear | 2024-04-01 | 2024-04-05 | major | Петров | Мастер | Бригада 2 | 2000 | fixed |
| 1002 | R3 | 2024-06-20 | critical | 10 | ESP | 1 | Тюменская | corrosion | 2024-06-21 | 2024-06-23 | emergency | Петров | Мастер | Бригада 2 | 8000 | replaced |
| 1003 | R4 | 2024-09-05 | minor | 11 | SRP | 2 | ХМАО | power_failure | 2024-09-05 | 2024-09-06 | current | Сидоров | Инженер | Бригада 3 | 1500 | fixed |

**Что изменилось**: значения атомарны. Аномалии вставки/обновления/удаления остались и усилились — атрибуты отказа дублируются на каждый ремонт (строка 1001 повторяется дважды).

## 4. Шаг 2 — 2НФ (устранение частичных зависимостей)

**Ключ** — составной: `(failure_id, repair_id)`.

**Частичные зависимости**:
- Атрибуты отказа (`stop_date`, `severity`, `equipment_id`, `well_id`, `cause_code`, ...) зависят **только от `failure_id`**, не от `(failure_id, repair_id)`.
- Атрибуты ремонта (`repair_start`, `repair_end`, `repair_type`, `employee_name`, `position`, `brigade`, `repair_cost`, `repair_result`) зависят **только от `repair_id`**.

**Действие**: разбиваем на две таблицы.

**`failures_2nf`** (PK `failure_id`):

| failure_id | stop_date | severity | equipment_id | type_code | well_id | region | cause_code |
|---|---|---|---|---|---|---|---|
| 1001 | 2024-03-15 | major | 10 | ESP | 1 | Тюменская | wear |
| 1002 | 2024-06-20 | critical | 10 | ESP | 1 | Тюменская | corrosion |
| 1003 | 2024-09-05 | minor | 11 | SRP | 2 | ХМАО | power_failure |

**`repairs_2nf`** (PK `repair_id`):

| repair_id | failure_id | repair_start | repair_end | repair_type | employee_name | position | brigade | repair_cost | repair_result |
|---|---|---|---|---|---|---|---|---|---|
| R1 | 1001 | 2024-03-16 | 2024-03-17 | current | Иванов | Оператор | Бригада 1 | 3000 | fixed |
| R2 | 1001 | 2024-04-01 | 2024-04-05 | major | Петров | Мастер | Бригада 2 | 2000 | fixed |
| R3 | 1002 | 2024-06-21 | 2024-06-23 | emergency | Петров | Мастер | Бригада 2 | 8000 | replaced |
| R4 | 1003 | 2024-09-05 | 2024-09-06 | current | Сидоров | Инженер | Бригада 3 | 1500 | fixed |

**Что изменилось**: частичные зависимости устранены. Остались транзитивные.

## 5. Шаг 3 — 3НФ (устранение транзитивных зависимостей)

**Транзитивные зависимости**:

В `failures_2nf`:
- `failure_id → equipment_id → (type_code, ...)`; `type_id → type_name`
- `failure_id → well_id → (well_number, field_name, region)`
- `failure_id → cause_id → (cause_code, cause_group, cause_name)`

В `repairs_2nf`:
- `repair_id → employee_id → (full_name, position, brigade)`

**Действие**: выносим транзитивные атрибуты в отдельные таблицы-справочники; в фактах оставляем только FK.

**Итоговая 3НФ-схема** (9 таблиц):

| Таблица | PK | FK |
|---|---|---|
| `wells` | `well_id` | — |
| `equipment_types` | `equipment_type_id` | — |
| `equipment_models` | `model_id` | `equipment_type_id → equipment_types` |
| `failure_causes` | `failure_cause_id` | — |
| `personnel` | `employee_id` | — |
| `equipment` | `equipment_id` | `well_id → wells`, `equipment_type_id → equipment_types`, `model_id → equipment_models` |
| `failures` | `failure_id` | `equipment_id → equipment`, `well_id → wells`, `failure_cause_id → failure_causes` |
| `repairs` | `repair_id` | `failure_id → failures`, `well_id → wells`, `employee_id → personnel` |
| `failure_status_history` | `history_id` | `failure_id → failures`, `well_id → wells`, `changed_by → personnel` |

