-- =============================================================
-- DELIVERY & LOGISTICS MANAGEMENT SYSTEM - FULL DATABASE SCRIPT
-- Schema + sample data + views + procedures + triggers
-- Built from sql/01_database.sql .. 04_triggers.sql
-- Run on MySQL 8.0.16+ (Workbench: Ctrl+Shift+Enter, or mysql -u root -p < full_database.sql)
-- =============================================================
DROP DATABASE IF EXISTS delivery_logistics;


-- >>>>>>>>>>>>>>>>>>>> 01_database.sql <<<<<<<<<<<<<<<<<<<<
-- Delivery & Logistics Management System | Database C
-- MySQL 8.0.16+ (enforced CHECK constraints)
CREATE DATABASE IF NOT EXISTS delivery_logistics
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE delivery_logistics;

-- 1. CUSTOMER
CREATE TABLE customer (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone_number VARCHAR(15) NOT NULL,
    email VARCHAR(100),
    address VARCHAR(255) NOT NULL,
    business_name VARCHAR(150),
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. STAFF
CREATE TABLE staff (
    staff_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    role VARCHAR(50) NOT NULL,
    phone VARCHAR(15) NOT NULL,
    email VARCHAR(100),
    UNIQUE KEY uq_staff_email (email)
) ENGINE=InnoDB;

-- 3. DRIVER
CREATE TABLE driver (
    driver_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone_number VARCHAR(15) NOT NULL,
    vehicle_number VARCHAR(20) NOT NULL,
    license_number VARCHAR(30) NOT NULL,
    region VARCHAR(100) NOT NULL,
    driver_status ENUM('Available','Busy','Offline') NOT NULL DEFAULT 'Available',
    UNIQUE KEY uq_driver_license (license_number)
) ENGINE=InnoDB;

-- 4. ROUTE (estimated_time in minutes)
CREATE TABLE route (
    route_id INT AUTO_INCREMENT PRIMARY KEY,
    route_name VARCHAR(100) NOT NULL,
    origin VARCHAR(255) NOT NULL,
    destination VARCHAR(255) NOT NULL,
    distance_km DECIMAL(10,2) NOT NULL,
    estimated_time INT NOT NULL,
    CONSTRAINT chk_route_distance CHECK (distance_km > 0),
    CONSTRAINT chk_route_time CHECK (estimated_time > 0)
) ENGINE=InnoDB;

-- 5. ORDERS
CREATE TABLE orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    staff_id INT NOT NULL,
    pickup_address VARCHAR(255) NOT NULL,
    delivery_address VARCHAR(255) NOT NULL,
    receiver_name VARCHAR(100) NOT NULL,
    receiver_phone VARCHAR(15) NOT NULL,
    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    delivery_date DATETIME,
    shipping_fee DECIMAL(15,2) NOT NULL,
    cod_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
    order_status ENUM('Pending','In Transit','Delivered','Cancelled') NOT NULL DEFAULT 'Pending',
    cancel_reason VARCHAR(255),
    cancelled_at DATETIME,
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customer(customer_id) ON DELETE RESTRICT,
    CONSTRAINT fk_orders_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id) ON DELETE RESTRICT,
    CONSTRAINT chk_orders_fee CHECK (shipping_fee >= 0),
    CONSTRAINT chk_orders_cod CHECK (cod_amount >= 0),
    CONSTRAINT chk_orders_delivery_date CHECK (delivery_date IS NULL OR delivery_date >= order_date),
    CONSTRAINT chk_orders_cancel_date CHECK (cancelled_at IS NULL OR cancelled_at >= order_date),
    CONSTRAINT chk_orders_delivered CHECK ((order_status = 'Delivered' AND delivery_date IS NOT NULL) OR (order_status <> 'Delivered' AND delivery_date IS NULL)),
    CONSTRAINT chk_orders_cancelled CHECK ((order_status = 'Cancelled' AND cancelled_at IS NOT NULL AND cancel_reason IS NOT NULL) OR (order_status <> 'Cancelled' AND cancelled_at IS NULL AND cancel_reason IS NULL)),
    INDEX idx_orders_date_status (order_date, order_status)
) ENGINE=InnoDB;

-- 6. ORDER_ROUTE
CREATE TABLE order_route (
    order_id INT NOT NULL,
    route_id INT NOT NULL,
    route_sequence INT NOT NULL,
    PRIMARY KEY (order_id, route_id),
    UNIQUE KEY uq_order_route_sequence (order_id, route_sequence),
    CONSTRAINT fk_order_route_order FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE RESTRICT,
    CONSTRAINT fk_order_route_route FOREIGN KEY (route_id) REFERENCES route(route_id) ON DELETE RESTRICT,
    CONSTRAINT chk_route_sequence CHECK (route_sequence > 0)
) ENGINE=InnoDB;

-- 7. ASSIGNMENT
CREATE TABLE assignment (
    assignment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    driver_id INT NOT NULL,
    staff_id INT NOT NULL,
    assigned_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    delivery_start_time DATETIME,
    delivery_end_time DATETIME,
    status ENUM('Assigned','In Progress','Completed','Failed','Cancelled') NOT NULL DEFAULT 'Assigned',
    failure_reason VARCHAR(255),
    CONSTRAINT fk_assignment_order FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE RESTRICT,
    CONSTRAINT fk_assignment_driver FOREIGN KEY (driver_id) REFERENCES driver(driver_id) ON DELETE RESTRICT,
    CONSTRAINT fk_assignment_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id) ON DELETE RESTRICT,
    CONSTRAINT chk_assignment_start CHECK (delivery_start_time IS NULL OR delivery_start_time >= assigned_date),
    CONSTRAINT chk_assignment_end CHECK (delivery_end_time IS NULL OR (delivery_start_time IS NOT NULL AND delivery_end_time >= delivery_start_time)),
    CONSTRAINT chk_assignment_completed CHECK (status <> 'Completed' OR delivery_end_time IS NOT NULL),
    CONSTRAINT chk_assignment_progress CHECK (status <> 'In Progress' OR delivery_start_time IS NOT NULL),
    CONSTRAINT chk_assignment_failed CHECK (status <> 'Failed' OR failure_reason IS NOT NULL),
    INDEX idx_assignment_order_status (order_id, status),
    INDEX idx_assignment_driver_status (driver_id, status)
) ENGINE=InnoDB;

-- 8. COD_COLLECTION
CREATE TABLE cod_collection (
    collection_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    collection_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    amount_collected DECIMAL(15,2) NOT NULL,
    payment_method ENUM('Cash','Transfer') NOT NULL,
    remarks VARCHAR(255),
    CONSTRAINT fk_cod_order FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE RESTRICT,
    CONSTRAINT chk_cod_amount CHECK (amount_collected > 0),
    INDEX idx_cod_date (collection_date)
) ENGINE=InnoDB;

-- 9. PAYMENT
CREATE TABLE payment (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    amount DECIMAL(15,2) NOT NULL,
    payment_type ENUM('Customer','Driver') NOT NULL,
    payment_method ENUM('Cash','Transfer') NOT NULL,
    notes VARCHAR(255),
    CONSTRAINT fk_payment_order FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE RESTRICT,
    CONSTRAINT chk_payment_amount CHECK (amount > 0),
    INDEX idx_payment_date (payment_date),
    INDEX idx_payment_order_type (order_id, payment_type)
) ENGINE=InnoDB;

SHOW TABLES;

