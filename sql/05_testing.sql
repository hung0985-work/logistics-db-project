
-- ============================================================
-- 05_testing.sql
-- Delivery & Logistics Management System
-- MySQL 8.0.46
-- ============================================================
-- Run after database, views, procedures and triggers.
-- Run the entire file in a dedicated Workbench connection
-- with no open transaction.
-- ============================================================

USE delivery_logistics;


-- ============================================================
-- T01: SAMPLE DATA VALIDATION
-- ============================================================

SELECT
    table_name,
    actual_rows,
    minimum_rows,
    IF(actual_rows >= minimum_rows, 'PASS', 'FAIL') AS result
FROM (
    SELECT 'customer' AS table_name,
           COUNT(*) AS actual_rows,
           20 AS minimum_rows
    FROM customer

    UNION ALL SELECT 'staff', COUNT(*), 10 FROM staff
    UNION ALL SELECT 'driver', COUNT(*), 10 FROM driver
    UNION ALL SELECT 'route', COUNT(*), 15 FROM route
    UNION ALL SELECT 'orders', COUNT(*), 40 FROM orders
    UNION ALL SELECT 'order_route', COUNT(*), 1 FROM order_route
    UNION ALL SELECT 'assignment', COUNT(*), 1 FROM assignment
    UNION ALL SELECT 'cod_collection', COUNT(*), 50 FROM cod_collection
    UNION ALL SELECT 'payment', COUNT(*), 1 FROM payment
) x;

-- Order status distribution
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_status;

-- COD status distribution
SELECT
    cod_status,
    COUNT(*) AS total_orders
FROM v_order_summary
GROUP BY cod_status;


-- ============================================================
-- T02: DATA CONSISTENCY VALIDATION
-- Zero violations = PASS
-- ============================================================

SELECT
    check_name,
    violations,
    IF(violations = 0, 'PASS', 'FAIL') AS result
