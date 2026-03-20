-- Задания 1 и 3
CREATE TABLE sessions (
    date_start timestamp NOT NULL,
    date_finish timestamp NOT NULL,
    session_id int4 PRIMARY KEY,
    user_id int4 NOT NULL
);

CREATE TABLE payments (
    date timestamp NOT NULL,
    user_id int4 NOT NULL,
    order_id int4 PRIMARY KEY,
    offer_id int4 NOT NULL,
    usd_price numeric NOT NULL
);

CREATE TABLE event_offers (
    date_start date NOT NULL,
    date_finish date NOT NULL,
    offer_id int4 NOT NULL,
    offer_name text NOT NULL,
    event_name text NOT NULL,
    PRIMARY KEY (offer_id, event_name, date_start)
);

-- Задание 2
CREATE TYPE event_name_enum AS ENUM (
    'authorization',
    'city_visit',
    'hero_summon',
    'payment',
    'pve_activity',
    'pvp_activity',
    'reconnection',
    'registration',
    'shop_visit',
    'team_edit'
);

CREATE TABLE events (
    datetime timestamp NOT NULL,
    user_id int4 NOT NULL,
    event_name event_name_enum NOT NULL
);

CREATE INDEX idx_events_user_datetime ON events (user_id, datetime);
CREATE INDEX idx_payments_user_date ON payments (user_id, date);
CREATE INDEX idx_payments_offer ON payments (offer_id);
