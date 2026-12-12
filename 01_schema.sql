CREATE SCHEMA IF NOT EXISTS billing_core;

CREATE TABLE IF NOT EXISTS billing_core.tariff (
	id SERIAL PRIMARY KEY,
	tariff_name VARCHAR(100) NOT NULL UNIQUE, -- Название тарифа
	subscription_fee NUMERIC(12, 2) NOT NULL DEFAULT 0.00, -- Плата за тариф
	included_minutes INT NOT NULL DEFAULT 0, -- Кол-во минут в пакете
	minute_price NUMERIC(12, 2) NOT NULL DEFAULT 0.00, -- Стоимость минуты сверх пакета
	is_active BOOLEAN NOT NULL DEFAULT TRUE, -- Активен ли тариф True/False
	
	CONSTRAINT chk_tariff_subscription_fee
		CHECK (subscription_fee >= 0),
	CONSTRAINT chk_tariff_included_minutes
		CHECK (included_minutes >= 0),
	CONSTRAINT chk_tariff_minute_price
		CHECK (minute_price >= 0)
);


CREATE TABLE IF NOT EXISTS billing_core.subscribers (
	id SERIAL PRIMARY KEY,
	name VARCHAR(100) NOT NULL, -- Имя абонента
	surname VARCHAR(100) NOT NULL, -- Фамилия абонента
	phone_number CHAR(12) NOT NULL UNIQUE, -- Format: +71234567890
	tariff_id INT NOT NULL, -- Тариф абонента
	current_balance NUMERIC(12, 2) NOT NULL DEFAULT 0, -- Текущий баланс пользователя (может быть отрицательным = долг)
	current_minutes INT NOT NULL DEFAULT 0, -- Текущий остаток минут пользователя
	status VARCHAR(20) NOT NULL DEFAULT 'active', -- Статус абонента
	registered_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), -- Дата подключения
	
    CONSTRAINT fk_tariff_id
        FOREIGN KEY (tariff_id) 
        REFERENCES billing_core.tariff(id) 
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_subscribers_status
    	CHECK (status IN ('active', 'suspended', 'blocked')),
	CONSTRAINT chk_subscribers_current_minutes
		CHECK (current_minutes >= 0),
	CONSTRAINT chk_subscribers_phone_number
		CHECK (phone_number ~ '^\+7[0-9]{10}$')
);


CREATE TABLE IF NOT EXISTS billing_core.money_transactions (
	id BIGSERIAL PRIMARY KEY,
	subscriber_id INT NOT NULL, -- Идентификатор абонента
	amount NUMERIC(12, 2) NOT NULL, -- Сумма транзакции
	operation_type VARCHAR(20) NOT NULL, -- Тип транзакции (списание, пополнение, платный звонок)
	transaction_date TIMESTAMPTZ NOT NULL DEFAULT NOW(), -- Дата совершения транзакции
	
	CONSTRAINT chk_operation_type
		CHECK (operation_type IN ('deposit', 'debit', 'paid_call')),
	CONSTRAINT chk_amount
		CHECK (amount >= 0),
	CONSTRAINT fk_subscriber_id
		FOREIGN KEY (subscriber_id)
		REFERENCES billing_core.subscribers(id)
		ON DELETE RESTRICT
);


CREATE TABLE IF NOT EXISTS billing_core.minutes_transactions (
	id BIGSERIAL PRIMARY KEY,
	subscriber_id INT NOT NULL, -- Идентификатор абонента
	duration_min INT NOT NULL, -- Длительность звонка
	minutes_type VARCHAR(20) NOT NULL, -- (Пакетные минуты, минуты сверх пакета)
	transaction_date TIMESTAMPTZ NOT NULL DEFAULT NOW(), -- Дата совершения звонка
	
	CONSTRAINT chk_minutes_duration_positive
		CHECK (duration_min > 0),
	CONSTRAINT chk_minutes_type
		CHECK (minutes_type IN ('tariff', 'paid')),
	CONSTRAINT fk_min_subscriber_id
		FOREIGN KEY (subscriber_id)
		REFERENCES billing_core.subscribers(id)
		ON DELETE RESTRICT
);


CREATE INDEX IF NOT EXISTS idx_subscribers_tariff_id
ON billing_core.subscribers(tariff_id);


CREATE INDEX IF NOT EXISTS idx_money_transactions_sub_date
ON billing_core.money_transactions(subscriber_id, transaction_date DESC);


CREATE INDEX IF NOT EXISTS idx_minutes_transactions_sub_date
ON billing_core.minutes_transactions(subscriber_id, transaction_date DESC);


CREATE SCHEMA IF NOT EXISTS billing_api;

CREATE OR REPLACE VIEW billing_api.show_tariff AS (
	SELECT
		id,
		tariff_name,
		subscription_fee,
		included_minutes,
		minute_price,
		is_active
	FROM billing_core.tariff
);