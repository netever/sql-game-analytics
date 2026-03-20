-- Задание 3: Доля покупателей из группы по дням за прошлую неделю.
--
-- Цель: для заданной группы пользователей показать, какая доля из них
--        совершала покупки в каждый из 7 последних дней.
--
-- Шаги:
--   1. «users» — определяем группу (здесь: все, кто покупал офферы event_name_2).
--   2. «user_group_size» — считаем размер группы для расчёта доли.
--   3. «days» — генерируем ряд дат от (сегодня − 7 дней) до вчера включительно.
--   4. Основной SELECT: для каждого дня считаем уникальных покупателей из группы
--      и делим на размер группы → доля от 0 до 1, округлённая до 3 знаков.

WITH users AS (
    SELECT DISTINCT p.user_id
    FROM payments p
    INNER JOIN event_offers eo
        ON eo.offer_id = p.offer_id
       AND eo.event_name = 'event_name_2'
       AND p.date::date BETWEEN eo.date_start AND eo.date_finish
),
user_group_size AS (
    SELECT COUNT(*)::numeric AS n FROM users
),
days AS (
    SELECT gs::date AS d
    FROM generate_series(
        (CURRENT_DATE - INTERVAL '7 days')::date,
        (CURRENT_DATE - INTERVAL '1 day')::date,
        INTERVAL '1 day'
    ) AS gs
)
SELECT
    d.d AS day,
    ROUND(
        COUNT(DISTINCT gp.user_id)::numeric
        / NULLIF((SELECT n FROM user_group_size), 0),
        3
    ) AS share_purchased_that_day
FROM days d
LEFT JOIN (
    SELECT p.date, p.user_id
    FROM payments p
    INNER JOIN users u ON u.user_id = p.user_id
) gp ON gp.date::date = d.d
GROUP BY d.d
ORDER BY d.d;
