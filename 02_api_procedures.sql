CREATE OR REPLACE PROCEDURE billing_api.add_tariff(
	p_tar_name VARCHAR, 
	p_subs_fee NUMERIC(12, 2), 
	p_inc_min INT,
	p_min_price NUMERIC(12, 2)
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    IF p_tar_name IS NULL OR TRIM(p_tar_name) = '' THEN
        RAISE EXCEPTION 'Tariff name cannot be empty';
    END IF;
    
    IF p_subs_fee IS NULL OR p_inc_min IS NULL OR p_min_price IS NULL THEN
        RAISE EXCEPTION 'Tariff parameters cannot be NULL';
    END IF;
    
    IF p_subs_fee < 0 OR p_inc_min < 0 OR p_min_price < 0 THEN
        RAISE EXCEPTION 'Tariff parameters (minutes, prices) cannot be negative';
    END IF;
	
	INSERT INTO billing_core.tariff(tariff_name, subscription_fee, included_minutes, minute_price)
	VALUES(TRIM(p_tar_name), p_subs_fee, p_inc_min, p_min_price);
	
EXCEPTION
	WHEN unique_violation THEN
		RAISE EXCEPTION 'Tariff with name % already exists', p_tar_name;
END;
$$;


CREATE OR REPLACE PROCEDURE billing_api.update_tariff(
    p_id INT,
    p_tar_name VARCHAR DEFAULT NULL, 
    p_subs_fee NUMERIC(12, 2) DEFAULT NULL, 
    p_inc_min INT DEFAULT NULL,
	p_min_price NUMERIC(12, 2) DEFAULT NULL
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
	IF p_id IS NULL THEN
        RAISE EXCEPTION 'Tariff id cannot be NULL';
    END IF;
    
    IF p_tar_name IS NOT NULL AND TRIM(p_tar_name) = '' THEN
        RAISE EXCEPTION 'Tariff name cannot be empty';
    END IF;
    
    IF (p_subs_fee IS NOT NULL AND p_subs_fee < 0) OR 
       (p_inc_min IS NOT NULL AND p_inc_min < 0) OR 
       (p_min_price IS NOT NULL AND p_min_price < 0) THEN
        RAISE EXCEPTION 'Tariff parameters (minutes, prices) cannot be negative';
    END IF;

    UPDATE billing_core.tariff
    SET 
        tariff_name = COALESCE(TRIM(p_tar_name), tariff_name),
        subscription_fee = COALESCE(p_subs_fee, subscription_fee),
        included_minutes = COALESCE(p_inc_min, included_minutes),
        minute_price = COALESCE(p_min_price, minute_price)
    WHERE id = p_id;
    
    IF NOT FOUND THEN
    	RAISE EXCEPTION 'Tariff with id % not found', p_id;
	END IF;

EXCEPTION
	WHEN unique_violation THEN
		RAISE EXCEPTION 'Tariff with name % already exists', p_tar_name;
END;
$$;


CREATE OR REPLACE PROCEDURE billing_api.deactivate_tariff(
    p_id INT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
	IF p_id IS NULL THEN
        RAISE EXCEPTION 'Tariff id cannot be NULL';
    END IF;
   
    UPDATE billing_core.tariff
    SET 
        is_active = FALSE
    WHERE id = p_id AND is_active = TRUE;
    
    IF NOT FOUND THEN
    	RAISE EXCEPTION 'Active tariff with id % not found', p_id;
	END IF;
END;
$$;


CREATE OR REPLACE PROCEDURE billing_api.add_subscriber(
	p_name VARCHAR,
	p_surname VARCHAR,
	p_phone_number CHAR(12),
	p_tariff_id INT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN	
	IF p_phone_number IS NULL OR TRIM(p_phone_number) = '' THEN
		RAISE EXCEPTION 'Phone number cannot be empty';
	END IF;
	
	IF p_tariff_id IS NULL THEN
		RAISE EXCEPTION 'Tariff id cannot be NULL';
	END IF;
	
	IF (p_name IS NULL OR TRIM(p_name) = '') OR (p_surname IS NULL OR TRIM(p_surname) = '') THEN
		RAISE EXCEPTION 'Surname and name cannot be empty, check the parameters';
	END IF;
	
	IF NOT EXISTS (SELECT 1 FROM billing_core.tariff WHERE id = p_tariff_id AND is_active = TRUE) THEN
		RAISE EXCEPTION 'Active tariff with id % not found', p_tariff_id;
	END IF;
		
	
	INSERT INTO billing_core.subscribers(name, surname, phone_number, tariff_id)
	VALUES(
		TRIM(p_name), 
		TRIM(p_surname), 
		TRIM(p_phone_number), 
		p_tariff_id
		);
		
EXCEPTION
	WHEN unique_violation THEN
		RAISE EXCEPTION 'Subscriber with phone number % already exists', p_phone_number;
	WHEN check_violation THEN
		RAISE EXCEPTION 'Phone number is not valid';
END;
$$;


CREATE OR REPLACE PROCEDURE billing_api.update_subscriber(
    p_id INT,
    p_name VARCHAR DEFAULT NULL,
	p_surname VARCHAR DEFAULT NULL,
	p_phone_number CHAR(12) DEFAULT NULL,
	p_tariff_id INT DEFAULT NULL
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
	IF p_id IS NULL THEN
    	RAISE EXCEPTION 'Subscriber id cannot be NULL';
	END IF;

	IF p_phone_number IS NOT NULL AND TRIM(p_phone_number) = '' THEN
		RAISE EXCEPTION 'Phone number cannot be empty';
	END IF;
	
	IF (p_name IS NOT NULL AND TRIM(p_name) = '') OR (p_surname IS NOT NULL AND TRIM(p_surname) = '') THEN
		RAISE EXCEPTION 'Surname and name cannot be empty';
	END IF;
	
	IF p_tariff_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM billing_core.tariff WHERE id = p_tariff_id AND is_active = TRUE) THEN
		RAISE EXCEPTION 'Active tariff with id % not found', p_tariff_id;
	END IF;

    UPDATE billing_core.subscribers
    SET 
        name = COALESCE(TRIM(p_name), name),
        surname = COALESCE(TRIM(p_surname), surname),
        phone_number = COALESCE(TRIM(p_phone_number), phone_number),
        tariff_id = COALESCE(p_tariff_id, tariff_id)
    WHERE id = p_id;
    
    IF NOT FOUND THEN
    	RAISE EXCEPTION 'Subscriber with id % not found', p_id;
	END IF;

EXCEPTION
	WHEN unique_violation THEN
		RAISE EXCEPTION 'Subscriber with phone number % already exists', p_phone_number;
	WHEN check_violation THEN
		RAISE EXCEPTION 'Phone number is not valid';
END;
$$;

CREATE OR REPLACE PROCEDURE billing_api.block_subscriber(
	p_subscriber_id INT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
	IF p_subscriber_id IS NULL THEN
		RAISE EXCEPTION 'Subscriber id cannot be NULL';
	END IF;
	
	UPDATE billing_core.subscribers
	SET status = 'blocked'
	WHERE id = p_subscriber_id;
	
    IF NOT FOUND THEN
    	RAISE EXCEPTION 'Subscriber with id % not found', p_subscriber_id;
	END IF;
END;
$$;


CREATE OR REPLACE PROCEDURE billing_api.unblock_subscriber(
	p_subscriber_id INT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
	IF p_subscriber_id IS NULL THEN
		RAISE EXCEPTION 'Subscriber id cannot be NULL';
	END IF;
	
	UPDATE billing_core.subscribers
	SET status = CASE
    		WHEN current_balance < 0 THEN 'suspended'
    		ELSE 'active'
    		END
	WHERE id = p_subscriber_id;
	
    IF NOT FOUND THEN
    	RAISE EXCEPTION 'Subscriber with id % not found', p_subscriber_id;
	END IF;
END;
$$;

CREATE OR REPLACE FUNCTION billing_api.get_subscriber_info(p_phone_number CHAR(12))
RETURNS TABLE (
	id INT,
	name VARCHAR,
	surname VARCHAR,
	phone_number CHAR(12),
	tariff_name VARCHAR,
	subscription_fee NUMERIC(12, 2),
	current_balance NUMERIC(12, 2),
	current_minutes INT,
	status VARCHAR,
	registered_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN 
    IF p_phone_number IS NULL OR TRIM(p_phone_number) = '' THEN
        RAISE EXCEPTION 'Phone number cannot be empty';
    END IF;
	
	RETURN QUERY
		SELECT
			s.id,
			s.name,
			s.surname,
			s.phone_number,
			t.tariff_name,
			t.subscription_fee,
			s.current_balance,
			s.current_minutes,
			s.status,
			s.registered_at
		FROM billing_core.subscribers AS s
		JOIN billing_core.tariff AS t
			ON s.tariff_id = t.id
		WHERE s.phone_number = TRIM(p_phone_number);
	
		IF NOT FOUND THEN
	        RAISE EXCEPTION 'Subscriber with phone number % not found', p_phone_number;
	    END IF;
END;
$$;


CREATE OR REPLACE PROCEDURE billing_api.charge_subscription_fee(
	p_subscriber_id INT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
	v_fee NUMERIC(12, 2);
	v_minutes INT;
BEGIN
	IF p_subscriber_id IS NULL THEN
		RAISE EXCEPTION 'Subscriber cannot be NULL';
	END IF;
	
	SELECT t.subscription_fee, t.included_minutes
	INTO v_fee, v_minutes
	FROM billing_core.tariff AS t
	JOIN billing_core.subscribers AS s
		ON t.id = s.tariff_id
	WHERE s.id = p_subscriber_id AND s.status = 'active'
	FOR UPDATE OF s;
	
	IF NOT FOUND THEN
		RAISE EXCEPTION 'Active subscriber with id % not found', p_subscriber_id;
	END IF;
	
	UPDATE billing_core.subscribers
	SET current_balance = current_balance - v_fee,
		current_minutes = v_minutes,
		status = CASE
        	WHEN current_balance - v_fee < 0 AND status = 'active' THEN 'suspended'
        	ELSE status
    	END
	WHERE id = p_subscriber_id;
	
	INSERT INTO billing_core.money_transactions(subscriber_id, amount, operation_type)
	VALUES (p_subscriber_id, v_fee, 'debit'); 
END;
$$;


CREATE OR REPLACE PROCEDURE billing_api.deposit_balance(
	p_subscriber_id INT,
	p_amount NUMERIC(12, 2)
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
	IF p_subscriber_id IS NULL THEN
		RAISE EXCEPTION 'Subscriber cannot be NULL';
	END IF;
	
	IF p_amount IS NULL THEN
		RAISE EXCEPTION 'Deposit amount cannot be NULL';
	END IF;
	
	IF p_amount <= 0 THEN
		RAISE EXCEPTION 'Deposit amount should be greater than zero';
	END IF;

	UPDATE billing_core.subscribers
	SET 
		current_balance = current_balance + p_amount,
		status = CASE
        	WHEN current_balance + p_amount >= 0 AND status = 'suspended'
        	THEN 'active'
        	ELSE status 
    	END
	WHERE id = p_subscriber_id;
	
	IF NOT FOUND THEN
		RAISE EXCEPTION 'Subscriber with id % not found', p_subscriber_id;
	END IF;
	
	INSERT INTO billing_core.money_transactions(subscriber_id, amount, operation_type)
	VALUES (p_subscriber_id, p_amount, 'deposit');
END;
$$;


CREATE OR REPLACE FUNCTION billing_api.get_user_minutes(
	p_subscriber_id INT
) 
RETURNS INT
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
	v_minutes INT;
	v_balance NUMERIC(12, 2);
	v_status VARCHAR;
BEGIN
	IF p_subscriber_id IS NULL THEN
		RAISE EXCEPTION 'Subscriber id cannot be NULL';
	END IF;
	
	SELECT current_balance, current_minutes, status
	INTO v_balance, v_minutes, v_status
	FROM billing_core.subscribers
	WHERE id = p_subscriber_id;
	
	IF NOT FOUND THEN
		RAISE EXCEPTION 'Subscriber with id % not found', p_subscriber_id;
	END IF;
	
	IF v_status <> 'active' OR v_balance < 0 THEN
		RETURN 0;
	END IF;
	
	RETURN v_minutes;
END;
$$;


CREATE OR REPLACE FUNCTION billing_api.get_user_transactions(p_subscriber_id INT)
RETURNS TABLE (
    id BIGINT,
    amount NUMERIC(12, 2),  
    operation_type VARCHAR(20),
    transaction_date TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    IF p_subscriber_id IS NULL THEN
        RAISE EXCEPTION 'Subscriber id cannot be NULL';
    END IF;
	
	RETURN QUERY
		SELECT 
			mt.id, 
			mt.amount, 
			mt.operation_type, 
			mt.transaction_date
		FROM billing_core.money_transactions AS mt
		WHERE mt.subscriber_id = p_subscriber_id
		ORDER BY mt.transaction_date DESC, mt.id DESC;
	IF NOT FOUND THEN
		IF NOT EXISTS (
	        SELECT 1
	        FROM billing_core.subscribers AS s
	        WHERE s.id = p_subscriber_id
	    ) THEN
        	RAISE EXCEPTION 'Subscriber with id % not found', p_subscriber_id;
    	END IF;
    END IF;
END;
$$;


CREATE OR REPLACE PROCEDURE billing_api.charge_completed_call(
    p_subscriber_id INT,
    p_dur_min INT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_subs_minutes INT;
    v_minute_price NUMERIC(12, 2);
    v_minutes_over_pack INT;
BEGIN
	IF p_subscriber_id IS NULL THEN
    	RAISE EXCEPTION 'Subscriber id cannot be NULL';
	END IF;

    IF p_dur_min IS NULL OR p_dur_min <= 0 THEN
        RAISE EXCEPTION 'Call duration must be greater than zero';
    END IF;

	PERFORM 1 FROM billing_core.subscribers WHERE id = p_subscriber_id FOR UPDATE;
	
	SELECT t.minute_price, s.current_minutes
	INTO v_minute_price, v_subs_minutes
	FROM billing_core.tariff AS t
	JOIN billing_core.subscribers AS s
		ON t.id = s.tariff_id AND p_subscriber_id = s.id;
	
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Subscriber % not found', p_subscriber_id;
    END IF;
	
    IF v_subs_minutes = 0 THEN
    	UPDATE billing_core.subscribers
		SET current_balance = current_balance - (v_minute_price * p_dur_min),
		    status = CASE
		        WHEN current_balance - (v_minute_price * p_dur_min) < 0 AND status = 'active' THEN 'suspended'
		        ELSE status
			END
		WHERE id = p_subscriber_id;
		
		INSERT INTO billing_core.money_transactions(subscriber_id, amount, operation_type)
		VALUES (p_subscriber_id, (v_minute_price * p_dur_min), 'paid_call');
		
		INSERT INTO billing_core.minutes_transactions(subscriber_id, duration_min, minutes_type)
		VALUES (p_subscriber_id, p_dur_min, 'paid');
	ELSE
		IF v_subs_minutes >= p_dur_min THEN
			UPDATE billing_core.subscribers
			SET current_minutes = v_subs_minutes - p_dur_min
			WHERE id = p_subscriber_id;
		
			INSERT INTO billing_core.minutes_transactions(subscriber_id, duration_min, minutes_type)
			VALUES (p_subscriber_id, p_dur_min, 'tariff');
		ELSE
			v_minutes_over_pack := p_dur_min - v_subs_minutes;
			
			UPDATE billing_core.subscribers
			SET current_minutes = 0,
				current_balance = current_balance - (v_minutes_over_pack * v_minute_price),
			    status = CASE
			        WHEN current_balance - (v_minutes_over_pack * v_minute_price) < 0 AND status = 'active' THEN 'suspended'
			        ELSE status
				END
			WHERE id = p_subscriber_id;
		
			INSERT INTO billing_core.minutes_transactions(subscriber_id, duration_min, minutes_type)
			VALUES (p_subscriber_id, v_subs_minutes, 'tariff');
			
			INSERT INTO billing_core.minutes_transactions(subscriber_id, duration_min, minutes_type)
			VALUES (p_subscriber_id, v_minutes_over_pack, 'paid');
			
			INSERT INTO billing_core.money_transactions(subscriber_id, amount, operation_type)
			VALUES (p_subscriber_id, (v_minutes_over_pack * v_minute_price), 'paid_call');
		END IF;
	END IF;
END;
$$;


CREATE OR REPLACE PROCEDURE billing_api.transfer_money(
	p_from_id INT,
	p_to_id INT,
	p_amount NUMERIC(12, 2)
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
	v_first_lock_id INT;
	v_second_lock_id INT;
	v_from_balance NUMERIC(12, 2);
	v_from_status VARCHAR;
BEGIN
	IF p_from_id IS NULL OR p_to_id IS NULL THEN
    	RAISE EXCEPTION 'Subscriber id cannot be NULL';
	END IF;

     IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'Transfer amount cannot be zero or negative';
    END IF;
    
    IF p_from_id = p_to_id THEN
        RAISE EXCEPTION 'Cannot transfer money to yourself';
    END IF;
	
	IF p_from_id < p_to_id THEN
		v_first_lock_id := p_from_id;
		v_second_lock_id := p_to_id;
	ELSE
		v_first_lock_id := p_to_id;
		v_second_lock_id := p_from_id;
	END IF;
	
	PERFORM 1 FROM billing_core.subscribers WHERE id = v_first_lock_id FOR UPDATE;
	PERFORM 1 FROM billing_core.subscribers WHERE id = v_second_lock_id FOR UPDATE;
	
	IF NOT EXISTS (
        SELECT 1
        FROM billing_core.subscribers
        WHERE id = p_from_id
    ) THEN
        RAISE EXCEPTION 'Sender not found';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM billing_core.subscribers
        WHERE id = p_to_id
    ) THEN
        RAISE EXCEPTION 'Recipient not found';
    END IF;
	
	SELECT current_balance, status
	INTO v_from_balance, v_from_status
	FROM billing_core.subscribers
	WHERE id = p_from_id;

    IF v_from_status <> 'active' THEN
    	RAISE EXCEPTION 'Sender account is not active';
	END IF;

    IF v_from_balance < p_amount THEN
        RAISE EXCEPTION 'Money not enough for transfer';
    END IF;
    
	UPDATE billing_core.subscribers
	SET current_balance = current_balance - p_amount
	WHERE id = p_from_id;
	
	UPDATE billing_core.subscribers
	SET current_balance = current_balance + p_amount,
		status = CASE
	        WHEN current_balance + p_amount >= 0
	             AND status = 'suspended'
	        THEN 'active'
	        ELSE status
	    END
	WHERE id = p_to_id;
	
	INSERT INTO billing_core.money_transactions(subscriber_id, amount, operation_type)
	VALUES (p_from_id, p_amount, 'debit');
	
	INSERT INTO billing_core.money_transactions(subscriber_id, amount, operation_type)
	VALUES (p_to_id, p_amount, 'deposit');
END;
$$;