-- ========================================================================
-- event_offers: 1000 строк
-- event_name_1: offer_id 1..500   (окно показа: Jan 1–14, 2024)
-- event_name_2: offer_id 251..750 (окно показа: Feb 1–14, 2024)
-- Пересечение offer_id 251..500 — один и тот же оффер в разных евентах.
-- ========================================================================
INSERT INTO event_offers (date_start, date_finish, offer_id, offer_name, event_name)
SELECT
    CASE WHEN i <= 500 THEN DATE '2024-01-01' ELSE DATE '2024-02-01' END,
    CASE WHEN i <= 500 THEN DATE '2024-01-14' ELSE DATE '2024-02-14' END,
    CASE WHEN i <= 500 THEN i ELSE i - 250 END,
    CASE
        WHEN i <= 500 THEN 'event1_offer_' || i::text
        ELSE 'event2_offer_' || (i - 500)::text
    END,
    CASE WHEN i <= 500 THEN 'event_name_1' ELSE 'event_name_2' END
FROM generate_series(1, 1000) AS g(i);

-- ========================================================================
-- payments: 1000 строк
--
-- i=1..400:    event_1 (Jan 2024), users 1..300   → покупатели event_1
-- i=401..800:  event_2 (Feb 2024), users 201..500 → покупатели event_2
-- i=801..900:  недавние (последние 7 дней), users 201..300 → для task_3
-- i=901..950:  edge: offer_id из event_2 + дата вне окна (Mar) → НЕ event_2
-- i=951..1000: edge: offer_id только из event_2 (501..750) + дата в Jan → ничьи
--
-- Итого для task_1:
--   event_1 buyers = {1..300},  event_2 buyers = {201..500}
--   Только event_2: {301..500} = 200 из 300 → доля ≈ 0.6667
-- ========================================================================
INSERT INTO payments (date, user_id, order_id, offer_id, usd_price)
SELECT
    CASE
        WHEN i <= 400 THEN
            TIMESTAMP '2024-01-01 00:00:00'
            + ((i - 1) % 14) * INTERVAL '1 day'
            + ((i - 1) % 24) * INTERVAL '1 hour'
        WHEN i <= 800 THEN
            TIMESTAMP '2024-02-01 00:00:00'
            + ((i - 401) % 14) * INTERVAL '1 day'
            + ((i - 401) % 24) * INTERVAL '1 hour'
        WHEN i <= 900 THEN
            date_trunc('day', CURRENT_TIMESTAMP)
            - (((i - 801) % 7) + 1) * INTERVAL '1 day'
            + ((i - 801) % 12) * INTERVAL '1 hour'
        WHEN i <= 950 THEN
            TIMESTAMP '2024-03-01 00:00:00'
            + ((i - 901) % 14) * INTERVAL '1 day'
        ELSE
            TIMESTAMP '2024-01-02 00:00:00'
            + ((i - 951) % 13) * INTERVAL '1 day'
    END AS date,
    CASE
        WHEN i <= 400  THEN ((i - 1)   % 300) + 1
        WHEN i <= 800  THEN ((i - 401) % 300) + 201
        WHEN i <= 900  THEN ((i - 801) % 100) + 201
        WHEN i <= 950  THEN ((i - 901) % 50)  + 501
        ELSE                ((i - 951) % 50)  + 551
    END AS user_id,
    i AS order_id,
    CASE
        WHEN i <= 400  THEN ((i - 1)   % 500) + 1
        WHEN i <= 950  THEN ((i - 401) % 500) + 251
        ELSE                ((i - 951) % 250) + 501
    END AS offer_id,
    (0.99 + (((i - 1) % 20) * 1.00))::numeric(10,2) AS usd_price
FROM generate_series(1, 1000) AS g(i);

-- ========================================================================
-- sessions: 1000 строк (таблица из схемы задания 1, в запросах не используется)
-- ========================================================================
INSERT INTO sessions (date_start, date_finish, session_id, user_id)
SELECT
    TIMESTAMP '2024-03-01 00:00:00'
    + ((i - 1) % 30) * INTERVAL '1 day'
    + ((i - 1) % 24) * INTERVAL '1 hour'
    + ((i - 1) % 60) * INTERVAL '1 minute',
    TIMESTAMP '2024-03-01 00:00:00'
    + ((i - 1) % 30) * INTERVAL '1 day'
    + ((i - 1) % 24) * INTERVAL '1 hour'
    + ((i - 1) % 60) * INTERVAL '1 minute'
    + (5 + ((i - 1) % 56)) * INTERVAL '1 minute',
    i,
    ((i - 1) % 400) + 1
FROM generate_series(1, 1000) AS g(i);

-- ========================================================================
-- events: 1000 строк за «вчера» — 6 групп с разными паттернами сессий.
--
-- Group A (users 1..10,   ×1):  одиночное событие → сессия 0 мин
-- Group B (users 11..30,  ×2):  gap = ровно 30 мин → 1 сессия 30 мин (граница ≤30)
-- Group C (users 31..50,  ×2):  gap = 31 мин → 2 сессии по 0 мин (граница >30)
-- Group D (users 51..70,  ×8):  gap = 5 мин → 1 сессия 35 мин
-- Group E (users 71..100, ×10): gap 58 мин → 2 сессии (32 + 28 мин)
-- Group F (users 101..190,×5):  gap 40 мин → 2 сессии (20 + 12 мин)
--
-- Всего сессий: 10+20+40+20+60+180 = 330
-- С нулевой длиной: 50,  без: 280
-- Среднее (все): ≈18.12 мин,  среднее (без нулевых): ≈21.36 мин
-- ========================================================================