FROM (

    SELECT
        'COD overcollection' AS check_name,
        COUNT(*) AS violations
    FROM v_order_summary
    WHERE total_collected > cod_amount

    UNION ALL

    SELECT
        'Delivered with insufficient COD',
        COUNT(*)
    FROM v_order_summary
    WHERE order_status = 'Delivered'
      AND total_collected < cod_amount

    UNION ALL

    SELECT
        'Delivered without completed assignment',
        COUNT(*)
    FROM orders o
    WHERE o.order_status = 'Delivered'
      AND NOT EXISTS (
          SELECT 1
          FROM assignment a
          WHERE a.order_id = o.order_id
            AND a.status = 'Completed'
      )

    UNION ALL

    SELECT
        'Multiple active assignments per driver',
        COUNT(*)
    FROM (
        SELECT driver_id
        FROM assignment
        WHERE status IN ('Assigned', 'In Progress')
        GROUP BY driver_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT
        'Multiple active assignments per order',
        COUNT(*)
    FROM (
        SELECT order_id
        FROM assignment
        WHERE status IN ('Assigned', 'In Progress')
        GROUP BY order_id
        HAVING COUNT(*) > 1
    ) a

    UNION ALL

    SELECT
        'Driver status mismatch',
        COUNT(*)
    FROM driver d
    WHERE (d.driver_status = 'Busy') <>
        EXISTS (
            SELECT 1
            FROM assignment a
            WHERE a.driver_id = d.driver_id
              AND a.status IN ('Assigned', 'In Progress')
        )

    UNION ALL

    SELECT
        'Customer shipping fee overpayment',
        COUNT(*)
    FROM orders o
    JOIN (
        SELECT order_id, SUM(amount) AS paid
        FROM payment
        WHERE payment_type = 'Customer'
        GROUP BY order_id
    ) p ON p.order_id = o.order_id
    WHERE p.paid > o.shipping_fee

    UNION ALL

    SELECT
        'Cancelled order with COD/payment',
        COUNT(*)
    FROM orders o
    WHERE o.order_status = 'Cancelled'
      AND (
          EXISTS (
              SELECT 1
              FROM cod_collection c
              WHERE c.order_id = o.order_id
          )
          OR EXISTS (
              SELECT 1
              FROM payment p
              WHERE p.order_id = o.order_id
          )
      )

    UNION ALL

    -- New consistency check
    SELECT
        'Completed order with active assignment',
        COUNT(*)
    FROM orders o
    WHERE EXISTS (
        SELECT 1
        FROM assignment a
        WHERE a.order_id = o.order_id
          AND a.status = 'Completed'
    )
    AND EXISTS (
        SELECT 1
        FROM assignment a
        WHERE a.order_id = o.order_id
          AND a.status IN ('Assigned', 'In Progress')
    )

    UNION ALL

    -- New consistency check
    SELECT
        'Cancelled order with completed assignment',
        COUNT(*)
    FROM orders o
    WHERE o.order_status = 'Cancelled'
      AND EXISTS (
          SELECT 1
          FROM assignment a
          WHERE a.order_id = o.order_id
            AND a.status = 'Completed'
      )

) x;


-- ============================================================
-- T03: VIEW VALIDATION AND RECONCILIATION
-- ============================================================

SELECT *
FROM v_order_summary
ORDER BY order_id;

SELECT *
FROM v_monthly_shipping_revenue
ORDER BY year, month;

SELECT *
FROM v_driver_performance
ORDER BY driver_id;

SELECT
    'Order summary row count' AS test_name,
    IF(
        (SELECT COUNT(*) FROM v_order_summary) =
        (SELECT COUNT(*) FROM orders),
        'PASS', 'FAIL'
    ) AS result

UNION ALL

SELECT
    'Order summary COD total',
    IF(
        (SELECT COALESCE(SUM(total_collected), 0)
         FROM v_order_summary) =
        (SELECT COALESCE(SUM(amount_collected), 0)
         FROM cod_collection),
        'PASS', 'FAIL'
    )

UNION ALL

SELECT
    'Monthly shipping fees',
    IF(
        (SELECT COALESCE(SUM(total_shipping_fee), 0)
         FROM v_monthly_shipping_revenue) =
        (SELECT COALESCE(SUM(shipping_fee), 0)
         FROM orders
         WHERE order_status <> 'Cancelled'),
        'PASS', 'FAIL'
    )

UNION ALL

SELECT
    'Monthly COD total',
    IF(
        (SELECT COALESCE(SUM(total_cod_collected), 0)
         FROM v_monthly_shipping_revenue) =
        (SELECT COALESCE(SUM(amount_collected), 0)
         FROM cod_collection),
        'PASS', 'FAIL'
    )

UNION ALL

SELECT
    'Driver completed assignments',
    IF(
        (SELECT COALESCE(SUM(successful_deliveries), 0)
         FROM v_driver_performance) =
        (SELECT COUNT(*)
         FROM assignment
         WHERE status = 'Completed'),
        'PASS', 'FAIL'
    );


-- ============================================================
-- T04: MONTHLY COD REPORT VALIDATION
-- Compare both result sets manually (July 2026).
-- ============================================================

CALL sp_monthly_cod_report(2026, 7);

SELECT
    2026 AS report_year,
    7 AS report_month,
    COALESCE(SUM(amount_collected), 0)
        AS total_cod_collected,
    COUNT(*)
        AS total_collection_transactions,
    COUNT(DISTINCT order_id)
        AS total_orders,
    COALESCE(SUM(
        CASE
            WHEN payment_method = 'Cash'
            THEN amount_collected
            ELSE 0
        END
    ), 0) AS cash_collected,
    COALESCE(SUM(
        CASE
            WHEN payment_method = 'Transfer'
            THEN amount_collected
            ELSE 0
        END
    ), 0) AS transfer_collected
FROM cod_collection
WHERE collection_date >= '2026-07-01'
  AND collection_date < '2026-08-01';


-- ============================================================
-- T04-T06: AUTOMATED FUNCTIONAL TESTS
-- ============================================================
-- T04: Stored procedure functionality
-- T05: Trigger functionality
-- T06: Invalid operations and business rule validation
--
-- Procedures commit internally.
-- An outer ROLLBACK cannot undo their changes.
-- Therefore, isolated test fixtures are created and
-- explicitly deleted after testing.
-- ============================================================

DROP PROCEDURE IF EXISTS qa_logistics_run;
DROP TEMPORARY TABLE IF EXISTS qa_results;

CREATE TEMPORARY TABLE qa_results (
    test_id VARCHAR(10),
    test_name VARCHAR(150),
    result VARCHAR(10),
    detail VARCHAR(255)
);

DELIMITER $$

CREATE PROCEDURE qa_logistics_run()
BEGIN

    DECLARE d INT DEFAULT NULL;
    DECLARE o1 INT DEFAULT NULL;
    DECLARE o2 INT DEFAULT NULL;
    DECLARE o3 INT DEFAULT NULL;
    DECLARE o4 INT DEFAULT NULL;
    DECLARE o5 INT DEFAULT NULL;
    DECLARE a INT DEFAULT NULL;

    DECLARE c INT;
    DECLARE s INT;

    DECLARE failed BOOLEAN DEFAULT FALSE;
    DECLARE msg VARCHAR(255) DEFAULT '';
    DECLARE old_safe INT DEFAULT 0;


    -- ========================================================
    -- Unexpected error handler
    -- ========================================================

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN

        GET DIAGNOSTICS CONDITION 1
            msg = MESSAGE_TEXT;

        ROLLBACK;

        INSERT INTO qa_results
        VALUES (
            'ERROR',
            'Unexpected SQL error',
            'FAIL',
            msg
        );

        DELETE FROM payment
        WHERE order_id IN (o1, o2, o3, o4, o5);

        DELETE FROM cod_collection
        WHERE order_id IN (o1, o2, o3, o4, o5);

        DELETE FROM assignment
        WHERE order_id IN (o1, o2, o3, o4, o5);

        DELETE FROM orders
        WHERE order_id IN (o1, o2, o3, o4, o5);

        DELETE FROM driver
        WHERE driver_id = d;

        COMMIT;

        SET SQL_SAFE_UPDATES = old_safe;

    END;


    -- ========================================================
    -- SETUP: Create isolated test fixtures
    -- ========================================================

    SET old_safe = @@SQL_SAFE_UPDATES;
    SET SQL_SAFE_UPDATES = 0;

    SELECT MIN(customer_id) INTO c
    FROM customer;

    SELECT MIN(staff_id) INTO s
    FROM staff;

    -- Test driver
    INSERT INTO driver (
        full_name,
        phone_number,
        vehicle_number,
        license_number,
        region
    )
    VALUES (
        'QA Test Driver',
        '0900000000',
        'QA-TEST',
        CONCAT('QA-', LEFT(REPLACE(UUID(), '-', ''), 24)),
        'QA'
    );

    SET d = LAST_INSERT_ID();

    -- Order 1: COD delivery
    INSERT INTO orders (
        customer_id, staff_id,
        pickup_address, delivery_address,
        receiver_name, receiver_phone,
        shipping_fee, cod_amount
    )
    VALUES (
        c, s,
        'QA pickup', 'QA delivery',
        'QA receiver', '0900000000',
        50000, 300000
    );

    SET o1 = LAST_INSERT_ID();

    -- Order 2: Failed delivery and retry
    INSERT INTO orders (
        customer_id, staff_id,
        pickup_address, delivery_address,
        receiver_name, receiver_phone,
        shipping_fee, cod_amount
    )
    VALUES (
        c, s,
        'QA pickup', 'QA delivery',
        'QA receiver', '0900000000',
        50000, 0
    );

    SET o2 = LAST_INSERT_ID();

    -- Order 3: Valid cancellation
    INSERT INTO orders (
        customer_id, staff_id,
        pickup_address, delivery_address,
        receiver_name, receiver_phone,
        shipping_fee, cod_amount
    )
    VALUES (
        c, s,
        'QA pickup', 'QA delivery',
        'QA receiver', '0900000000',
        50000, 0
    );

    SET o3 = LAST_INSERT_ID();

    -- Order 4: Cancellation with existing COD
    INSERT INTO orders (
        customer_id, staff_id,
        pickup_address, delivery_address,
        receiver_name, receiver_phone,
        shipping_fee, cod_amount
    )
    VALUES (
        c, s,
        'QA pickup', 'QA delivery',
        'QA receiver', '0900000000',
        50000, 300000
    );

    SET o4 = LAST_INSERT_ID();

    -- Order 5: Cancellation with existing payment
    INSERT INTO orders (
        customer_id, staff_id,
        pickup_address, delivery_address,
        receiver_name, receiver_phone,
        shipping_fee, cod_amount
    )
    VALUES (
        c, s,
        'QA pickup', 'QA delivery',
        'QA receiver', '0900000000',
        50000, 0
    );

    SET o5 = LAST_INSERT_ID();

    COMMIT;


    -- ========================================================
    -- T04.1: Assign available driver
    -- ========================================================

    CALL sp_assign_driver(o1, d, s, NOW());

    SELECT MAX(assignment_id) INTO a
    FROM assignment
    WHERE order_id = o1;

    INSERT INTO qa_results
    SELECT
        'T04.1',
        'Assign available driver',
        IF(
            a IS NOT NULL
            AND (SELECT order_status
                 FROM orders
                 WHERE order_id = o1) = 'In Transit'
            AND (SELECT driver_status
                 FROM driver
                 WHERE driver_id = d) = 'Busy',
            'PASS', 'FAIL'
        ),
        'Assignment created; order In Transit; driver Busy';


    -- ========================================================
    -- T06.1: Reject busy driver
    -- ========================================================

    SET failed = FALSE;
    SET msg = '';

    BEGIN

        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            SET failed = TRUE;
            GET DIAGNOSTICS CONDITION 1 msg = MESSAGE_TEXT;
        END;

        CALL sp_assign_driver(o2, d, s, NOW());

    END;

    INSERT INTO qa_results
    SELECT
        'T06.1',
        'Reject busy driver',
        IF(
            failed
            AND NOT EXISTS (
                SELECT 1
                FROM assignment
                WHERE order_id = o2
            )
            AND (SELECT order_status
                 FROM orders
                 WHERE order_id = o2) = 'Pending',
            'PASS', 'FAIL'
        ),
        msg;


    -- Start delivery
    UPDATE assignment
    SET status = 'In Progress',
        delivery_start_time = NOW()
    WHERE assignment_id = a;


    -- ========================================================
    -- T05.1: Accept partial COD
    -- ========================================================

    INSERT INTO cod_collection (
        order_id,
        amount_collected,
        payment_method
    )
    VALUES (o1, 100000, 'Cash');

    INSERT INTO qa_results
    SELECT
        'T05.1',
        'Partial COD accepted',
        IF(
            (SELECT SUM(amount_collected)
             FROM cod_collection
             WHERE order_id = o1) = 100000
            AND (SELECT order_status
                 FROM orders
                 WHERE order_id = o1) = 'In Transit',
            'PASS', 'FAIL'
        ),
        '100000 / 300000';


    -- ========================================================
    -- T06.2: Reject excess COD
    -- ========================================================

    SET failed = FALSE;
    SET msg = '';

    BEGIN

        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            SET failed = TRUE;
            GET DIAGNOSTICS CONDITION 1 msg = MESSAGE_TEXT;
        END;

        INSERT INTO cod_collection (
            order_id,
            amount_collected,
            payment_method
        )
        VALUES (o1, 250000, 'Cash');

    END;

    INSERT INTO qa_results
    SELECT
        'T06.2',
        'Reject excess COD',
        IF(
            failed
            AND (SELECT SUM(amount_collected)
                 FROM cod_collection
                 WHERE order_id = o1) = 100000,
            'PASS', 'FAIL'
        ),
        msg;


    -- ========================================================
    -- T04.2: Complete delivery before full COD
    -- ========================================================

    CALL sp_complete_delivery(a, 'Completed', NULL);

    INSERT INTO qa_results
    SELECT
        'T04.2',
        'Complete delivery before full COD',
        IF(
            (SELECT status
             FROM assignment
             WHERE assignment_id = a) = 'Completed'
            AND (SELECT order_status
                 FROM orders
                 WHERE order_id = o1) = 'In Transit'
            AND (SELECT driver_status
                 FROM driver
                 WHERE driver_id = d) = 'Available',
            'PASS', 'FAIL'
        ),
        'Wait for remaining COD; driver released';


    -- ========================================================
    -- T06.6: NEW TEST
    -- Reject reassignment after successful delivery
    -- Order remains In Transit because COD is incomplete.
    -- ========================================================

    SET failed = FALSE;
    SET msg = '';

    BEGIN

        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            SET failed = TRUE;
            GET DIAGNOSTICS CONDITION 1 msg = MESSAGE_TEXT;
        END;

        CALL sp_assign_driver(o1, d, s, NOW());

    END;

    INSERT INTO qa_results
    SELECT
        'T06.6',
        'Reject reassignment after successful delivery',
        IF(
            failed
            AND msg =
                'Order has already been successfully delivered'
            AND (SELECT COUNT(*)
                 FROM assignment
                 WHERE order_id = o1) = 1
            AND (SELECT status
                 FROM assignment
                 WHERE assignment_id = a) = 'Completed'
            AND (SELECT order_status
                 FROM orders
                 WHERE order_id = o1) = 'In Transit'
            AND (SELECT driver_status
                 FROM driver
                 WHERE driver_id = d) = 'Available',
            'PASS', 'FAIL'
        ),
        msg;


    -- ========================================================
    -- T06.7: NEW TEST
    -- Reject cancellation after successful delivery
    -- ========================================================

    SET failed = FALSE;
    SET msg = '';

    BEGIN

        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            SET failed = TRUE;
            GET DIAGNOSTICS CONDITION 1 msg = MESSAGE_TEXT;
        END;

        CALL sp_cancel_order(
            o1,
            'QA invalid cancellation after delivery'
        );

    END;

    INSERT INTO qa_results
    SELECT
        'T06.7',
        'Reject cancellation after successful delivery',
        IF(
            failed
            AND msg =
                'Cannot cancel a successfully delivered order'
            AND (SELECT order_status
                 FROM orders
                 WHERE order_id = o1) = 'In Transit'
            AND (SELECT status
                 FROM assignment
                 WHERE assignment_id = a) = 'Completed'
            AND (SELECT cancelled_at
                 FROM orders
                 WHERE order_id = o1) IS NULL,
            'PASS', 'FAIL'
        ),
        msg;


    -- ========================================================
    -- T05.2: Full COD after completed delivery
    -- ========================================================

    INSERT INTO cod_collection (
        order_id,
        amount_collected,
        payment_method
    )
    VALUES (o1, 200000, 'Transfer');

    INSERT INTO qa_results
    SELECT
        'T05.2',
        'Full COD after completed delivery',
        IF(
            (SELECT order_status
             FROM orders
             WHERE order_id = o1) = 'Delivered'
            AND (SELECT delivery_date
                 FROM orders
                 WHERE order_id = o1) IS NOT NULL
            AND (SELECT SUM(amount_collected)
                 FROM cod_collection
                 WHERE order_id = o1) = 300000,
            'PASS', 'FAIL'
        ),
        'AFTER INSERT changes order to Delivered';


    -- ========================================================
    -- T05.3: Accept full shipping fee payment
    -- ========================================================

    INSERT INTO payment (
        order_id, amount, payment_type, payment_method
    )
    VALUES (o1, 20000, 'Customer', 'Cash');

    INSERT INTO payment (
        order_id, amount, payment_type, payment_method
    )
    VALUES (o1, 30000, 'Customer', 'Transfer');

    INSERT INTO qa_results
    SELECT
        'T05.3',
        'Full shipping fee payment accepted',
        IF(
            (SELECT SUM(amount)
             FROM payment
             WHERE order_id = o1
               AND payment_type = 'Customer') = 50000,
            'PASS', 'FAIL'
        ),
        '20000 + 30000 = 50000';


    -- ========================================================
    -- T06.3: Reject shipping fee overpayment
    -- ========================================================

    SET failed = FALSE;
    SET msg = '';

    BEGIN

        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            SET failed = TRUE;
            GET DIAGNOSTICS CONDITION 1 msg = MESSAGE_TEXT;
        END;

        INSERT INTO payment (
            order_id, amount, payment_type, payment_method
        )
        VALUES (o1, 1, 'Customer', 'Cash');

    END;

    INSERT INTO qa_results
    SELECT
        'T06.3',
        'Reject shipping fee overpayment',
        IF(
            failed
            AND (SELECT SUM(amount)
                 FROM payment
                 WHERE order_id = o1
                   AND payment_type = 'Customer') = 50000,
            'PASS', 'FAIL'
        ),
        msg;


    -- ========================================================
    -- T04.3: Failed delivery releases driver
    -- ========================================================

    CALL sp_assign_driver(o2, d, s, NOW());

    SELECT MAX(assignment_id) INTO a
    FROM assignment
    WHERE order_id = o2;

    UPDATE assignment
    SET status = 'In Progress',
        delivery_start_time = NOW()
    WHERE assignment_id = a;

    CALL sp_complete_delivery(
        a,
        'Failed',
        'QA receiver unavailable'
    );

    INSERT INTO qa_results
    SELECT
        'T04.3',
        'Failed delivery releases driver',
        IF(
            (SELECT status
             FROM assignment
             WHERE assignment_id = a) = 'Failed'
            AND (SELECT failure_reason
                 FROM assignment
                 WHERE assignment_id = a) =
                     'QA receiver unavailable'
            AND (SELECT driver_status
                 FROM driver
                 WHERE driver_id = d) = 'Available'
            AND (SELECT order_status
                 FROM orders
                 WHERE order_id = o2) = 'In Transit',
            'PASS', 'FAIL'
        ),
        'Failed order remains In Transit for retry';


    -- ========================================================
    -- T04.4: Retry and complete non-COD order
    -- ========================================================

    CALL sp_assign_driver(o2, d, s, NOW());

    SELECT MAX(assignment_id) INTO a
    FROM assignment
    WHERE order_id = o2;

    UPDATE assignment
    SET status = 'In Progress',
        delivery_start_time = NOW()
    WHERE assignment_id = a;

    CALL sp_complete_delivery(a, 'Completed', NULL);

    INSERT INTO qa_results
    SELECT
        'T04.4',
        'Retry and complete non-COD order',
        IF(
            (SELECT order_status
             FROM orders
             WHERE order_id = o2) = 'Delivered'
            AND (SELECT driver_status
                 FROM driver
                 WHERE driver_id = d) = 'Available',
            'PASS', 'FAIL'
        ),
        'No COD required';


    -- ========================================================
    -- T04.5: Cancel assigned order
    -- ========================================================

    CALL sp_assign_driver(o3, d, s, NOW());

    SELECT MAX(assignment_id) INTO a
    FROM assignment
    WHERE order_id = o3;

    CALL sp_cancel_order(o3, 'QA cancellation');

    INSERT INTO qa_results
    SELECT
        'T04.5',
        'Cancel assigned order',
        IF(
            (SELECT order_status
             FROM orders
             WHERE order_id = o3) = 'Cancelled'
            AND (SELECT status
                 FROM assignment
                 WHERE assignment_id = a) = 'Cancelled'
            AND (SELECT driver_status
                 FROM driver
                 WHERE driver_id = d) = 'Available',
            'PASS', 'FAIL'
        ),
        'Order and assignment cancelled; driver released';


    -- ========================================================
    -- T06.4: Reject payment on cancelled order
    -- ========================================================

    SET failed = FALSE;
    SET msg = '';

    BEGIN

        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            SET failed = TRUE;
            GET DIAGNOSTICS CONDITION 1 msg = MESSAGE_TEXT;
        END;

        INSERT INTO payment (
            order_id, amount, payment_type, payment_method
        )
        VALUES (o3, 1000, 'Customer', 'Cash');

    END;

    INSERT INTO qa_results
    SELECT
        'T06.4',
        'Reject payment on cancelled order',
        IF(
            failed
            AND NOT EXISTS (
                SELECT 1
                FROM payment
                WHERE order_id = o3
            ),
            'PASS', 'FAIL'
        ),
        msg;


    -- ========================================================
    -- T06.5: Reject invalid reporting month
    -- ========================================================

    SET failed = FALSE;
    SET msg = '';

    BEGIN

        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            SET failed = TRUE;
            GET DIAGNOSTICS CONDITION 1 msg = MESSAGE_TEXT;
        END;

        CALL sp_monthly_cod_report(2026, 13);

    END;

    INSERT INTO qa_results
    VALUES (
        'T06.5',
        'Reject invalid reporting month',
        IF(failed, 'PASS', 'FAIL'),
        msg
    );


    -- ========================================================
    -- T06.8: NEW TEST
    -- Reject cancellation with existing COD collection
    -- No completed assignment and no payment.
    -- ========================================================

    CALL sp_assign_driver(o4, d, s, NOW());

    SELECT MAX(assignment_id) INTO a
    FROM assignment
    WHERE order_id = o4;

    UPDATE assignment
    SET status = 'In Progress',
        delivery_start_time = NOW()
    WHERE assignment_id = a;

    INSERT INTO cod_collection (
        order_id,
        amount_collected,
        payment_method
    )
    VALUES (o4, 100000, 'Cash');

    SET failed = FALSE;
    SET msg = '';

    BEGIN

        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            SET failed = TRUE;
            GET DIAGNOSTICS CONDITION 1 msg = MESSAGE_TEXT;
        END;

        CALL sp_cancel_order(
            o4,
            'QA invalid cancellation with COD'
        );

    END;

    INSERT INTO qa_results
    SELECT
        'T06.8',
        'Reject cancellation with existing COD',
        IF(
            failed
            AND msg =
                'Cannot cancel an order with existing financial transactions'
            AND (SELECT order_status
                 FROM orders
                 WHERE order_id = o4) = 'In Transit'
            AND (SELECT status
                 FROM assignment
                 WHERE assignment_id = a) = 'In Progress'
            AND (SELECT driver_status
                 FROM driver
                 WHERE driver_id = d) = 'Busy'
            AND (SELECT SUM(amount_collected)
                 FROM cod_collection
                 WHERE order_id = o4) = 100000
            AND NOT EXISTS (
                SELECT 1
                FROM payment
                WHERE order_id = o4
            ),
            'PASS', 'FAIL'
        ),
        msg;


    -- ========================================================
    -- T06.9: NEW TEST
    -- Reject cancellation with existing customer payment
    -- Pending order with no COD and no assignment.
    -- ========================================================

    INSERT INTO payment (
        order_id,
        amount,
        payment_type,
        payment_method
    )
    VALUES (o5, 50000, 'Customer', 'Transfer');

    SET failed = FALSE;
    SET msg = '';

    BEGIN

        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            SET failed = TRUE;
            GET DIAGNOSTICS CONDITION 1 msg = MESSAGE_TEXT;
        END;

        CALL sp_cancel_order(
            o5,
            'QA invalid cancellation with payment'
        );

    END;

    INSERT INTO qa_results
    SELECT
        'T06.9',
        'Reject cancellation with existing payment',
        IF(
            failed
            AND msg =
                'Cannot cancel an order with existing financial transactions'
            AND (SELECT order_status
                 FROM orders
                 WHERE order_id = o5) = 'Pending'
            AND (SELECT cancelled_at
                 FROM orders
                 WHERE order_id = o5) IS NULL
            AND (SELECT SUM(amount)
                 FROM payment
                 WHERE order_id = o5
                   AND payment_type = 'Customer') = 50000
            AND NOT EXISTS (
                SELECT 1
                FROM cod_collection
                WHERE order_id = o5
            )
            AND NOT EXISTS (
                SELECT 1
                FROM assignment
                WHERE order_id = o5
            ),
            'PASS', 'FAIL'
        ),
        msg;


    -- ========================================================
    -- CLEANUP: Remove all test fixtures
    -- ========================================================

    DELETE FROM payment
    WHERE order_id IN (o1, o2, o3, o4, o5);

    DELETE FROM cod_collection
    WHERE order_id IN (o1, o2, o3, o4, o5);

    DELETE FROM assignment
    WHERE order_id IN (o1, o2, o3, o4, o5);

    DELETE FROM orders
    WHERE order_id IN (o1, o2, o3, o4, o5);

    DELETE FROM driver
    WHERE driver_id = d;

    COMMIT;

    SET SQL_SAFE_UPDATES = old_safe;

    INSERT INTO qa_results
    SELECT
        'CLEANUP',
        'Remove test fixtures',
        IF(
            NOT EXISTS (
                SELECT 1
                FROM orders
                WHERE order_id IN (o1, o2, o3, o4, o5)
            )
            AND NOT EXISTS (
                SELECT 1
                FROM driver
                WHERE driver_id = d
            )
            AND NOT EXISTS (
                SELECT 1
                FROM assignment
                WHERE order_id IN (o1, o2, o3, o4, o5)
            )
            AND NOT EXISTS (
                SELECT 1
                FROM cod_collection
                WHERE order_id IN (o1, o2, o3, o4, o5)
            )
            AND NOT EXISTS (
                SELECT 1
                FROM payment
                WHERE order_id IN (o1, o2, o3, o4, o5)
            ),
            'PASS', 'FAIL'
        ),
        'Seed rows preserved; auto-increment IDs may advance';

END$$

DELIMITER ;


-- ============================================================
-- EXECUTE TESTS
-- ============================================================

CALL qa_logistics_run();


-- ============================================================
-- DETAILED TEST RESULTS
-- ============================================================

SELECT *
FROM qa_results
ORDER BY
    CASE
        WHEN test_id = 'ERROR' THEN 1
        WHEN test_id = 'CLEANUP' THEN 3
        ELSE 2
    END,
    test_id;


-- ============================================================
-- TEST SUMMARY
-- ============================================================

SELECT
    result,
    COUNT(*) AS tests
FROM qa_results
GROUP BY result;

SELECT
    COUNT(*) AS total_tests,
    COALESCE(SUM(result = 'PASS'), 0) AS passed_tests,
    COALESCE(SUM(result = 'FAIL'), 0) AS failed_tests,
    ROUND(
        100.0 * SUM(result = 'PASS') /
        NULLIF(COUNT(*), 0),
        2
    ) AS pass_rate,
    IF(
        COUNT(*) = 18
        AND SUM(result = 'PASS') = 18,
        'ALL TESTS PASSED',
        'TEST SUITE FAILED'
    ) AS overall_result
FROM qa_results;


-- ============================================================
-- REMOVE TESTING OBJECTS
-- ============================================================

DROP PROCEDURE qa_logistics_run;
DROP TEMPORARY TABLE qa_results;


-- ============================================================
-- VERIFY SAMPLE DATA AFTER CLEANUP
-- ============================================================

SELECT 'customer' AS table_name, COUNT(*) AS total_rows
FROM customer

UNION ALL SELECT 'staff', COUNT(*) FROM staff
UNION ALL SELECT 'driver', COUNT(*) FROM driver
UNION ALL SELECT 'route', COUNT(*) FROM route
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_route', COUNT(*) FROM order_route
UNION ALL SELECT 'assignment', COUNT(*) FROM assignment
UNION ALL SELECT 'cod_collection', COUNT(*) FROM cod_collection
UNION ALL SELECT 'payment', COUNT(*) FROM payment;


-- ============================================================
-- END OF TESTING SCRIPT
-- ============================================================
