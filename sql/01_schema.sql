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
