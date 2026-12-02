-- =============================================================
-- 02_sample_data.sql  |  Delivery & Logistics Management System
-- PART 1 - MASTER DATA: customer, staff, driver, route, orders, order_route
-- customer 20 | staff 10 | driver 12 | route 15 | orders 45 | order_route
-- orders: 20 Delivered, 10 In Transit, 10 Pending, 5 Cancelled
-- Run after 01_schema.sql, before 03_views / 04_procedures / 05_triggers
-- =============================================================
USE delivery_logistics;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE payment; TRUNCATE TABLE cod_collection; TRUNCATE TABLE assignment;
TRUNCATE TABLE order_route; TRUNCATE TABLE orders; TRUNCATE TABLE route;
TRUNCATE TABLE driver; TRUNCATE TABLE staff; TRUNCATE TABLE customer;
SET FOREIGN_KEY_CHECKS = 1;

-- ---------- CUSTOMER (20) ----------
INSERT INTO customer (full_name, phone_number, email, address, business_name) VALUES
('Nguyễn Văn An', '0901234501', 'an.nguyen@gmail.com', '12 Lê Lợi, Q.1, TP.HCM', 'Shop Thời Trang An An'),
('Trần Thị Bình', '0901234502', 'binh.tran@gmail.com', '45 Nguyễn Trãi, Q.5, TP.HCM', 'Bình Mỹ Phẩm'),
('Lê Hoàng Cường', '0901234503', 'cuong.le@yahoo.com', '88 Cách Mạng Tháng 8, Q.3, TP.HCM', NULL),
('Phạm Thu Dung', '0901234504', 'dung.pham@gmail.com', '23 Hai Bà Trưng, Hoàn Kiếm, Hà Nội', 'Dung Handmade'),
('Hoàng Minh Đức', '0901234505', 'duc.hoang@outlook.com', '150 Láng Hạ, Đống Đa, Hà Nội', 'Đức Điện Tử'),
('Võ Ngọc Hà', '0901234506', 'ha.vo@gmail.com', '9 Trần Phú, Hải Châu, Đà Nẵng', NULL),
('Đặng Quốc Huy', '0901234507', 'huy.dang@gmail.com', '77 Võ Văn Tần, Q.3, TP.HCM', 'Huy Sneaker Store'),
('Bùi Thị Lan', '0901234508', 'lan.bui@gmail.com', '31 Phan Đình Phùng, Ba Đình, Hà Nội', 'Lan Organic Food'),
('Đỗ Văn Long', '0901234509', 'long.do@yahoo.com', '210 Nguyễn Văn Linh, Q.7, TP.HCM', NULL),
('Ngô Thị Mai', '0901234510', 'mai.ngo@gmail.com', '5 Bạch Đằng, Hải Châu, Đà Nẵng', 'Mai Bakery'),
('Dương Văn Nam', '0901234511', 'nam.duong@gmail.com', '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', 'Nam Phụ Kiện Điện Thoại'),
('Lý Thị Oanh', '0901234512', 'oanh.ly@outlook.com', '18 Xuân Thủy, Cầu Giấy, Hà Nội', NULL),
('Trịnh Văn Phúc', '0901234513', 'phuc.trinh@gmail.com', '102 Lý Thường Kiệt, Q.10, TP.HCM', 'Phúc Gia Dụng'),
('Mai Thị Quỳnh', '0901234514', 'quynh.mai@gmail.com', '40 Nguyễn Văn Cừ, Ninh Kiều, Cần Thơ', 'Quỳnh Shop'),
('Châu Minh Sơn', '0901234515', 'son.chau@yahoo.com', '7 Lạch Tray, Ngô Quyền, Hải Phòng', NULL),
('Huỳnh Thị Thảo', '0901234516', 'thao.huynh@gmail.com', '55 Phạm Văn Đồng, Thủ Đức, TP.HCM', 'Thảo Kids'),
('Tạ Quang Tuấn', '0901234517', 'tuan.ta@gmail.com', '120 Kim Mã, Ba Đình, Hà Nội', 'Tuấn Sách Cũ'),
('Phan Thị Uyên', '0901234518', 'uyen.phan@outlook.com', '14 Nguyễn Huệ, Q.1, TP.HCM', NULL),
('Kiều Văn Vinh', '0901234519', 'vinh.kieu@gmail.com', '33 Lê Duẩn, Thanh Khê, Đà Nẵng', 'Vinh Đồ Gỗ'),
('Lâm Thị Yến', '0901234520', 'yen.lam@gmail.com', '81 Hùng Vương, Biên Hòa, Đồng Nai', 'Yến Nông Sản');

