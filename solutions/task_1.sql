-- Задание 1: Доля покупателей event_2, которые не покупали в event_1.
--
-- Цель: среди пользователей, купивших офферы второго ивента,
--        найти долю тех, кто НЕ покупал офферы первого ивента.
--
-- Шаги:
--   1. «buyers_event_2» — пользователи с покупками офферов event_name_2
--      (дата платежа попадает в период показа оффера).
--   2. «buyers_event_1» — аналогично для event_name_1.
--   3. Основной SELECT: LEFT JOIN двух множеств — считаем долю тех,
--      кто есть в event_2, но отсутствует в event_1.
--      Результат — одно число от 0 до 1, округлённое до 2 знаков.

WITH buyers_event_2 AS (
    SELECT DISTINCT p.user_id
    FROM payments p
    INNER JOIN event_offers eo
        ON eo.offer_id = p.offer_id
       AND eo.event_name = 'event_name_2'
       AND p.date::date BETWEEN eo.date_start AND eo.date_finish
),
buyers_event_1 AS (
    SELECT DISTINCT p.user_id
    FROM payments p
    INNER JOIN event_offers eo
        ON eo.offer_id = p.offer_id
       AND eo.event_name = 'event_name_1'
       AND p.date::date BETWEEN eo.date_start AND eo.date_finish
)
SELECT
    ROUND(
        COUNT(*) FILTER (WHERE b1.user_id IS NULL)::numeric
        / NULLIF((SELECT COUNT(*) FROM buyers_event_2), 0),
        2
    ) AS share_no_purchase_in_event_1
FROM buyers_event_2 b2
LEFT JOIN buyers_event_1 b1 ON b1.user_id = b2.user_id;