-- =============================================================
-- 02_sample_data.sql | Delivery & Logistics Management System
-- MySQL 8.0.46 | Deterministic synthetic historical data
-- Run AFTER 01_schema.sql and BEFORE 04_triggers.sql on a fresh DB.
-- WARNING: This seed replaces ALL data in the nine project tables.
-- On an existing DB with triggers installed, run the optional reset
-- instructions below, then reinstall triggers using 04_triggers.sql.
-- Payment convention: Customer = shipping fee; Driver = COD remittance.
-- =============================================================
USE delivery_logistics;
SET NAMES utf8mb4;

-- OPTIONAL: if triggers are already installed, execute these three
-- statements separately before running this file, then run 04_triggers.sql:
-- DROP TRIGGER IF EXISTS trg_cod_after_insert;
-- DROP TRIGGER IF EXISTS trg_cod_before_insert;
-- DROP TRIGGER IF EXISTS trg_payment_before_insert;

-- Reset all tables and AUTO_INCREMENT values for deterministic IDs.
SET @previous_fk_checks = @@FOREIGN_KEY_CHECKS;
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE payment;
TRUNCATE TABLE cod_collection;
TRUNCATE TABLE assignment;
TRUNCATE TABLE order_route;
TRUNCATE TABLE orders;
TRUNCATE TABLE route;
TRUNCATE TABLE driver;
TRUNCATE TABLE staff;
TRUNCATE TABLE customer;
SET FOREIGN_KEY_CHECKS = @previous_fk_checks;

START TRANSACTION;