-- ---------- DRIVER (12) ----------
INSERT INTO driver (full_name, phone_number, vehicle_number, license_number, region) VALUES
('Nguyễn Văn Hải', '0912000001', '59-X1 123.45', '790012345601', 'TP.HCM'),
('Trần Văn Khoa', '0912000002', '59-X2 234.56', '790012345602', 'TP.HCM'),
('Lê Minh Tâm', '0912000003', '51-C1 345.67', '790012345603', 'TP.HCM'),
('Phạm Quốc Bảo', '0912000004', '59-K1 456.78', '790012345604', 'TP.HCM'),
('Hoàng Văn Thắng', '0912000005', '29-B1 567.89', '010012345605', 'Hà Nội'),
('Vũ Đình Trọng', '0912000006', '29-D2 678.90', '010012345606', 'Hà Nội'),
('Đỗ Mạnh Hùng', '0912000007', '30-E1 789.01', '010012345607', 'Hà Nội'),
('Ngô Văn Lực', '0912000008', '43-F1 890.12', '480012345608', 'Đà Nẵng'),
('Bùi Tấn Phát', '0912000009', '43-G1 901.23', '480012345609', 'Đà Nẵng'),
('Trương Văn Lộc', '0912000010', '65-H1 012.34', '920012345610', 'Cần Thơ'),
('Đinh Công Minh', '0912000011', '15-K1 112.23', '310012345611', 'Hải Phòng'),
('Lương Văn Tài', '0912000012', '60-L1 223.34', '750012345612', 'Đồng Nai');

-- ---------- ROUTE (15) ----------
-- estimated_time in minutes
INSERT INTO route (route_name, origin, destination, distance_km, estimated_time) VALUES
('HCM Q.1 - Q.7', 'Q.1, TP.HCM', 'Q.7, TP.HCM', 8.5, 35),
('HCM Q.3 - Bình Thạnh', 'Q.3, TP.HCM', 'Bình Thạnh, TP.HCM', 6.0, 25),
('HCM Q.5 - Q.10', 'Q.5, TP.HCM', 'Q.10, TP.HCM', 4.2, 20),
('HCM Q.1 - Thủ Đức', 'Q.1, TP.HCM', 'Thủ Đức, TP.HCM', 15.0, 50),
('HCM Hub Tân Bình - Nội thành', 'Hub Tân Bình, TP.HCM', 'Nội thành, TP.HCM', 10.0, 40),
('TP.HCM - Biên Hòa', 'TP.HCM', 'Biên Hòa', 32.0, 75),
('TP.HCM - Cần Thơ', 'TP.HCM', 'Cần Thơ', 170.0, 225),
('HN Hoàn Kiếm - Cầu Giấy', 'Hoàn Kiếm, Hà Nội', 'Cầu Giấy, Hà Nội', 7.5, 30),
('HN Ba Đình - Đống Đa', 'Ba Đình, Hà Nội', 'Đống Đa, Hà Nội', 5.0, 25),
('HN Hub Long Biên - Nội thành', 'Hub Long Biên, Hà Nội', 'Nội thành, Hà Nội', 12.0, 45),
('Hà Nội - Hải Phòng', 'Hà Nội', 'Hải Phòng', 120.0, 150),
('ĐN Hải Châu - Thanh Khê', 'Hải Châu, Đà Nẵng', 'Thanh Khê, Đà Nẵng', 4.5, 20),
('Đà Nẵng - Hội An', 'Đà Nẵng', 'Hội An', 30.0, 55),
('TP.HCM - Đà Nẵng (Trục Bắc-Nam)', 'TP.HCM', 'Đà Nẵng', 960.0, 1200),
('Hà Nội - Đà Nẵng (Trục Bắc-Nam)', 'Hà Nội', 'Đà Nẵng', 770.0, 960);