-- Group A: одиночное событие (10 users × 1 = 10 строк)
INSERT INTO events (datetime, user_id, event_name)
SELECT
    (CURRENT_DATE - INTERVAL '1 day')::timestamp
    + INTERVAL '10 hours' + (i - 1) * INTERVAL '1 minute',
    i,
    'authorization'::event_name_enum
FROM generate_series(1, 10) AS g(i);

-- Group B: ровно 30-минутный gap → одна сессия (20 users × 2 = 40 строк)
INSERT INTO events (datetime, user_id, event_name)
SELECT
    (CURRENT_DATE - INTERVAL '1 day')::timestamp
    + INTERVAL '10 hours'
    + CASE WHEN e = 1 THEN INTERVAL '0' ELSE INTERVAL '30 minutes' END,
    u,
    CASE WHEN e = 1 THEN 'authorization'::event_name_enum
         ELSE 'shop_visit'::event_name_enum END
FROM generate_series(11, 30)  AS gu(u),
     generate_series(1, 2)    AS ge(e);

-- Group C: 31-минутный gap → две отдельные сессии (20 users × 2 = 40 строк)
INSERT INTO events (datetime, user_id, event_name)
SELECT
    (CURRENT_DATE - INTERVAL '1 day')::timestamp
    + INTERVAL '11 hours'
    + CASE WHEN e = 1 THEN INTERVAL '0' ELSE INTERVAL '31 minutes' END,
    u,
    CASE WHEN e = 1 THEN 'city_visit'::event_name_enum
         ELSE 'payment'::event_name_enum END
FROM generate_series(31, 50)  AS gu(u),
     generate_series(1, 2)    AS ge(e);

-- Group D: 8 событий каждые 5 мин → одна сессия 35 мин (20 users × 8 = 160 строк)
INSERT INTO events (datetime, user_id, event_name)
SELECT
    (CURRENT_DATE - INTERVAL '1 day')::timestamp
    + INTERVAL '12 hours' + (e - 1) * INTERVAL '5 minutes',
    u,
    CASE ((e - 1) % 8)
        WHEN 0 THEN 'authorization'::event_name_enum
        WHEN 1 THEN 'city_visit'::event_name_enum
        WHEN 2 THEN 'hero_summon'::event_name_enum
        WHEN 3 THEN 'payment'::event_name_enum
        WHEN 4 THEN 'pve_activity'::event_name_enum
        WHEN 5 THEN 'pvp_activity'::event_name_enum
        WHEN 6 THEN 'reconnection'::event_name_enum
        ELSE 'shop_visit'::event_name_enum
    END
FROM generate_series(51, 70)  AS gu(u),
     generate_series(1, 8)    AS ge(e);

-- Group E: 10 событий, gap 58 мин → 2 сессии: 32 + 28 мин (30 users × 10 = 300 строк)
INSERT INTO events (datetime, user_id, event_name)
SELECT
    (CURRENT_DATE - INTERVAL '1 day')::timestamp
    + INTERVAL '8 hours'
    + CASE
        WHEN e <= 5 THEN (e - 1) * INTERVAL '8 minutes'
        ELSE INTERVAL '90 minutes' + (e - 6) * INTERVAL '7 minutes'
      END,
    u,
    CASE ((e - 1) % 10)
        WHEN 0 THEN 'authorization'::event_name_enum
        WHEN 1 THEN 'city_visit'::event_name_enum
        WHEN 2 THEN 'hero_summon'::event_name_enum
        WHEN 3 THEN 'payment'::event_name_enum
        WHEN 4 THEN 'pve_activity'::event_name_enum
        WHEN 5 THEN 'pvp_activity'::event_name_enum
        WHEN 6 THEN 'reconnection'::event_name_enum
        WHEN 7 THEN 'registration'::event_name_enum
        WHEN 8 THEN 'shop_visit'::event_name_enum
        ELSE 'team_edit'::event_name_enum
    END
FROM generate_series(71, 100) AS gu(u),
     generate_series(1, 10)   AS ge(e);

-- Group F: 5 событий, gap 40 мин → 2 сессии: 20 + 12 мин (90 users × 5 = 450 строк)
INSERT INTO events (datetime, user_id, event_name)
SELECT
    (CURRENT_DATE - INTERVAL '1 day')::timestamp
    + INTERVAL '14 hours'
    + CASE
        WHEN e <= 3 THEN (e - 1) * INTERVAL '10 minutes'
        ELSE INTERVAL '60 minutes' + (e - 4) * INTERVAL '12 minutes'
      END,
    u,
    CASE ((e - 1) % 5)
        WHEN 0 THEN 'authorization'::event_name_enum
        WHEN 1 THEN 'hero_summon'::event_name_enum
        WHEN 2 THEN 'pve_activity'::event_name_enum
        WHEN 3 THEN 'pvp_activity'::event_name_enum
        ELSE 'team_edit'::event_name_enum
    END
FROM generate_series(101, 190) AS gu(u),
     generate_series(1, 5)     AS ge(e);
