-- =============================================================
-- 02_views.sql  |  Delivery & Logistics Management System
-- Views: v_order_summary, v_monthly_shipping_revenue, v_driver_performance
-- Run after 01_database.sql and 02_sample_data.sql
-- Note: one-to-many tables (cod_collection, assignment, order_route) are
-- pre-aggregated in derived tables before joining, so totals are not
-- multiplied by join fan-out.
-- =============================================================
USE delivery_logistics;

-- -------------------------------------------------------------
-- 1. v_order_summary
-- One row per order: customer, creating staff, current driver,
--    route path, fees, COD collected / remaining and COD status.
-- "Current driver" = most recent assignment of the order.
-- -------------------------------------------------------------
DROP VIEW IF EXISTS v_order_summary;
CREATE VIEW v_order_summary AS
SELECT
    o.order_id                                   AS order_id,
    o.order_date                                 AS order_date,
    c.full_name                                  AS customer_name,/Run after 01
    c.business_name                              AS business_name,
    s.full_name                                  AS created_by_staff,
    d.full_name                                  AS driver_name,
    la.status                                    AS assignment_status,
    o.order_status                               AS order_status,
    rp.route_path                                AS route_path,
    COALESCE(rp.total_distance_km, 0)            AS total_distance_km,
    o.shipping_fee                               AS shipping_fee,
    o.cod_amount                                 AS cod_amount,
    COALESCE(cc.total_collected, 0)              AS total_collected,
    o.cod_amount - COALESCE(cc.total_collected, 0) AS cod_remaining,
    CASE
        WHEN o.cod_amount = 0                              THEN 'No COD'
        WHEN COALESCE(cc.total_collected, 0) = 0           THEN 'Not Collected'
        WHEN cc.total_collected < o.cod_amount             THEN 'Partial'
        ELSE 'Fully Collected'
    END                                          AS cod_status,
    o.delivery_date                              AS delivery_date
FROM orders o
JOIN customer c ON c.customer_id = o.customer_id
JOIN staff    s ON s.staff_id    = o.staff_id
LEFT JOIN (                                   -- total COD per order
    SELECT order_id, SUM(amount_collected) AS total_collected
    FROM cod_collection
    GROUP BY order_id
) cc ON cc.order_id = o.order_id
LEFT JOIN (                                   -- latest assignment per order
    SELECT order_id, driver_id, status,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY assigned_date DESC, assignment_id DESC) AS rn
    FROM assignment
) la ON la.order_id = o.order_id AND la.rn = 1
LEFT JOIN driver d ON d.driver_id = la.driver_id
LEFT JOIN (                                   -- ordered route legs per order
    SELECT orr.order_id,
           GROUP_CONCAT(r.route_name ORDER BY orr.route_sequence SEPARATOR ' -> ') AS route_path,
           SUM(r.distance_km) AS total_distance_km
    FROM order_route orr
    JOIN route r ON r.route_id = orr.route_id
    GROUP BY orr.order_id
) rp ON rp.order_id = o.order_id;


-- -------------------------------------------------------------
-- 2. v_monthly_shipping_revenue
-- Per month: order volume, shipping fee revenue (by order_date,
--    cancelled orders excluded) and COD actually collected
--    (by collection_date). A month appears if it has either.
-- -------------------------------------------------------------
DROP VIEW IF EXISTS v_monthly_shipping_revenue;
CREATE VIEW v_monthly_shipping_revenue AS
SELECT
    m.yr                                        AS year,
    m.mon                                       AS month,
    COALESCE(ord.total_orders, 0)               AS total_orders,
    COALESCE(ord.delivered_orders, 0)           AS delivered_orders,
    COALESCE(ord.cancelled_orders, 0)           AS cancelled_orders,
    COALESCE(ord.total_shipping_fee, 0)         AS total_shipping_fee,
    COALESCE(ord.total_cod_expected, 0)         AS total_cod_expected,
    COALESCE(cod.total_cod_collected, 0)        AS total_cod_collected,
    COALESCE(cod.collection_count, 0)           AS collection_count
FROM (
    SELECT YEAR(order_date) AS yr, MONTH(order_date) AS mon FROM orders
    UNION
    SELECT YEAR(collection_date), MONTH(collection_date) FROM cod_collection
) m
LEFT JOIN (
    SELECT YEAR(order_date)  AS yr,
           MONTH(order_date) AS mon,
           COUNT(*)                                                        AS total_orders,
           SUM(order_status = 'Delivered')                                 AS delivered_orders,
           SUM(order_status = 'Cancelled')                                 AS cancelled_orders,
           SUM(CASE WHEN order_status <> 'Cancelled' THEN shipping_fee ELSE 0 END) AS total_shipping_fee,
           SUM(CASE WHEN order_status <> 'Cancelled' THEN cod_amount   ELSE 0 END) AS total_cod_expected
    FROM orders
    GROUP BY YEAR(order_date), MONTH(order_date)
) ord ON ord.yr = m.yr AND ord.mon = m.mon
LEFT JOIN (
    SELECT YEAR(collection_date)  AS yr,
           MONTH(collection_date) AS mon,
           SUM(amount_collected)  AS total_cod_collected,
           COUNT(*)               AS collection_count
    FROM cod_collection
    GROUP BY YEAR(collection_date), MONTH(collection_date)
) cod ON cod.yr = m.yr AND cod.mon = m.mon;


-- -------------------------------------------------------------
-- 3. v_driver_performance
-- Per driver (including drivers with no assignment yet):
--    distinct orders handled, completed / failed / active
--    assignments, success rate and average delivery time.
-- Success rate = completed / (completed + failed), finished jobs only.
-- -------------------------------------------------------------
DROP VIEW IF EXISTS v_driver_performance;
CREATE VIEW v_driver_performance AS
SELECT
    d.driver_id                                           AS driver_id,
    d.full_name                                           AS driver_name,
    d.region                                              AS region,
    d.driver_status                                       AS driver_status,
    COUNT(DISTINCT a.order_id)                            AS total_orders,
    COALESCE(SUM(a.status = 'Completed'), 0)              AS successful_deliveries,
    COALESCE(SUM(a.status = 'Failed'), 0)                 AS failed_deliveries,
    COALESCE(SUM(a.status IN ('Assigned','In Progress')), 0) AS active_assignments,
    ROUND(100 * SUM(a.status = 'Completed')
          / NULLIF(SUM(a.status IN ('Completed','Failed')), 0), 2) AS success_rate_pct,
    ROUND(AVG(CASE WHEN a.status = 'Completed'
                   THEN TIMESTAMPDIFF(MINUTE, a.delivery_start_time, a.delivery_end_time)
              END), 1)                                    AS avg_delivery_minutes
FROM driver d
LEFT JOIN assignment a ON a.driver_id = d.driver_id
GROUP BY d.driver_id, d.full_name, d.region, d.driver_status;


-- ---------- Quick checks ----------
-- SELECT * FROM v_order_summary ORDER BY order_id;
-- SELECT * FROM v_monthly_shipping_revenue ORDER BY year, month;
-- SELECT * FROM v_driver_performance ORDER BY successful_deliveries DESC;
-- views