-- ---------- STAFF (10) ----------
INSERT INTO staff (full_name, role, phone, email) VALUES
('Nguyễn Thị Hồng', 'Operations Manager', '0933000001', 'hong.nguyen@logistics.vn'),
('Trần Quang Vũ', 'Dispatcher', '0933000002', 'vu.tran@logistics.vn'),
('Lê Thị Ngọc', 'Dispatcher', '0933000003', 'ngoc.le@logistics.vn'),
('Phạm Văn Toàn', 'Accountant', '0933000004', 'toan.pham@logistics.vn'),
('Võ Thị Kim', 'Accountant', '0933000005', 'kim.vo@logistics.vn'),
('Hồ Minh Khang', 'Customer Service', '0933000006', 'khang.ho@logistics.vn'),
('Đặng Thị Thu', 'Customer Service', '0933000007', 'thu.dang@logistics.vn'),
('Bùi Văn Hưng', 'Warehouse Supervisor', '0933000008', 'hung.bui@logistics.vn'),
('Cao Thị Linh', 'COD Reconciliation Officer', '0933000009', 'linh.cao@logistics.vn'),
('Lưu Đức Anh', 'IT Administrator', '0933000010', 'anh.luu@logistics.vn');

-- ---------- ORDERS (45): 20 Delivered, 10 In Transit, 10 Pending, 5 Cancelled ----------
-- delivery_date is filled only for Delivered orders; cod_amount = 0 means non-COD order
INSERT INTO orders (customer_id, staff_id, pickup_address, delivery_address, receiver_name, receiver_phone,
                    order_date, delivery_date, shipping_fee, cod_amount, order_status,
                    cancel_reason, cancelled_at) VALUES
