DELIMITER $$

CREATE PROCEDURE sp_assign_driver(
    IN p_order_id INT,
    IN p_driver_id INT,
    IN p_staff_id INT,
    IN p_assigned_date DATETIME
)
BEGIN
    DECLARE v_order_status VARCHAR(20);
    DECLARE v_order_date DATETIME;
    DECLARE v_driver_status VARCHAR(20);
    DECLARE v_time DATETIME;
    DECLARE v_active_id INT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SET v_time = COALESCE(
        p_assigned_date, CURRENT_TIMESTAMP
    );

    -- 1. Check order status
    SELECT order_status, order_date
    INTO v_order_status, v_order_date
    FROM orders
    WHERE order_id = p_order_id
    FOR UPDATE;

    IF v_order_status IS NULL
       OR v_order_status NOT IN ('Pending', 'In Transit')
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Order does not exist or cannot be assigned';
    END IF;

    IF v_time < v_order_date THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Assignment precedes order creation';
    END IF;

    -- 2. Check driver availability
    SELECT driver_status
    INTO v_driver_status
    FROM driver
    WHERE driver_id = p_driver_id
    FOR UPDATE;

    IF v_driver_status IS NULL
       OR v_driver_status <> 'Available'
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Driver is not available';
    END IF;

    -- 3. Check staff existence
    IF NOT EXISTS (
        SELECT 1 FROM staff
        WHERE staff_id = p_staff_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Staff does not exist';
    END IF;

    -- 4. Check active order assignment
    SELECT assignment_id INTO v_active_id
    FROM assignment
    WHERE order_id = p_order_id
      AND status IN ('Assigned', 'In Progress')
    LIMIT 1 FOR UPDATE;

    IF v_active_id IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Order already has an active assignment';
    END IF;

    -- 5. Check active driver assignment
    SELECT assignment_id INTO v_active_id
    FROM assignment
    WHERE driver_id = p_driver_id
      AND status IN ('Assigned', 'In Progress')
    LIMIT 1 FOR UPDATE;

    IF v_active_id IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Driver already has an active assignment';
    END IF;

    -- 6. Create assignment
    INSERT INTO assignment (
        order_id,
        driver_id,
        staff_id,
        assigned_date,
        status
    )
    VALUES (
        p_order_id,
        p_driver_id,
        p_staff_id,
        v_time,
        'Assigned'
    );

    -- 7. Update driver status
    UPDATE driver
    SET driver_status = 'Busy'
    WHERE driver_id = p_driver_id;

    -- 8. Update order status
    UPDATE orders
    SET order_status = 'In Transit'
    WHERE order_id = p_order_id;

    COMMIT;

END$$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE sp_monthly_cod_report(
    IN p_year INT,
    IN p_month INT
)
BEGIN
    DECLARE v_start DATE;
    DECLARE v_end DATE;

    -- 1. Validate input
    IF p_year IS NULL
       OR p_year NOT BETWEEN 1000 AND 9998
       OR p_month IS NULL
       OR p_month NOT BETWEEN 1 AND 12
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid year or month';
    END IF;

    -- 2. Define reporting period
    SET v_start = STR_TO_DATE(
        CONCAT(
            p_year, '-',
            LPAD(p_month, 2, '0'),
            '-01'
        ),
        '%Y-%m-%d'
    );

    SET v_end = DATE_ADD(
        v_start, INTERVAL 1 MONTH
    );

    -- 3. Generate monthly COD report
    SELECT
        p_year AS report_year,
        p_month AS report_month,

        COALESCE(
            SUM(c.amount_collected), 0
        ) AS total_cod_collected,

        COUNT(c.collection_id)
            AS total_collection_transactions,

        COUNT(DISTINCT o.order_id)
            AS total_orders,

        COALESCE(SUM(
            CASE
                WHEN c.payment_method = 'Cash'
                THEN c.amount_collected
                ELSE 0
            END
        ), 0) AS cash_collected,

        COALESCE(SUM(
            CASE
                WHEN c.payment_method = 'Transfer'
                THEN c.amount_collected
                ELSE 0
            END
        ), 0) AS transfer_collected

    FROM cod_collection c

    JOIN orders o
        ON c.order_id = o.order_id

    WHERE c.collection_date >= v_start
      AND c.collection_date < v_end;

END$$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE sp_complete_delivery(
    IN p_assignment_id INT,
    IN p_delivery_result VARCHAR(20),
    IN p_failure_reason VARCHAR(255)
)
BEGIN
    DECLARE v_order_id INT;
    DECLARE v_driver_id INT;
    DECLARE v_order_status VARCHAR(20);
    DECLARE v_driver_status VARCHAR(20);
    DECLARE v_status VARCHAR(20);
    DECLARE v_start DATETIME;
    DECLARE v_end DATETIME;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- 1. Validate delivery result
    IF p_delivery_result IS NULL
       OR p_delivery_result NOT IN ('Completed', 'Failed')
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Result must be Completed or Failed';
    END IF;

    -- 2. Require failure reason
    IF p_delivery_result = 'Failed'
       AND NULLIF(TRIM(p_failure_reason), '') IS NULL
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Failure reason is required';
    END IF;

    -- 3. Retrieve assignment information
    SELECT order_id, driver_id
    INTO v_order_id, v_driver_id
    FROM assignment
    WHERE assignment_id = p_assignment_id;

    IF v_order_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Assignment does not exist';
    END IF;

    -- 4. Lock related records
    SELECT order_status INTO v_order_status
    FROM orders
    WHERE order_id = v_order_id
    FOR UPDATE;

    SELECT driver_status INTO v_driver_status
    FROM driver
    WHERE driver_id = v_driver_id
    FOR UPDATE;

    SELECT status, delivery_start_time
    INTO v_status, v_start
    FROM assignment
    WHERE assignment_id = p_assignment_id
      AND order_id = v_order_id
      AND driver_id = v_driver_id
    FOR UPDATE;

    -- 5. Validate current status
    IF v_order_status IS NULL
       OR v_order_status <> 'In Transit'
       OR v_status IS NULL
       OR v_status <> 'In Progress'
       OR v_start IS NULL
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Delivery must be in progress';
    END IF;

    SET v_end = CURRENT_TIMESTAMP;

    IF v_end < v_start THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Delivery end precedes start';
    END IF;

    -- 6. Update assignment
    UPDATE assignment
    SET status = p_delivery_result,
        delivery_end_time = v_end,
        failure_reason =
            CASE
                WHEN p_delivery_result = 'Failed'
                THEN p_failure_reason
                ELSE NULL
            END
    WHERE assignment_id = p_assignment_id;

    -- 7. Update order if delivery succeeds
    IF p_delivery_result = 'Completed' THEN

        UPDATE orders
        SET order_status = 'Delivered',
            delivery_date = v_end
        WHERE order_id = v_order_id;

    END IF;

    -- 8. Release driver if no active assignment
    UPDATE driver
    SET driver_status = 'Available'
    WHERE driver_id = v_driver_id
      AND driver_status = 'Busy'
      AND NOT EXISTS (
          SELECT 1
          FROM assignment a
          WHERE a.driver_id = v_driver_id
            AND a.status IN ('Assigned', 'In Progress')
      );

    COMMIT;

END$$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE sp_cancel_order(
    IN p_order_id INT,
    IN p_cancel_reason VARCHAR(255)
)
BEGIN
    DECLARE v_order_status VARCHAR(20);
    DECLARE v_order_date DATETIME;
    DECLARE v_driver_id INT;
    DECLARE v_driver_status VARCHAR(20);
    DECLARE v_assignment_id INT;
    DECLARE v_count INT;
    DECLARE v_now DATETIME;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- 1. Validate cancellation reason
    IF NULLIF(TRIM(p_cancel_reason), '') IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Cancellation reason is required';
    END IF;

    -- 2. Retrieve and lock order
    SELECT order_status, order_date
    INTO v_order_status, v_order_date
    FROM orders
    WHERE order_id = p_order_id
    FOR UPDATE;

    -- 3. Validate order status
    IF v_order_status IS NULL
       OR v_order_status NOT IN ('Pending', 'In Transit')
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Order does not exist or cannot be cancelled';
    END IF;

    SET v_now = CURRENT_TIMESTAMP;

    IF v_now < v_order_date THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Cancellation precedes order creation';
    END IF;

    -- 4. Find active assignment
    SELECT
        COUNT(*),
        MAX(assignment_id),
        MAX(driver_id)
    INTO
        v_count,
        v_assignment_id,
        v_driver_id
    FROM assignment
    WHERE order_id = p_order_id
      AND status IN ('Assigned', 'In Progress');

    IF v_count > 1 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Order has multiple active assignments; resolve first';
    END IF;

    -- 5. Cancel active assignment if present
    IF v_count = 1 THEN

        SELECT driver_status INTO v_driver_status
        FROM driver
        WHERE driver_id = v_driver_id
        FOR UPDATE;

        UPDATE assignment
        SET status = 'Cancelled',
            delivery_end_time =
                CASE
                    WHEN delivery_start_time IS NOT NULL
                    THEN v_now
                    ELSE NULL
                END
        WHERE assignment_id = v_assignment_id;

        -- 6. Release driver
        UPDATE driver
        SET driver_status = 'Available'
        WHERE driver_id = v_driver_id
          AND driver_status = 'Busy'
          AND NOT EXISTS (
              SELECT 1
              FROM assignment a
              WHERE a.driver_id = v_driver_id
                AND a.status IN ('Assigned', 'In Progress')
          );

    END IF;

    -- 7. Cancel order
    UPDATE orders
    SET order_status = 'Cancelled',
        cancel_reason = p_cancel_reason,
        cancelled_at = v_now
    WHERE order_id = p_order_id;

    COMMIT;

END$$

DELIMITER ;
