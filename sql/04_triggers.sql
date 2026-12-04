-- ============================================================
-- 04_triggers.sql
-- Delivery & Logistics Management System
-- MySQL 8.0.46
-- ============================================================

USE delivery_logistics;

DROP TRIGGER IF EXISTS trg_cod_before_insert;
DROP TRIGGER IF EXISTS trg_cod_after_insert;
DROP TRIGGER IF EXISTS trg_payment_before_insert;

DELIMITER $$


-- ============================================================
-- TRIGGER 1: Validate COD collection before insertion
-- ============================================================

CREATE TRIGGER trg_cod_before_insert
BEFORE INSERT ON cod_collection
FOR EACH ROW
BEGIN
    DECLARE v_cod_amount DECIMAL(15,2);
    DECLARE v_total_collected DECIMAL(25,2);
    DECLARE v_order_status VARCHAR(20);
    DECLARE v_order_date DATETIME;

    -- 1. Retrieve and lock order information
    SELECT cod_amount, order_status, order_date
    INTO v_cod_amount, v_order_status, v_order_date
    FROM orders
    WHERE order_id = NEW.order_id
    FOR UPDATE;

    -- 2. Validate order existence
    IF v_order_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order does not exist';
    END IF;

    -- 3. Prevent COD collection for cancelled orders
    IF v_order_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Cannot collect COD for a cancelled order';
    END IF;

    -- 4. Check whether COD is required
    IF v_cod_amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'This order does not require COD collection';
    END IF;

    -- 5. Validate collection amount
    IF NEW.amount_collected IS NULL
       OR NEW.amount_collected <= 0
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'COD collection amount must be positive';
    END IF;

    -- 6. Validate collection date
    IF NEW.collection_date < v_order_date THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Collection date cannot precede order date';
    END IF;

    -- 7. Calculate existing COD collections
    SELECT COALESCE(SUM(amount_collected), 0)
    INTO v_total_collected
    FROM cod_collection
    WHERE order_id = NEW.order_id;

    -- 8. Prevent excessive COD collection
    IF v_total_collected + NEW.amount_collected
       > v_cod_amount
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Total COD collected exceeds required COD amount';
    END IF;

END$$


-- ============================================================
-- TRIGGER 2: Automatically update order status after COD
-- ============================================================

CREATE TRIGGER trg_cod_after_insert
AFTER INSERT ON cod_collection
FOR EACH ROW
BEGIN
    DECLARE v_cod_amount DECIMAL(15,2);
    DECLARE v_total_collected DECIMAL(25,2);
    DECLARE v_order_status VARCHAR(20);
    DECLARE v_delivery_date DATETIME;

    -- 1. Get order information
    SELECT cod_amount, order_status
    INTO v_cod_amount, v_order_status
    FROM orders
    WHERE order_id = NEW.order_id;

    -- 2. Calculate total COD collected
    SELECT COALESCE(SUM(amount_collected), 0)
    INTO v_total_collected
    FROM cod_collection
    WHERE order_id = NEW.order_id;

    -- 3. Get successful delivery time
    SELECT MAX(delivery_end_time)
    INTO v_delivery_date
    FROM assignment
    WHERE order_id = NEW.order_id
      AND status = 'Completed';

    -- 4. Update order status when delivery and COD are complete
    IF v_cod_amount > 0
       AND v_total_collected >= v_cod_amount
       AND v_order_status = 'In Transit'
       AND v_delivery_date IS NOT NULL
    THEN
        UPDATE orders
        SET order_status = 'Delivered',
            delivery_date = v_delivery_date
        WHERE order_id = NEW.order_id
          AND order_status = 'In Transit';
    END IF;

END$$


-- ============================================================
-- TRIGGER 3: Validate payment before insertion
-- ============================================================

CREATE TRIGGER trg_payment_before_insert
BEFORE INSERT ON payment
FOR EACH ROW
BEGIN
    DECLARE v_shipping_fee DECIMAL(15,2);
    DECLARE v_total_paid DECIMAL(25,2);
    DECLARE v_order_status VARCHAR(20);
    DECLARE v_order_date DATETIME;

    -- 1. Retrieve and lock order information
    SELECT shipping_fee, order_status, order_date
    INTO v_shipping_fee, v_order_status, v_order_date
    FROM orders
    WHERE order_id = NEW.order_id
    FOR UPDATE;

    -- 2. Validate order existence
    IF v_order_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order does not exist';
    END IF;

    -- 3. Prevent payments for cancelled orders
    IF v_order_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Cannot process payment for a cancelled order';
    END IF;

    -- 4. Validate payment amount
    IF NEW.amount IS NULL OR NEW.amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Payment amount must be positive';
    END IF;

    -- 5. Validate payment date
    IF NEW.payment_date < v_order_date THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Payment date cannot precede order date';
    END IF;

    -- 6. Validate payment type
    IF NEW.payment_type IS NULL
       OR NEW.payment_type NOT IN ('Customer', 'Driver')
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid payment type';
    END IF;

    -- 7. Validate customer shipping fee payment
    IF NEW.payment_type = 'Customer' THEN

        SELECT COALESCE(SUM(amount), 0)
        INTO v_total_paid
        FROM payment
        WHERE order_id = NEW.order_id
          AND payment_type = 'Customer';

        -- Prevent excessive shipping fee payment
        IF v_total_paid + NEW.amount > v_shipping_fee THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Total customer payment exceeds shipping fee';
        END IF;

    END IF;

END$$

DELIMITER ;

-- ============================================================
-- END OF TRIGGER SCRIPT
-- ============================================================