-- 1. CUSTOMER (20 records)
INSERT INTO customer (
    customer_id, full_name, phone_number, email, address, business_name, created_at
) VALUES
    (1, 'Nguyễn Văn An', '0901234501', 'customer01@example.com', '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', 'Shop An', '2026-06-01 08:00:00'),
    (2, 'Trần Thị Bình', '0901234502', 'customer02@example.com', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Shop Bình', '2026-06-02 08:00:00'),
    (3, 'Lê Hoàng Cường', '0901234503', 'customer03@example.com', '25 Huỳnh Tấn Phát, Q.7, TP.HCM', NULL, '2026-06-03 08:00:00'),
    (4, 'Phạm Thu Dung', '0901234504', 'customer04@example.com', '88 Lý Thường Kiệt, Q.10, TP.HCM', 'Shop Dung', '2026-06-04 08:00:00'),
    (5, 'Hoàng Minh Đức', '0901234505', 'customer05@example.com', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Shop Đức', '2026-06-05 08:00:00'),
    (6, 'Võ Ngọc Hà', '0901234506', 'customer06@example.com', '8 Phan Xích Long, Phú Nhuận, TP.HCM', NULL, '2026-06-06 08:00:00'),
    (7, 'Đặng Quốc Huy', '0901234507', 'customer07@example.com', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Shop Huy', '2026-06-07 08:00:00'),
    (8, 'Bùi Thanh Lan', '0901234508', 'customer08@example.com', '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', 'Shop Lan', '2026-06-08 08:00:00'),
    (9, 'Phan Minh Long', '0901234509', 'customer09@example.com', '45 Nguyễn Trãi, Q.5, TP.HCM', NULL, '2026-06-09 08:00:00'),
    (10, 'Đỗ Thị Mai', '0901234510', 'customer10@example.com', '25 Huỳnh Tấn Phát, Q.7, TP.HCM', 'Shop Mai', '2026-06-10 08:00:00'),
    (11, 'Ngô Văn Nam', '0901234511', 'customer11@example.com', '88 Lý Thường Kiệt, Q.10, TP.HCM', 'Shop Nam', '2026-06-11 08:00:00'),
    (12, 'Hồ Ngọc Oanh', '0901234512', 'customer12@example.com', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', NULL, '2026-06-12 08:00:00'),
    (13, 'Dương Minh Phúc', '0901234513', 'customer13@example.com', '8 Phan Xích Long, Phú Nhuận, TP.HCM', 'Shop Phúc', '2026-06-13 08:00:00'),
    (14, 'Vũ Thị Quỳnh', '0901234514', 'customer14@example.com', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Shop Quỳnh', '2026-06-14 08:00:00'),
    (15, 'Trịnh Văn Sơn', '0901234515', 'customer15@example.com', '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', NULL, '2026-06-15 08:00:00'),
    (16, 'Nguyễn Thu Trang', '0901234516', 'customer16@example.com', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Shop Trang', '2026-06-16 08:00:00'),
    (17, 'Lê Minh Tuấn', '0901234517', 'customer17@example.com', '25 Huỳnh Tấn Phát, Q.7, TP.HCM', 'Shop Tuấn', '2026-06-17 08:00:00'),
    (18, 'Trần Hải Uyên', '0901234518', 'customer18@example.com', '88 Lý Thường Kiệt, Q.10, TP.HCM', NULL, '2026-06-18 08:00:00'),
    (19, 'Kiều Văn Vinh', '0901234519', 'customer19@example.com', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Shop Vinh', '2026-06-19 08:00:00'),
    (20, 'Lâm Thị Yến', '0901234520', 'customer20@example.com', '8 Phan Xích Long, Phú Nhuận, TP.HCM', 'Shop Yến', '2026-06-20 08:00:00');

-- 2. STAFF (10 records)
INSERT INTO staff (
    staff_id, full_name, role, phone, email
) VALUES
    (1, 'Nguyễn Thị Hồng', 'Operations Manager', '0933000001', 'staff01@example.com'),
    (2, 'Trần Quang Vũ', 'Dispatcher', '0933000002', 'staff02@example.com'),
    (3, 'Lê Thị Ngọc', 'Dispatcher', '0933000003', 'staff03@example.com'),
    (4, 'Phạm Văn Toàn', 'Dispatcher', '0933000004', 'staff04@example.com'),
    (5, 'Đỗ Minh Châu', 'Customer Service', '0933000005', 'staff05@example.com'),
    (6, 'Vũ Thu Hương', 'Customer Service', '0933000006', 'staff06@example.com'),
    (7, 'Hoàng Đức Anh', 'Finance Officer', '0933000007', 'staff07@example.com'),
    (8, 'Bùi Minh Tâm', 'COD Officer', '0933000008', 'staff08@example.com'),
    (9, 'Cao Thị Linh', 'Reconciliation Officer', '0933000009', 'staff09@example.com'),
    (10, 'Lưu Quốc Bảo', 'IT Administrator', '0933000010', 'staff10@example.com');

-- 3. DRIVER; statuses derived from final active assignments (12 records)
INSERT INTO driver (
    driver_id, full_name, phone_number, vehicle_number, license_number, region, driver_status
) VALUES
    (1, 'Nguyễn Văn Hải', '0912000001', '59-X1 101.01', '790012345601', 'TP.HCM', 'Busy'),
    (2, 'Trần Văn Khoa', '0912000002', '59-X1 102.02', '790012345602', 'TP.HCM', 'Busy'),
    (3, 'Lê Minh Tâm', '0912000003', '59-X1 103.03', '790012345603', 'TP.HCM', 'Busy'),
    (4, 'Phạm Quốc Bảo', '0912000004', '59-X1 104.04', '790012345604', 'TP.HCM', 'Busy'),
    (5, 'Hoàng Văn Đức', '0912000005', '59-X1 105.05', '790012345605', 'TP.HCM', 'Busy'),
    (6, 'Võ Thành Công', '0912000006', '59-X1 106.06', '790012345606', 'TP.HCM', 'Busy'),
    (7, 'Bùi Quốc Hùng', '0912000007', '59-X1 107.07', '790012345607', 'TP.HCM', 'Busy'),
    (8, 'Đỗ Minh Sơn', '0912000008', '59-X1 108.08', '790012345608', 'TP.HCM', 'Busy'),
    (9, 'Ngô Thanh Phong', '0912000009', '59-X1 109.09', '790012345609', 'TP.HCM', 'Busy'),
    (10, 'Dương Văn Tùng', '0912000010', '59-X1 110.10', '790012345610', 'TP.HCM', 'Busy'),
    (11, 'Đinh Công Minh', '0912000011', '59-X1 111.11', '790012345611', 'TP.HCM', 'Available'),
    (12, 'Lương Văn Tài', '0912000012', '59-X1 112.12', '790012345612', 'TP.HCM', 'Available');

-- 4. ROUTE (15 records)
INSERT INTO route (
    route_id, route_name, origin, destination, distance_km, estimated_time
) VALUES
    (1, 'Q.3 -> Q.1', 'Q.3, TP.HCM', 'Q.1, TP.HCM', 4.2, 20),
    (2, 'Q.5 -> Q.1', 'Q.5, TP.HCM', 'Q.1, TP.HCM', 5.8, 25),
    (3, 'Q.7 -> Q.1', 'Q.7, TP.HCM', 'Q.1, TP.HCM', 8.5, 35),
    (4, 'Q.10 -> Q.1', 'Q.10, TP.HCM', 'Q.1, TP.HCM', 6.3, 30),
    (5, 'Bình Thạnh -> Q.1', 'Bình Thạnh, TP.HCM', 'Q.1, TP.HCM', 5.1, 25),
    (6, 'Phú Nhuận -> Q.1', 'Phú Nhuận, TP.HCM', 'Q.1, TP.HCM', 4.7, 25),
    (7, 'Thủ Đức -> Q.1', 'Thủ Đức, TP.HCM', 'Q.1, TP.HCM', 12.4, 45),
    (8, 'Q.1 -> Q.3', 'Q.1, TP.HCM', 'Q.3, TP.HCM', 4.2, 20),
    (9, 'Q.1 -> Q.5', 'Q.1, TP.HCM', 'Q.5, TP.HCM', 5.8, 25),
    (10, 'Q.1 -> Q.7', 'Q.1, TP.HCM', 'Q.7, TP.HCM', 8.5, 35),
    (11, 'Q.1 -> Q.10', 'Q.1, TP.HCM', 'Q.10, TP.HCM', 6.3, 30),
    (12, 'Q.1 -> Bình Thạnh', 'Q.1, TP.HCM', 'Bình Thạnh, TP.HCM', 5.1, 25),
    (13, 'Q.1 -> Phú Nhuận', 'Q.1, TP.HCM', 'Phú Nhuận, TP.HCM', 4.7, 25),
    (14, 'Q.1 -> Thủ Đức', 'Q.1, TP.HCM', 'Thủ Đức, TP.HCM', 12.4, 45),
    (15, 'Q.1 local', 'Q.1, TP.HCM', 'Q.1, TP.HCM', 2.5, 15);

-- 5. ORDERS: 20 Delivered, 10 In Transit, 10 Pending, 5 Cancelled (45 records)
INSERT INTO orders (
    order_id, customer_id, staff_id, pickup_address, delivery_address, receiver_name, receiver_phone, order_date, delivery_date, shipping_fee, cod_amount, order_status, cancel_reason, cancelled_at
) VALUES
    (1, 1, 6, '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', '25 Huỳnh Tấn Phát, Q.7, TP.HCM', 'Bùi Thanh Lan', '0970000001', '2026-07-01 09:00:00', '2026-07-01 13:00:00', 25000, 300000, 'Delivered', NULL, NULL),
    (2, 2, 5, '45 Nguyễn Trãi, Q.5, TP.HCM', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Phan Minh Long', '0970000002', '2026-07-07 10:00:00', '2026-07-07 14:00:00', 30000, 450000, 'Delivered', NULL, NULL),
    (3, 3, 6, '25 Huỳnh Tấn Phát, Q.7, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Đỗ Thị Mai', '0970000003', '2026-07-13 08:00:00', '2026-07-13 12:00:00', 35000, 600000, 'Delivered', NULL, NULL),
    (4, 4, 5, '88 Lý Thường Kiệt, Q.10, TP.HCM', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Ngô Văn Nam', '0970000004', '2026-07-19 09:00:00', '2026-07-19 13:00:00', 40000, 750000, 'Delivered', NULL, NULL),
    (5, 5, 6, '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', '88 Lý Thường Kiệt, Q.10, TP.HCM', 'Hồ Ngọc Oanh', '0970000005', '2026-07-25 10:00:00', '2026-07-25 14:00:00', 45000, 0, 'Delivered', NULL, NULL),
    (6, 6, 5, '8 Phan Xích Long, Phú Nhuận, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Dương Minh Phúc', '0970000006', '2026-07-31 08:00:00', '2026-07-31 12:00:00', 50000, 1200000, 'Delivered', NULL, NULL),
    (7, 7, 6, '17 Đặng Văn Bi, Thủ Đức, TP.HCM', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Vũ Thị Quỳnh', '0970000007', '2026-08-06 09:00:00', '2026-08-06 13:00:00', 25000, 1500000, 'Delivered', NULL, NULL),
    (8, 8, 5, '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', '88 Lý Thường Kiệt, Q.10, TP.HCM', 'Trịnh Văn Sơn', '0970000008', '2026-08-12 10:00:00', '2026-08-12 14:00:00', 30000, 1800000, 'Delivered', NULL, NULL),
    (9, 9, 6, '45 Nguyễn Trãi, Q.5, TP.HCM', '8 Phan Xích Long, Phú Nhuận, TP.HCM', 'Nguyễn Thu Trang', '0970000009', '2026-08-18 08:00:00', '2026-08-18 12:00:00', 35000, 300000, 'Delivered', NULL, NULL),
    (10, 10, 5, '25 Huỳnh Tấn Phát, Q.7, TP.HCM', '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', 'Lê Minh Tuấn', '0970000010', '2026-08-24 09:00:00', '2026-08-24 13:00:00', 40000, 0, 'Delivered', NULL, NULL),
    (11, 11, 6, '88 Lý Thường Kiệt, Q.10, TP.HCM', '25 Huỳnh Tấn Phát, Q.7, TP.HCM', 'Trần Hải Uyên', '0970000011', '2026-08-30 10:00:00', '2026-08-30 14:00:00', 45000, 600000, 'Delivered', NULL, NULL),
    (12, 12, 5, '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', '8 Phan Xích Long, Phú Nhuận, TP.HCM', 'Kiều Văn Vinh', '0970000012', '2026-09-05 08:00:00', '2026-09-05 12:00:00', 50000, 750000, 'Delivered', NULL, NULL),
    (13, 13, 6, '8 Phan Xích Long, Phú Nhuận, TP.HCM', '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', 'Lâm Thị Yến', '0970000013', '2026-09-11 09:00:00', '2026-09-11 13:00:00', 25000, 900000, 'Delivered', NULL, NULL),
    (14, 14, 5, '17 Đặng Văn Bi, Thủ Đức, TP.HCM', '25 Huỳnh Tấn Phát, Q.7, TP.HCM', 'Nguyễn Văn An', '0970000014', '2026-09-17 10:00:00', '2026-09-17 14:00:00', 30000, 1200000, 'Delivered', NULL, NULL),
    (15, 15, 6, '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Trần Thị Bình', '0970000015', '2026-09-23 08:00:00', '2026-09-23 12:00:00', 35000, 0, 'Delivered', NULL, NULL),
    (16, 16, 5, '45 Nguyễn Trãi, Q.5, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Lê Hoàng Cường', '0970000016', '2026-09-29 09:00:00', '2026-09-29 13:00:00', 40000, 1800000, 'Delivered', NULL, NULL),
    (17, 17, 6, '25 Huỳnh Tấn Phát, Q.7, TP.HCM', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Phạm Thu Dung', '0970000017', '2026-10-05 10:00:00', '2026-10-05 14:00:00', 45000, 300000, 'Delivered', NULL, NULL),
    (18, 18, 5, '88 Lý Thường Kiệt, Q.10, TP.HCM', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Hoàng Minh Đức', '0970000018', '2026-10-11 08:00:00', '2026-10-11 12:00:00', 50000, 450000, 'Delivered', NULL, NULL),
    (19, 19, 6, '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Võ Ngọc Hà', '0970000019', '2026-10-17 09:00:00', '2026-10-17 13:00:00', 25000, 600000, 'Delivered', NULL, NULL),
    (20, 20, 5, '8 Phan Xích Long, Phú Nhuận, TP.HCM', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Đặng Quốc Huy', '0970000020', '2026-10-23 10:00:00', '2026-10-23 14:00:00', 30000, 0, 'Delivered', NULL, NULL),
    (21, 1, 6, '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Bùi Thanh Lan', '0970000021', '2026-10-27 08:00:00', NULL, 35000, 900000, 'Cancelled', 'Customer requested cancellation', '2026-10-27 10:00:00'),
    (22, 2, 5, '45 Nguyễn Trãi, Q.5, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Phan Minh Long', '0970000022', '2026-10-28 08:00:00', NULL, 40000, 1200000, 'Cancelled', 'Receiver refused delivery', '2026-10-28 10:00:00'),
    (23, 3, 6, '25 Huỳnh Tấn Phát, Q.7, TP.HCM', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Đỗ Thị Mai', '0970000023', '2026-10-29 08:00:00', NULL, 45000, 1500000, 'Cancelled', 'Incorrect address', '2026-10-29 10:00:00'),
    (24, 4, 5, '88 Lý Thường Kiệt, Q.10, TP.HCM', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Ngô Văn Nam', '0970000024', '2026-10-30 08:00:00', NULL, 50000, 1800000, 'Cancelled', 'Duplicate order', '2026-10-30 10:00:00'),
    (25, 5, 6, '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Hồ Ngọc Oanh', '0970000025', '2026-10-31 08:00:00', NULL, 25000, 300000, 'Cancelled', 'Customer unavailable', '2026-10-31 10:00:00'),
    (26, 6, 5, '8 Phan Xích Long, Phú Nhuận, TP.HCM', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Dương Minh Phúc', '0970000026', '2026-11-19 08:00:00', NULL, 30000, 450000, 'In Transit', NULL, NULL),
    (27, 7, 6, '17 Đặng Văn Bi, Thủ Đức, TP.HCM', '88 Lý Thường Kiệt, Q.10, TP.HCM', 'Vũ Thị Quỳnh', '0970000027', '2026-11-19 11:00:00', NULL, 35000, 600000, 'In Transit', NULL, NULL),
    (28, 8, 5, '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', '8 Phan Xích Long, Phú Nhuận, TP.HCM', 'Trịnh Văn Sơn', '0970000028', '2026-11-20 08:00:00', NULL, 40000, 750000, 'In Transit', NULL, NULL),
    (29, 9, 6, '45 Nguyễn Trãi, Q.5, TP.HCM', '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', 'Nguyễn Thu Trang', '0970000029', '2026-11-20 11:00:00', NULL, 45000, 900000, 'In Transit', NULL, NULL),
    (30, 10, 5, '25 Huỳnh Tấn Phát, Q.7, TP.HCM', '88 Lý Thường Kiệt, Q.10, TP.HCM', 'Lê Minh Tuấn', '0970000030', '2026-11-21 08:00:00', NULL, 50000, 1200000, 'In Transit', NULL, NULL),
    (31, 11, 6, '88 Lý Thường Kiệt, Q.10, TP.HCM', '8 Phan Xích Long, Phú Nhuận, TP.HCM', 'Trần Hải Uyên', '0970000031', '2026-11-21 11:00:00', NULL, 25000, 0, 'In Transit', NULL, NULL),
    (32, 12, 5, '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', 'Kiều Văn Vinh', '0970000032', '2026-11-22 08:00:00', NULL, 30000, 0, 'In Transit', NULL, NULL),
    (33, 13, 6, '8 Phan Xích Long, Phú Nhuận, TP.HCM', '25 Huỳnh Tấn Phát, Q.7, TP.HCM', 'Lâm Thị Yến', '0970000033', '2026-11-22 11:00:00', NULL, 35000, 0, 'In Transit', NULL, NULL),
    (34, 14, 5, '17 Đặng Văn Bi, Thủ Đức, TP.HCM', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Nguyễn Văn An', '0970000034', '2026-11-23 08:00:00', NULL, 40000, 450000, 'In Transit', NULL, NULL),
    (35, 15, 6, '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Trần Thị Bình', '0970000035', '2026-11-23 11:00:00', NULL, 45000, 0, 'In Transit', NULL, NULL),
    (36, 16, 5, '45 Nguyễn Trãi, Q.5, TP.HCM', '25 Huỳnh Tấn Phát, Q.7, TP.HCM', 'Lê Hoàng Cường', '0970000036', '2026-11-25 08:00:00', NULL, 50000, 750000, 'Pending', NULL, NULL),
    (37, 17, 6, '25 Huỳnh Tấn Phát, Q.7, TP.HCM', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Phạm Thu Dung', '0970000037', '2026-11-25 09:00:00', NULL, 25000, 900000, 'Pending', NULL, NULL),
    (38, 18, 5, '88 Lý Thường Kiệt, Q.10, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Hoàng Minh Đức', '0970000038', '2026-11-25 10:00:00', NULL, 30000, 1200000, 'Pending', NULL, NULL),
    (39, 19, 6, '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Võ Ngọc Hà', '0970000039', '2026-11-26 08:00:00', NULL, 35000, 1500000, 'Pending', NULL, NULL),
    (40, 20, 5, '8 Phan Xích Long, Phú Nhuận, TP.HCM', '88 Lý Thường Kiệt, Q.10, TP.HCM', 'Đặng Quốc Huy', '0970000040', '2026-11-26 09:00:00', NULL, 40000, 0, 'Pending', NULL, NULL),
    (41, 1, 6, '12 Nguyễn Đình Chiểu, Q.3, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Bùi Thanh Lan', '0970000041', '2026-11-26 10:00:00', NULL, 45000, 300000, 'Pending', NULL, NULL),
    (42, 2, 5, '12 Lê Lợi, Q.1, TP.HCM', '50 Nguyễn Huệ, Q.1, TP.HCM', 'Phan Minh Long', '0970000042', '2026-11-27 08:00:00', NULL, 50000, 450000, 'Pending', NULL, NULL),
    (43, 3, 6, '12 Lê Lợi, Q.1, TP.HCM', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Đỗ Thị Mai', '0970000043', '2026-11-27 09:00:00', NULL, 25000, 600000, 'Pending', NULL, NULL),
    (44, 4, 5, '12 Lê Lợi, Q.1, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Ngô Văn Nam', '0970000044', '2026-11-27 10:00:00', NULL, 30000, 750000, 'Pending', NULL, NULL),
    (45, 5, 6, '12 Lê Lợi, Q.1, TP.HCM', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Hồ Ngọc Oanh', '0970000045', '2026-11-28 08:00:00', NULL, 35000, 0, 'Pending', NULL, NULL);

-- 6. ORDER_ROUTE: continuous route legs (86 records)
INSERT INTO order_route (
    order_id, route_id, route_sequence
) VALUES
    (1, 1, 1),
    (1, 10, 2),
    (2, 2, 1),
    (2, 12, 2),
    (3, 3, 1),
    (3, 14, 2),
    (4, 4, 1),
    (4, 9, 2),
    (5, 5, 1),
    (5, 11, 2),
    (6, 6, 1),
    (6, 14, 2),
    (7, 7, 1),
    (7, 9, 2),
    (8, 1, 1),
    (8, 11, 2),
    (9, 2, 1),
    (9, 13, 2),
    (10, 3, 1),
    (10, 8, 2),
    (11, 4, 1),
    (11, 10, 2),
    (12, 5, 1),
    (12, 13, 2),
    (13, 6, 1),
    (13, 8, 2),
    (14, 7, 1),
    (14, 10, 2),
    (15, 1, 1),
    (15, 12, 2),
    (16, 2, 1),
    (16, 14, 2),
    (17, 3, 1),
    (17, 9, 2),
    (18, 4, 1),
    (18, 12, 2),
    (19, 5, 1),
    (19, 14, 2),
    (20, 6, 1),
    (20, 9, 2),
    (21, 1, 1),
    (21, 12, 2),
    (22, 2, 1),
    (22, 14, 2),
    (23, 3, 1),
    (23, 9, 2),
    (24, 4, 1),
    (24, 12, 2),
    (25, 5, 1),
    (25, 14, 2),
    (26, 6, 1),
    (26, 9, 2),
    (27, 7, 1),
    (27, 11, 2),
    (28, 1, 1),
    (28, 13, 2),
    (29, 2, 1),
    (29, 8, 2),
    (30, 3, 1),
    (30, 11, 2),
    (31, 4, 1),
    (31, 13, 2),
    (32, 5, 1),
    (32, 8, 2),
    (33, 6, 1),
    (33, 10, 2),
    (34, 7, 1),
    (34, 12, 2),
    (35, 1, 1),
    (35, 14, 2),
    (36, 2, 1),
    (36, 10, 2),
    (37, 3, 1),
    (37, 12, 2),
    (38, 4, 1),
    (38, 14, 2),
    (39, 5, 1),
    (39, 9, 2),
    (40, 6, 1),
    (40, 11, 2),
    (41, 1, 1),
    (41, 14, 2),
    (42, 15, 1),
    (43, 12, 1),
    (44, 14, 1),
    (45, 9, 1);

-- 7. ASSIGNMENT: includes failed historical attempts and active assignments (40 records)
INSERT INTO assignment (
    assignment_id, order_id, driver_id, staff_id, assigned_date, delivery_start_time, delivery_end_time, status, failure_reason
) VALUES
    (1, 1, 7, 3, '2026-07-01 09:10:00', '2026-07-01 09:20:00', '2026-07-01 09:50:00', 'Failed', 'Receiver unavailable'),
    (2, 1, 1, 3, '2026-07-01 10:00:00', '2026-07-01 10:10:00', '2026-07-01 13:00:00', 'Completed', NULL),
    (3, 2, 8, 4, '2026-07-07 10:10:00', '2026-07-07 10:20:00', '2026-07-07 10:50:00', 'Failed', 'Receiver unreachable'),
    (4, 2, 2, 4, '2026-07-07 11:00:00', '2026-07-07 11:10:00', '2026-07-07 14:00:00', 'Completed', NULL),
    (5, 3, 9, 2, '2026-07-13 08:10:00', '2026-07-13 08:20:00', '2026-07-13 08:50:00', 'Failed', 'Delivery rescheduled'),
    (6, 3, 3, 2, '2026-07-13 09:00:00', '2026-07-13 09:10:00', '2026-07-13 12:00:00', 'Completed', NULL),
    (7, 4, 10, 3, '2026-07-19 09:10:00', '2026-07-19 09:20:00', '2026-07-19 09:50:00', 'Failed', 'Receiver unavailable'),
    (8, 4, 4, 3, '2026-07-19 10:00:00', '2026-07-19 10:10:00', '2026-07-19 13:00:00', 'Completed', NULL),
    (9, 5, 11, 4, '2026-07-25 10:10:00', '2026-07-25 10:20:00', '2026-07-25 10:50:00', 'Failed', 'Incorrect address corrected'),
    (10, 5, 5, 4, '2026-07-25 11:00:00', '2026-07-25 11:10:00', '2026-07-25 14:00:00', 'Completed', NULL),
    (11, 6, 6, 2, '2026-07-31 08:10:00', '2026-07-31 08:20:00', '2026-07-31 12:00:00', 'Completed', NULL),
    (12, 7, 7, 3, '2026-08-06 09:10:00', '2026-08-06 09:20:00', '2026-08-06 13:00:00', 'Completed', NULL),
    (13, 8, 8, 4, '2026-08-12 10:10:00', '2026-08-12 10:20:00', '2026-08-12 14:00:00', 'Completed', NULL),
    (14, 9, 9, 2, '2026-08-18 08:10:00', '2026-08-18 08:20:00', '2026-08-18 12:00:00', 'Completed', NULL),
    (15, 10, 10, 3, '2026-08-24 09:10:00', '2026-08-24 09:20:00', '2026-08-24 13:00:00', 'Completed', NULL),
    (16, 11, 11, 4, '2026-08-30 10:10:00', '2026-08-30 10:20:00', '2026-08-30 14:00:00', 'Completed', NULL),
    (17, 12, 12, 2, '2026-09-05 08:10:00', '2026-09-05 08:20:00', '2026-09-05 12:00:00', 'Completed', NULL),
    (18, 13, 1, 3, '2026-09-11 09:10:00', '2026-09-11 09:20:00', '2026-09-11 13:00:00', 'Completed', NULL),
    (19, 14, 2, 4, '2026-09-17 10:10:00', '2026-09-17 10:20:00', '2026-09-17 14:00:00', 'Completed', NULL),
    (20, 15, 3, 2, '2026-09-23 08:10:00', '2026-09-23 08:20:00', '2026-09-23 12:00:00', 'Completed', NULL),
    (21, 16, 4, 3, '2026-09-29 09:10:00', '2026-09-29 09:20:00', '2026-09-29 13:00:00', 'Completed', NULL),
    (22, 17, 5, 4, '2026-10-05 10:10:00', '2026-10-05 10:20:00', '2026-10-05 14:00:00', 'Completed', NULL),
    (23, 18, 6, 2, '2026-10-11 08:10:00', '2026-10-11 08:20:00', '2026-10-11 12:00:00', 'Completed', NULL),
    (24, 19, 7, 3, '2026-10-17 09:10:00', '2026-10-17 09:20:00', '2026-10-17 13:00:00', 'Completed', NULL),
    (25, 20, 8, 4, '2026-10-23 10:10:00', '2026-10-23 10:20:00', '2026-10-23 14:00:00', 'Completed', NULL),
    (26, 21, 1, 2, '2026-10-27 08:10:00', NULL, NULL, 'Cancelled', NULL),
    (27, 22, 2, 3, '2026-10-28 08:10:00', '2026-10-28 08:20:00', '2026-10-28 10:00:00', 'Cancelled', NULL),
    (28, 23, 3, 4, '2026-10-29 08:10:00', NULL, NULL, 'Cancelled', NULL),
    (29, 24, 4, 2, '2026-10-30 08:10:00', '2026-10-30 08:20:00', '2026-10-30 10:00:00', 'Cancelled', NULL),
    (30, 25, 5, 3, '2026-10-31 08:10:00', NULL, NULL, 'Cancelled', NULL),
    (31, 26, 1, 4, '2026-11-19 08:10:00', '2026-11-19 08:20:00', NULL, 'In Progress', NULL),
    (32, 27, 2, 2, '2026-11-19 11:10:00', '2026-11-19 11:20:00', NULL, 'In Progress', NULL),
    (33, 28, 3, 3, '2026-11-20 08:10:00', '2026-11-20 08:20:00', NULL, 'In Progress', NULL),
    (34, 29, 4, 4, '2026-11-20 11:10:00', '2026-11-20 11:20:00', NULL, 'In Progress', NULL),
    (35, 30, 5, 2, '2026-11-21 08:10:00', '2026-11-21 08:20:00', NULL, 'In Progress', NULL),
    (36, 31, 6, 3, '2026-11-21 11:10:00', NULL, NULL, 'Assigned', NULL),
    (37, 32, 7, 4, '2026-11-22 08:10:00', NULL, NULL, 'Assigned', NULL),
    (38, 33, 8, 2, '2026-11-22 11:10:00', NULL, NULL, 'Assigned', NULL),
    (39, 34, 9, 3, '2026-11-23 08:10:00', NULL, NULL, 'Assigned', NULL),
    (40, 35, 10, 4, '2026-11-23 11:10:00', NULL, NULL, 'Assigned', NULL);

-- 8. COD_COLLECTION: full and partial collections (60 records)
INSERT INTO cod_collection (
    collection_id, order_id, collection_date, amount_collected, payment_method, remarks
) VALUES
    (1, 1, '2026-07-01 12:45:00', 75000, 'Cash', 'Partial installment'),
    (2, 1, '2026-07-01 12:50:00', 75000, 'Transfer', 'Partial installment'),
    (3, 1, '2026-07-01 12:55:00', 75000, 'Cash', 'Partial installment'),
    (4, 1, '2026-07-01 13:00:00', 75000, 'Transfer', 'Final installment'),
    (5, 2, '2026-07-07 13:45:00', 112500, 'Transfer', 'Partial installment'),
    (6, 2, '2026-07-07 13:50:00', 112500, 'Cash', 'Partial installment'),
    (7, 2, '2026-07-07 13:55:00', 112500, 'Transfer', 'Partial installment'),
    (8, 2, '2026-07-07 14:00:00', 112500, 'Cash', 'Final installment'),
    (9, 3, '2026-07-13 11:50:00', 180000, 'Cash', 'Partial installment'),
    (10, 3, '2026-07-13 11:55:00', 180000, 'Transfer', 'Partial installment'),
    (11, 3, '2026-07-13 12:00:00', 240000, 'Cash', 'Final installment'),
    (12, 4, '2026-07-19 12:50:00', 225000, 'Transfer', 'Partial installment'),
    (13, 4, '2026-07-19 12:55:00', 225000, 'Cash', 'Partial installment'),
    (14, 4, '2026-07-19 13:00:00', 300000, 'Transfer', 'Final installment'),
    (15, 6, '2026-07-31 11:50:00', 360000, 'Transfer', 'Partial installment'),
    (16, 6, '2026-07-31 11:55:00', 360000, 'Cash', 'Partial installment'),
    (17, 6, '2026-07-31 12:00:00', 480000, 'Transfer', 'Final installment'),
    (18, 7, '2026-08-06 12:50:00', 450000, 'Cash', 'Partial installment'),
    (19, 7, '2026-08-06 12:55:00', 450000, 'Transfer', 'Partial installment'),
    (20, 7, '2026-08-06 13:00:00', 600000, 'Cash', 'Final installment'),
    (21, 8, '2026-08-12 13:50:00', 540000, 'Transfer', 'Partial installment'),
    (22, 8, '2026-08-12 13:55:00', 540000, 'Cash', 'Partial installment'),
    (23, 8, '2026-08-12 14:00:00', 720000, 'Transfer', 'Final installment'),
    (24, 9, '2026-08-18 11:50:00', 90000, 'Cash', 'Partial installment'),
    (25, 9, '2026-08-18 11:55:00', 90000, 'Transfer', 'Partial installment'),
    (26, 9, '2026-08-18 12:00:00', 120000, 'Cash', 'Final installment'),
    (27, 11, '2026-08-30 13:50:00', 180000, 'Cash', 'Partial installment'),
    (28, 11, '2026-08-30 13:55:00', 180000, 'Transfer', 'Partial installment'),
    (29, 11, '2026-08-30 14:00:00', 240000, 'Cash', 'Final installment'),
    (30, 12, '2026-09-05 11:50:00', 225000, 'Transfer', 'Partial installment'),
    (31, 12, '2026-09-05 11:55:00', 225000, 'Cash', 'Partial installment'),
    (32, 12, '2026-09-05 12:00:00', 300000, 'Transfer', 'Final installment'),
    (33, 13, '2026-09-11 12:50:00', 270000, 'Cash', 'Partial installment'),
    (34, 13, '2026-09-11 12:55:00', 270000, 'Transfer', 'Partial installment'),
    (35, 13, '2026-09-11 13:00:00', 360000, 'Cash', 'Final installment'),
    (36, 14, '2026-09-17 13:50:00', 360000, 'Transfer', 'Partial installment'),
    (37, 14, '2026-09-17 13:55:00', 360000, 'Cash', 'Partial installment'),
    (38, 14, '2026-09-17 14:00:00', 480000, 'Transfer', 'Final installment'),
    (39, 16, '2026-09-29 12:50:00', 540000, 'Transfer', 'Partial installment'),
    (40, 16, '2026-09-29 12:55:00', 540000, 'Cash', 'Partial installment'),
    (41, 16, '2026-09-29 13:00:00', 720000, 'Transfer', 'Final installment'),
    (42, 17, '2026-10-05 13:50:00', 90000, 'Cash', 'Partial installment'),
    (43, 17, '2026-10-05 13:55:00', 90000, 'Transfer', 'Partial installment'),
    (44, 17, '2026-10-05 14:00:00', 120000, 'Cash', 'Final installment'),
    (45, 18, '2026-10-11 11:50:00', 135000, 'Transfer', 'Partial installment'),
    (46, 18, '2026-10-11 11:55:00', 135000, 'Cash', 'Partial installment'),
    (47, 18, '2026-10-11 12:00:00', 180000, 'Transfer', 'Final installment'),
    (48, 19, '2026-10-17 12:50:00', 180000, 'Cash', 'Partial installment'),
    (49, 19, '2026-10-17 12:55:00', 180000, 'Transfer', 'Partial installment'),
    (50, 19, '2026-10-17 13:00:00', 240000, 'Cash', 'Final installment'),
    (51, 26, '2026-11-19 08:50:00', 90000, 'Cash', 'Partial COD collection'),
    (52, 26, '2026-11-19 09:20:00', 90000, 'Transfer', 'Partial COD collection'),
    (53, 27, '2026-11-19 11:50:00', 120000, 'Cash', 'Partial COD collection'),
    (54, 27, '2026-11-19 12:20:00', 120000, 'Transfer', 'Partial COD collection'),
    (55, 28, '2026-11-20 08:50:00', 150000, 'Cash', 'Partial COD collection'),
    (56, 28, '2026-11-20 09:20:00', 150000, 'Transfer', 'Partial COD collection'),
    (57, 29, '2026-11-20 11:50:00', 180000, 'Cash', 'Partial COD collection'),
    (58, 29, '2026-11-20 12:20:00', 180000, 'Transfer', 'Partial COD collection'),
    (59, 30, '2026-11-21 08:50:00', 240000, 'Cash', 'Partial COD collection'),
    (60, 30, '2026-11-21 09:20:00', 240000, 'Transfer', 'Partial COD collection');

-- 9. PAYMENT: customer shipping fees and driver COD remittance (51 records)
INSERT INTO payment (
    payment_id, order_id, payment_date, amount, payment_type, payment_method, notes
) VALUES
    (1, 1, '2026-07-01 13:00:00', 25000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (2, 1, '2026-07-01 13:30:00', 300000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (3, 2, '2026-07-07 14:00:00', 30000, 'Customer', 'Cash', 'Shipping fee paid in full'),
    (4, 2, '2026-07-07 14:30:00', 450000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (5, 3, '2026-07-13 12:00:00', 35000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (6, 3, '2026-07-13 12:30:00', 600000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (7, 4, '2026-07-19 13:00:00', 40000, 'Customer', 'Cash', 'Shipping fee paid in full'),
    (8, 4, '2026-07-19 13:30:00', 750000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (9, 5, '2026-07-25 14:00:00', 45000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (10, 6, '2026-07-31 12:00:00', 50000, 'Customer', 'Cash', 'Shipping fee paid in full'),
    (11, 6, '2026-07-31 12:30:00', 1200000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (12, 7, '2026-08-06 13:00:00', 25000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (13, 7, '2026-08-06 13:30:00', 1500000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (14, 8, '2026-08-12 14:00:00', 30000, 'Customer', 'Cash', 'Shipping fee paid in full'),
    (15, 8, '2026-08-12 14:30:00', 1800000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (16, 9, '2026-08-18 12:00:00', 35000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (17, 9, '2026-08-18 12:30:00', 300000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (18, 10, '2026-08-24 13:00:00', 40000, 'Customer', 'Cash', 'Shipping fee paid in full'),
    (19, 11, '2026-08-30 14:00:00', 45000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (20, 11, '2026-08-30 14:30:00', 600000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (21, 12, '2026-09-05 12:00:00', 50000, 'Customer', 'Cash', 'Shipping fee paid in full'),
    (22, 12, '2026-09-05 12:30:00', 750000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (23, 13, '2026-09-11 13:00:00', 25000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (24, 13, '2026-09-11 13:30:00', 900000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (25, 14, '2026-09-17 14:00:00', 30000, 'Customer', 'Cash', 'Shipping fee paid in full'),
    (26, 14, '2026-09-17 14:30:00', 1200000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (27, 15, '2026-09-23 12:00:00', 35000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (28, 16, '2026-09-29 13:00:00', 40000, 'Customer', 'Cash', 'Shipping fee paid in full'),
    (29, 16, '2026-09-29 13:30:00', 1800000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (30, 17, '2026-10-05 14:00:00', 45000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (31, 17, '2026-10-05 14:30:00', 300000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (32, 18, '2026-10-11 12:00:00', 50000, 'Customer', 'Cash', 'Shipping fee paid in full'),
    (33, 18, '2026-10-11 12:30:00', 450000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (34, 19, '2026-10-17 13:00:00', 25000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (35, 19, '2026-10-17 13:30:00', 600000, 'Driver', 'Transfer', 'Driver remittance of collected COD'),
    (36, 20, '2026-10-23 14:00:00', 30000, 'Customer', 'Cash', 'Shipping fee paid in full'),
    (37, 26, '2026-11-19 08:10:00', 30000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (38, 27, '2026-11-19 11:10:00', 17500, 'Customer', 'Transfer', 'Partial shipping fee'),
    (39, 28, '2026-11-20 08:10:00', 40000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (40, 29, '2026-11-20 11:10:00', 22500, 'Customer', 'Transfer', 'Partial shipping fee'),
    (41, 30, '2026-11-21 08:10:00', 50000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (42, 31, '2026-11-21 11:10:00', 12500, 'Customer', 'Transfer', 'Partial shipping fee'),
    (43, 32, '2026-11-22 08:10:00', 30000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (44, 33, '2026-11-22 11:10:00', 17500, 'Customer', 'Transfer', 'Partial shipping fee'),
    (45, 34, '2026-11-23 08:10:00', 40000, 'Customer', 'Transfer', 'Shipping fee paid in full'),
    (46, 35, '2026-11-23 11:10:00', 22500, 'Customer', 'Transfer', 'Partial shipping fee'),
    (47, 36, '2026-11-25 08:05:00', 50000, 'Customer', 'Transfer', 'Prepaid shipping fee'),
    (48, 37, '2026-11-25 09:05:00', 12500, 'Customer', 'Transfer', 'Partial prepaid shipping fee'),
    (49, 38, '2026-11-25 10:05:00', 30000, 'Customer', 'Transfer', 'Prepaid shipping fee'),
    (50, 39, '2026-11-26 08:05:00', 17500, 'Customer', 'Transfer', 'Partial prepaid shipping fee'),
    (51, 40, '2026-11-26 09:05:00', 40000, 'Customer', 'Transfer', 'Prepaid shipping fee');

COMMIT;

-- =============================================================
-- VERIFICATION QUERIES
-- =============================================================
-- A. Row counts
SELECT 'customer' AS table_name, COUNT(*) AS total_records FROM customer
UNION ALL SELECT 'staff', COUNT(*) FROM staff
UNION ALL SELECT 'driver', COUNT(*) FROM driver
UNION ALL SELECT 'route', COUNT(*) FROM route
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_route', COUNT(*) FROM order_route
UNION ALL SELECT 'assignment', COUNT(*) FROM assignment
UNION ALL SELECT 'cod_collection', COUNT(*) FROM cod_collection
UNION ALL SELECT 'payment', COUNT(*) FROM payment;

-- B. Status distributions
SELECT order_status, COUNT(*) AS total FROM orders GROUP BY order_status;
SELECT status, COUNT(*) AS total FROM assignment GROUP BY status;
SELECT driver_status, COUNT(*) AS total FROM driver GROUP BY driver_status;

-- C. COD status distribution: No COD, Not Collected, Partial, Fully Collected.
SELECT cod_status, COUNT(*) AS total_orders
FROM (
    SELECT o.order_id,
        CASE WHEN o.cod_amount = 0 THEN 'No COD'
             WHEN COALESCE(c.total_collected, 0) = 0 THEN 'Not Collected'
             WHEN c.total_collected < o.cod_amount THEN 'Partial'
             ELSE 'Fully Collected' END AS cod_status
    FROM orders o
    LEFT JOIN (SELECT order_id, SUM(amount_collected) AS total_collected
               FROM cod_collection GROUP BY order_id) c ON c.order_id=o.order_id
) AS cod_summary
GROUP BY cod_status;

-- D. Customer payment status (shipping fee only).
SELECT payment_status, COUNT(*) AS total_orders
FROM (
    SELECT o.order_id,
        CASE WHEN COALESCE(p.total_paid, 0) >= o.shipping_fee THEN 'Paid'
             WHEN COALESCE(p.total_paid, 0) > 0 THEN 'Partial'
             ELSE 'Unpaid' END AS payment_status
    FROM orders o
    LEFT JOIN (SELECT order_id, SUM(amount) AS total_paid FROM payment
               WHERE payment_type='Customer' GROUP BY order_id) p ON p.order_id=o.order_id
    WHERE o.order_status <> 'Cancelled'
) AS payment_summary
GROUP BY payment_status;

-- E. Integrity checks: each violation count should equal zero.
SELECT 'COD exceeds required amount' AS check_name, COUNT(*) AS violations
FROM orders o JOIN (SELECT order_id, SUM(amount_collected) AS collected
    FROM cod_collection GROUP BY order_id) c ON c.order_id=o.order_id
WHERE c.collected > o.cod_amount
UNION ALL
SELECT 'Delivered order with insufficient COD', COUNT(*)
FROM orders o LEFT JOIN (SELECT order_id, SUM(amount_collected) AS collected
    FROM cod_collection GROUP BY order_id) c ON c.order_id=o.order_id
WHERE o.order_status='Delivered' AND COALESCE(c.collected,0) < o.cod_amount
UNION ALL
SELECT 'Customer shipping fee overpayment', COUNT(*)
FROM orders o JOIN (SELECT order_id, SUM(amount) AS paid FROM payment
    WHERE payment_type='Customer' GROUP BY order_id) p ON p.order_id=o.order_id
WHERE p.paid > o.shipping_fee
UNION ALL
SELECT 'Driver with multiple active assignments', COUNT(*)
FROM (SELECT driver_id FROM assignment WHERE status IN ('Assigned','In Progress')
    GROUP BY driver_id HAVING COUNT(*) > 1) a
UNION ALL
SELECT 'Driver status inconsistent with active assignment', COUNT(*)
FROM driver d LEFT JOIN (SELECT DISTINCT driver_id FROM assignment
    WHERE status IN ('Assigned','In Progress')) a ON a.driver_id=d.driver_id
WHERE (a.driver_id IS NOT NULL AND d.driver_status <> 'Busy')
   OR (a.driver_id IS NULL AND d.driver_status = 'Busy')
UNION ALL
SELECT 'Delivered order without exactly one completed assignment', COUNT(*)
FROM orders o LEFT JOIN (SELECT order_id, COUNT(*) AS n FROM assignment
    WHERE status='Completed' GROUP BY order_id) a ON a.order_id=o.order_id
WHERE o.order_status='Delivered' AND COALESCE(a.n,0) <> 1
UNION ALL
SELECT 'In-transit order without exactly one active assignment', COUNT(*)
FROM orders o LEFT JOIN (SELECT order_id, COUNT(*) AS n FROM assignment
    WHERE status IN ('Assigned','In Progress') GROUP BY order_id) a ON a.order_id=o.order_id
WHERE o.order_status='In Transit' AND COALESCE(a.n,0) <> 1
UNION ALL
SELECT 'Pending order with any assignment', COUNT(*)
FROM orders o WHERE o.order_status='Pending' AND EXISTS
    (SELECT 1 FROM assignment a WHERE a.order_id=o.order_id)
UNION ALL
SELECT 'Cancelled order with COD or payment', COUNT(*)
FROM orders o WHERE o.order_status='Cancelled' AND (
    EXISTS (SELECT 1 FROM cod_collection c WHERE c.order_id=o.order_id)
    OR EXISTS (SELECT 1 FROM payment p WHERE p.order_id=o.order_id));

DELIMITER ;

-- >>>>>>>>>>>>>>>>>>>> 02_views.sql <<<<<<<<<<<<<<<<<<<<
-- =============================================================
-- 02_views.sql  |  Delivery & Logistics Management System
-- Views: v_order_summary, v_monthly_shipping_revenue, v_driver_performance
-- Run after 01_database.sql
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
    c.full_name                                  AS customer_name,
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

DELIMITER ;

-- >>>>>>>>>>>>>>>>>>>> 03_procedures.sql <<<<<<<<<<<<<<<<<<<<

-- ============================================================
-- 03_procedures.sql
-- Delivery & Logistics Management System
-- MySQL 8.0.46
-- ============================================================

USE delivery_logistics;

DROP PROCEDURE IF EXISTS sp_assign_driver;
DROP PROCEDURE IF EXISTS sp_monthly_cod_report;
DROP PROCEDURE IF EXISTS sp_complete_delivery;
DROP PROCEDURE IF EXISTS sp_cancel_order;

DELIMITER $$


-- ============================================================
-- SP01: Assign a driver to an order
-- ============================================================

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

    -- 2. Additional business validation:
    -- Prevent reassignment after successful delivery
    IF EXISTS (
        SELECT 1
        FROM assignment
        WHERE order_id = p_order_id
          AND status = 'Completed'
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Order has already been successfully delivered';
    END IF;

    -- 3. Check driver availability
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

    -- 4. Check staff existence
    IF NOT EXISTS (
        SELECT 1
        FROM staff
        WHERE staff_id = p_staff_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Staff does not exist';
    END IF;

    -- 5. Check active order assignment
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

    -- 6. Check active driver assignment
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

    -- 7. Create assignment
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

    -- 8. Update driver status
    UPDATE driver
    SET driver_status = 'Busy'
    WHERE driver_id = p_driver_id;

    -- 9. Update order status
    UPDATE orders
    SET order_status = 'In Transit'
    WHERE order_id = p_order_id;

    COMMIT;

END$$


-- ============================================================
-- SP02: Generate monthly COD report
-- ============================================================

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


-- ============================================================
-- SP03: Complete or fail a delivery assignment
-- ============================================================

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

    -- COD variables
    DECLARE v_cod_amount DECIMAL(15,2);
    DECLARE v_total_collected DECIMAL(15,2);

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

    -- 4. Lock order and retrieve required COD
    SELECT order_status, cod_amount
    INTO v_order_status, v_cod_amount
    FROM orders
    WHERE order_id = v_order_id
    FOR UPDATE;

    -- 5. Lock driver
    SELECT driver_status
    INTO v_driver_status
    FROM driver
    WHERE driver_id = v_driver_id
    FOR UPDATE;

    -- 6. Lock assignment
    SELECT status, delivery_start_time
    INTO v_status, v_start
    FROM assignment
    WHERE assignment_id = p_assignment_id
      AND order_id = v_order_id
      AND driver_id = v_driver_id
    FOR UPDATE;

    -- 7. Validate current status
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

    -- 8. Update assignment result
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

    -- 9. Process successful delivery
    IF p_delivery_result = 'Completed' THEN

        -- Calculate total COD collected
        SELECT COALESCE(SUM(amount_collected), 0)
        INTO v_total_collected
        FROM cod_collection
        WHERE order_id = v_order_id
        FOR UPDATE;

        -- Complete order only when COD is satisfied
        IF v_cod_amount = 0
           OR v_total_collected >= v_cod_amount
        THEN

            UPDATE orders
            SET order_status = 'Delivered',
                delivery_date = v_end
            WHERE order_id = v_order_id;

        END IF;

        -- Otherwise, order remains In Transit
        -- until the COD trigger completes it.

    END IF;

    -- 10. Release driver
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


-- ============================================================
-- SP04: Cancel an order
-- ============================================================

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

    -- 4. Additional business validation:
    -- Prevent cancellation after successful delivery
    IF EXISTS (
        SELECT 1
        FROM assignment
        WHERE order_id = p_order_id
          AND status = 'Completed'
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Cannot cancel a successfully delivered order';
    END IF;

    -- 5. Additional business validation:
    -- Prevent cancellation after financial transactions
    -- Refund processing is outside the current system scope.
    IF EXISTS (
        SELECT 1
        FROM cod_collection
        WHERE order_id = p_order_id
    ) OR EXISTS (
        SELECT 1
        FROM payment
        WHERE order_id = p_order_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Cannot cancel an order with existing financial transactions';
    END IF;

    -- 6. Find active assignment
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

    -- 7. Cancel active assignment if present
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

        -- 8. Release driver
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

    -- 9. Cancel order
    UPDATE orders
    SET order_status = 'Cancelled',
        cancel_reason = p_cancel_reason,
        cancelled_at = v_now
    WHERE order_id = p_order_id;

    COMMIT;

END$$


DELIMITER ;

-- ============================================================
-- END OF PROCEDURE SCRIPT
-- ============================================================

DELIMITER ;

-- >>>>>>>>>>>>>>>>>>>> 04_triggers.sql <<<<<<<<<<<<<<<<<<<<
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

DELIMITER ;

-- Quick check
USE delivery_logistics;
SHOW FULL TABLES;
