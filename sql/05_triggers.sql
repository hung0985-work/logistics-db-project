-- ============================================================
-- 05_triggers.sql
-- Delivery & Logistics Management System
-- ============================================================

USE delivery_logistics;

DROP TRIGGER IF EXISTS trg_cod_before_insert;
DROP TRIGGER IF EXISTS trg_payment_before_insert;
DROP TRIGGER IF EXISTS trg_cod_after_insert;

DELIMITER $$

CREATE TRIGGER trg_cod_after_insert
AFTER INSERT ON cod_collection
FOR EACH ROW
BEGIN
    DECLARE v_cod_amount DECIMAL(15,2);
    DECLARE v_total_collected DECIMAL(25,2);

    -- 1. Retrieve the required COD amount
    SELECT cod_amount
    INTO v_cod_amount
    FROM orders
    WHERE order_id = NEW.order_id;

    -- 2. Recalculate total COD collected
    SELECT COALESCE(SUM(amount_collected), 0)
    INTO v_total_collected
    FROM cod_collection
    WHERE order_id = NEW.order_id;

    -- 3. Update order status when COD is fully collected
    IF v_cod_amount > 0
       AND v_total_collected >= v_cod_amount
    THEN
        UPDATE orders
        SET order_status = 'Delivered',
            delivery_date = NEW.collection_date
        WHERE order_id = NEW.order_id
          AND order_status = 'In Transit';
    END IF;

END$$

DELIMITER ;