(3, 6, '88 Cách Mạng Tháng 8, Q.3, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Phan Văn Tú', '0970000137', '2026-07-01 15:00:00', '2026-07-02 14:00:00', 25000, 0, 'Delivered', NULL, NULL),
(7, 6, '77 Võ Văn Tần, Q.3, TP.HCM', '66 Mậu Thân, Ninh Kiều, Cần Thơ', 'Đỗ Quang Vinh', '0970000274', '2026-07-01 17:00:00', '2026-07-03 02:00:00', 45000, 2500000, 'Delivered', NULL, NULL),
(5, 6, '150 Láng Hạ, Đống Đa, Hà Nội', '20 Nguyễn Văn Linh, Hải Châu, Đà Nẵng', 'Trần Văn Bảo', '0970000411', '2026-07-09 10:45:00', NULL, 75000, 150000, 'Cancelled', 'Shop hết hàng, yêu cầu hủy', '2026-07-09 13:45:00'),
(10, 2, '5 Bạch Đằng, Hải Châu, Đà Nẵng', '15 Trần Hưng Đạo, Hội An, Quảng Nam', 'Phan Văn Tú', '0970000548', '2026-07-12 16:30:00', '2026-07-13 16:30:00', 25000, 250000, 'Delivered', NULL, NULL),
(19, 2, '33 Lê Duẩn, Thanh Khê, Đà Nẵng', '8 Phan Xích Long, Phú Nhuận, TP.HCM', 'Hoàng Thị Nhung', '0970000685', '2026-07-13 16:00:00', NULL, 75000, 2500000, 'Cancelled', 'Sai địa chỉ giao hàng, không liên lạc được', '2026-07-13 19:00:00'),
(5, 7, '150 Láng Hạ, Đống Đa, Hà Nội', '90 Nguyễn Văn Cừ, Long Biên, Hà Nội', 'Nguyễn Thị Hoa', '0970000822', '2026-07-26 15:30:00', '2026-07-27 03:30:00', 18000, 780000, 'Delivered', NULL, NULL),
(1, 2, '12 Lê Lợi, Q.1, TP.HCM', '101 Nguyễn Thị Minh Khai, Q.1, TP.HCM', 'Đỗ Quang Vinh', '0970000959', '2026-07-29 12:00:00', '2026-07-29 19:00:00', 18000, 450000, 'Delivered', NULL, NULL),
(11, 2, '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', '66 Mậu Thân, Ninh Kiều, Cần Thơ', 'Đặng Thị Hạnh', '0970001096', '2026-07-30 14:45:00', '2026-08-01 04:45:00', 45000, 590000, 'Delivered', NULL, NULL),
(8, 6, '31 Phan Đình Phùng, Ba Đình, Hà Nội', '12 Tây Sơn, Đống Đa, Hà Nội', 'Đặng Thị Hạnh', '0970001233', '2026-07-31 13:00:00', '2026-08-01 04:00:00', 25000, 150000, 'Delivered', NULL, NULL),
(19, 2, '33 Lê Duẩn, Thanh Khê, Đà Nẵng', '8 Phan Xích Long, Phú Nhuận, TP.HCM', 'Hoàng Thị Nhung', '0970001370', '2026-08-19 14:15:00', '2026-08-23 03:15:00', 75000, 0, 'Delivered', NULL, NULL),
(1, 6, '12 Lê Lợi, Q.1, TP.HCM', '77 Hà Huy Tập, Thanh Khê, Đà Nẵng', 'Đặng Thị Hạnh', '0970001507', '2026-08-20 11:00:00', '2026-08-23 14:00:00', 75000, 450000, 'Delivered', NULL, NULL),
(13, 2, '102 Lý Thường Kiệt, Q.10, TP.HCM', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Lý Thị Hằng', '0970001644', '2026-08-21 12:45:00', '2026-08-21 22:45:00', 25000, 590000, 'Delivered', NULL, NULL),
(13, 6, '102 Lý Thường Kiệt, Q.10, TP.HCM', '25 Huỳnh Tấn Phát, Q.7, TP.HCM', 'Ngô Thị Liên', '0970001781', '2026-08-27 17:45:00', '2026-08-28 01:45:00', 25000, 0, 'Delivered', NULL, NULL),
(2, 7, '45 Nguyễn Trãi, Q.5, TP.HCM', '15 Trần Hưng Đạo, Hội An, Quảng Nam', 'Ngô Thị Liên', '0970001918', '2026-09-03 13:30:00', '2026-09-06 13:30:00', 75000, 450000, 'Delivered', NULL, NULL),
(12, 7, '18 Xuân Thủy, Cầu Giấy, Hà Nội', '90 Nguyễn Văn Cừ, Long Biên, Hà Nội', 'Đỗ Quang Vinh', '0970002055', '2026-09-12 15:15:00', '2026-09-13 02:15:00', 18000, 780000, 'Delivered', NULL, NULL),
(5, 7, '150 Láng Hạ, Đống Đa, Hà Nội', '12 Tây Sơn, Đống Đa, Hà Nội', 'Hoàng Thị Nhung', '0970002192', '2026-09-13 13:45:00', '2026-09-14 10:45:00', 25000, 0, 'Delivered', NULL, NULL),
(19, 7, '33 Lê Duẩn, Thanh Khê, Đà Nẵng', '20 Nguyễn Văn Linh, Hải Châu, Đà Nẵng', 'Đặng Thị Hạnh', '0970002329', '2026-09-14 12:00:00', NULL, 18000, 450000, 'Cancelled', 'Sai địa chỉ giao hàng, không liên lạc được', '2026-09-14 18:00:00'),
(4, 6, '23 Hai Bà Trưng, Hoàn Kiếm, Hà Nội', '56 Trần Duy Hưng, Cầu Giấy, Hà Nội', 'Vũ Văn Quang', '0970002466', '2026-09-17 16:45:00', '2026-09-18 16:45:00', 25000, 0, 'Delivered', NULL, NULL),
(13, 2, '102 Lý Thường Kiệt, Q.10, TP.HCM', '15 Trần Hưng Đạo, Hội An, Quảng Nam', 'Đỗ Quang Vinh', '0970002603', '2026-09-19 11:45:00', '2026-09-22 12:45:00', 75000, 0, 'Delivered', NULL, NULL),
(18, 7, '14 Nguyễn Huệ, Q.1, TP.HCM', '300 Ba Tháng Hai, Q.10, TP.HCM', 'Lý Thị Hằng', '0970002740', '2026-09-26 09:30:00', '2026-09-26 17:30:00', 18000, 1850000, 'Delivered', NULL, NULL),
(17, 6, '120 Kim Mã, Ba Đình, Hà Nội', '12 Tây Sơn, Đống Đa, Hà Nội', 'Bùi Minh Trí', '0970002877', '2026-09-30 10:00:00', '2026-10-01 01:00:00', 25000, 320000, 'Delivered', NULL, NULL),
(1, 7, '12 Lê Lợi, Q.1, TP.HCM', '77 Hà Huy Tập, Thanh Khê, Đà Nẵng', 'Đỗ Quang Vinh', '0970003014', '2026-10-03 13:45:00', NULL, 75000, 1850000, 'Cancelled', 'Khách đổi ý, tạo đơn mới', '2026-10-03 18:45:00'),
(15, 7, '7 Lạch Tray, Ngô Quyền, Hải Phòng', '12 Tây Sơn, Đống Đa, Hà Nội', 'Nguyễn Thị Hoa', '0970003151', '2026-10-05 16:00:00', '2026-10-06 20:00:00', 45000, 780000, 'Delivered', NULL, NULL),
(10, 2, '5 Bạch Đằng, Hải Châu, Đà Nẵng', '17 Đặng Văn Bi, Thủ Đức, TP.HCM', 'Đỗ Quang Vinh', '0970003288', '2026-10-10 16:30:00', NULL, 75000, 780000, 'Cancelled', 'Người nhận từ chối nhận hàng', '2026-10-10 18:30:00'),
(10, 3, '5 Bạch Đằng, Hải Châu, Đà Nẵng', '8 Phan Xích Long, Phú Nhuận, TP.HCM', 'Lý Thị Hằng', '0970003425', '2026-10-11 14:15:00', '2026-10-14 22:15:00', 75000, 1850000, 'Delivered', NULL, NULL),
(14, 3, '40 Nguyễn Văn Cừ, Ninh Kiều, Cần Thơ', '101 Nguyễn Thị Minh Khai, Q.1, TP.HCM', 'Lý Thị Hằng', '0970003562', '2026-10-16 17:45:00', NULL, 45000, 1850000, 'In Transit', NULL, NULL),
(1, 2, '12 Lê Lợi, Q.1, TP.HCM', '66 Mậu Thân, Ninh Kiều, Cần Thơ', 'Đặng Thị Hạnh', '0970003699', '2026-10-17 09:45:00', NULL, 45000, 2500000, 'In Transit', NULL, NULL),
(16, 2, '55 Phạm Văn Đồng, Thủ Đức, TP.HCM', '5 Phạm Văn Thuận, Biên Hòa, Đồng Nai', 'Trần Văn Bảo', '0970003836', '2026-10-18 15:15:00', NULL, 45000, 0, 'Pending', NULL, NULL),
(15, 6, '7 Lạch Tray, Ngô Quyền, Hải Phòng', '3 Hàng Bài, Hoàn Kiếm, Hà Nội', 'Hoàng Thị Nhung', '0970003973', '2026-10-20 16:00:00', NULL, 45000, 590000, 'Pending', NULL, NULL),
(13, 6, '102 Lý Thường Kiệt, Q.10, TP.HCM', '42 Xô Viết Nghệ Tĩnh, Bình Thạnh, TP.HCM', 'Phan Văn Tú', '0970004110', '2026-10-24 08:00:00', NULL, 25000, 450000, 'In Transit', NULL, NULL),
(13, 2, '102 Lý Thường Kiệt, Q.10, TP.HCM', '8 Phan Xích Long, Phú Nhuận, TP.HCM', 'Ngô Thị Liên', '0970004247', '2026-10-24 08:45:00', NULL, 25000, 320000, 'Pending', NULL, NULL),
(10, 3, '5 Bạch Đằng, Hải Châu, Đà Nẵng', '3 Hàng Bài, Hoàn Kiếm, Hà Nội', 'Lý Thị Hằng', '0970004384', '2026-10-24 10:45:00', NULL, 75000, 590000, 'In Transit', NULL, NULL),
(14, 3, '40 Nguyễn Văn Cừ, Ninh Kiều, Cần Thơ', '25 Huỳnh Tấn Phát, Q.7, TP.HCM', 'Lê Thị Thanh', '0970004521', '2026-10-25 18:45:00', NULL, 45000, 590000, 'In Transit', NULL, NULL),
(20, 2, '81 Hùng Vương, Biên Hòa, Đồng Nai', '101 Nguyễn Thị Minh Khai, Q.1, TP.HCM', 'Vũ Văn Quang', '0970004658', '2026-10-28 16:45:00', NULL, 45000, 1850000, 'Pending', NULL, NULL),
(10, 3, '5 Bạch Đằng, Hải Châu, Đà Nẵng', '77 Hà Huy Tập, Thanh Khê, Đà Nẵng', 'Ngô Thị Liên', '0970004795', '2026-10-31 09:30:00', NULL, 18000, 1850000, 'Pending', NULL, NULL),
(6, 2, '9 Trần Phú, Hải Châu, Đà Nẵng', '20 Nguyễn Văn Linh, Hải Châu, Đà Nẵng', 'Lý Thị Hằng', '0970004932', '2026-11-01 11:00:00', NULL, 25000, 1200000, 'Pending', NULL, NULL),
(5, 2, '150 Láng Hạ, Đống Đa, Hà Nội', '3 Hàng Bài, Hoàn Kiếm, Hà Nội', 'Vũ Văn Quang', '0970005069', '2026-11-05 13:00:00', NULL, 25000, 0, 'In Transit', NULL, NULL),
(4, 3, '23 Hai Bà Trưng, Hoàn Kiếm, Hà Nội', '10 Điện Biên Phủ, Hồng Bàng, Hải Phòng', 'Vũ Văn Quang', '0970005206', '2026-11-09 16:00:00', NULL, 45000, 150000, 'Pending', NULL, NULL),
(13, 6, '102 Lý Thường Kiệt, Q.10, TP.HCM', '77 Hà Huy Tập, Thanh Khê, Đà Nẵng', 'Trần Văn Bảo', '0970005343', '2026-11-11 15:30:00', NULL, 75000, 2500000, 'In Transit', NULL, NULL),
(18, 3, '14 Nguyễn Huệ, Q.1, TP.HCM', '101 Nguyễn Thị Minh Khai, Q.1, TP.HCM', 'Lê Thị Thanh', '0970005480', '2026-11-17 12:45:00', NULL, 18000, 450000, 'Pending', NULL, NULL),
(4, 7, '23 Hai Bà Trưng, Hoàn Kiếm, Hà Nội', '3 Hàng Bài, Hoàn Kiếm, Hà Nội', 'Đặng Thị Hạnh', '0970005617', '2026-11-24 16:45:00', NULL, 25000, 590000, 'In Transit', NULL, NULL),
(12, 6, '18 Xuân Thủy, Cầu Giấy, Hà Nội', '12 Tây Sơn, Đống Đa, Hà Nội', 'Vũ Văn Quang', '0970005754', '2026-11-25 11:15:00', NULL, 18000, 320000, 'In Transit', NULL, NULL),
(11, 3, '66 Điện Biên Phủ, Bình Thạnh, TP.HCM', '5 Phạm Văn Thuận, Biên Hòa, Đồng Nai', 'Bùi Minh Trí', '0970005891', '2026-11-25 12:00:00', NULL, 45000, 320000, 'Pending', NULL, NULL),
(9, 7, '210 Nguyễn Văn Linh, Q.7, TP.HCM', '15 Trần Hưng Đạo, Hội An, Quảng Nam', 'Hoàng Thị Nhung', '0970006028', '2026-11-27 16:45:00', NULL, 75000, 250000, 'In Transit', NULL, NULL),
(13, 6, '102 Lý Thường Kiệt, Q.10, TP.HCM', '101 Nguyễn Thị Minh Khai, Q.1, TP.HCM', 'Lê Thị Thanh', '0970006165', '2026-11-28 15:15:00', NULL, 18000, 1200000, 'Pending', NULL, NULL);

-- ---------- ORDER_ROUTE (86) - multi-leg orders use several routes ----------
INSERT INTO order_route (order_id, route_id, route_sequence) VALUES
(1, 5, 1),
(1, 2, 2),
(2, 5, 1),
(2, 7, 2),
(3, 10, 1),
(3, 15, 2),
(3, 12, 3),
(4, 13, 1),
(5, 12, 1),
(5, 14, 2),
(5, 5, 3),
(6, 8, 1),
(7, 1, 1),
(8, 5, 1),
(8, 7, 2),
(9, 9, 1),
(9, 10, 2),
(10, 12, 1),
(10, 14, 2),
(10, 5, 3),
(11, 5, 1),
(11, 14, 2),
(11, 12, 3),
(12, 5, 1),
(13, 1, 1),
(13, 5, 2),
(14, 5, 1),
(14, 14, 2),
(14, 12, 3),
(15, 9, 1),
(16, 10, 1),
(17, 12, 1),
(18, 10, 1),
(19, 5, 1),
(19, 14, 2),
(19, 12, 3),
(20, 2, 1),
(21, 9, 1),
(21, 10, 2),
(22, 5, 1),
(22, 14, 2),
(22, 12, 3),
(23, 11, 1),
(23, 10, 2),
(24, 12, 1),
(24, 14, 2),
(24, 5, 3),
(25, 12, 1),
(25, 14, 2),
(25, 5, 3),
(26, 7, 1),
(26, 5, 2),
(27, 5, 1),
(27, 7, 2),
(28, 5, 1),
(28, 6, 2),
(29, 11, 1),
(29, 10, 2),
(30, 2, 1),
(30, 5, 2),
(31, 4, 1),
(32, 12, 1),
(32, 15, 2),
(32, 10, 3),
(33, 7, 1),
(33, 5, 2),
(34, 6, 1),
(34, 5, 2),
(35, 12, 1),
(36, 13, 1),
(37, 10, 1),
(38, 10, 1),
(38, 11, 2),
(39, 5, 1),
(39, 14, 2),
(39, 12, 3),
(40, 3, 1),
(41, 10, 1),
(41, 9, 2),
(42, 9, 1),
(43, 5, 1),
(43, 6, 2),
(44, 5, 1),
(44, 14, 2),
(44, 12, 3),
(45, 3, 1);

-- ---------- QUICK CHECKS ----------
-- SELECT 'customer', COUNT(*) FROM customer UNION ALL SELECT 'driver', COUNT(*) FROM driver
-- UNION ALL SELECT 'route', COUNT(*) FROM route UNION ALL SELECT 'staff', COUNT(*) FROM staff
-- UNION ALL SELECT 'orders', COUNT(*) FROM orders UNION ALL SELECT 'order_route', COUNT(*) FROM order_route;
-- SELECT order_status, COUNT(*) FROM orders GROUP BY order_status;
--Sample Data
