-- Задание 2: Средняя длина пользовательской сессии за вчера.
--
-- Цель: определить сессии по бизнес-правилу (разрыв между событиями > 30 мин
--        = новая сессия) и вычислить среднюю длину сессии за вчерашний день.
--
-- Шаги:
--   1. «yesterday_events» — фильтруем события только за вчера.
--   2. «ordered» — LAG(datetime) для каждого пользователя, чтобы знать
--      время предыдущего события.
--   3. «boundaries» — ставим флаг is_new_session = 1, если разрыв > 30 мин
--      или это первое событие пользователя.
--   4. «sessionized» — накопительная сумма флагов → номер сессии (session_idx).
--   5. «session_lengths» — длина каждой сессии = max(datetime) − min(datetime).
--   6. Основной SELECT: среднее по всем сессиям в минутах, округлённое до 2 знаков.
--      Сессии из одного события (длина = 0) исключены фильтром.

WITH yesterday_events AS (
    SELECT datetime, user_id, event_name
    FROM events
    WHERE datetime::date = (CURRENT_DATE - INTERVAL '1 day')::date
),
ordered AS (
    SELECT
        ye.*,
        LAG(datetime) OVER (PARTITION BY user_id ORDER BY datetime) AS prev_dt
    FROM yesterday_events ye
),
boundaries AS (
    SELECT
        *,
        CASE
            WHEN prev_dt IS NULL THEN 1
            WHEN datetime - prev_dt > INTERVAL '30 minutes' THEN 1
            ELSE 0
        END AS is_new_session
    FROM ordered
),
sessionized AS (
    SELECT
        *,
        SUM(is_new_session) OVER (PARTITION BY user_id ORDER BY datetime) AS session_idx
    FROM boundaries
),
session_lengths AS (
    SELECT
        user_id,
        session_idx,
        MAX(datetime) - MIN(datetime) AS session_span
    FROM sessionized
    GROUP BY user_id, session_idx
)
SELECT
    ROUND((AVG(EXTRACT(EPOCH FROM session_span)) / 60.0)::numeric, 2) AS avg_session_length_minutes
FROM session_lengths
WHERE session_span > INTERVAL '0';

-- Примечание: если мы НЕ хотим исключать нулевые сессии, то можно удалить фильтр WHERE session_span > INTERVAL '0'.
