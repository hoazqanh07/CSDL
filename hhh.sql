CREATE DATABASE HotelBooking;
USE HotelBooking;

-- Bảng Guests
CREATE TABLE Guests (
    guest_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(15) NOT NULL UNIQUE,
    loyalty_points INT DEFAULT 0 CHECK (loyalty_points >= 0)
);

-- Bảng Guest_Profiles
CREATE TABLE Guest_Profiles (
    profile_id INT PRIMARY KEY,
    guest_id INT NOT NULL,
    address VARCHAR(200) NOT NULL,
    birthday DATE NOT NULL,
    national_id VARCHAR(20) NOT NULL UNIQUE,
    FOREIGN KEY (guest_id) REFERENCES Guests(guest_id)
);

-- Bảng Rooms
CREATE TABLE Rooms (
    room_id INT PRIMARY KEY,
    room_name VARCHAR(50) NOT NULL,
    room_type ENUM('Standard','Deluxe','Suite'),
    price_per_night DECIMAL(12,2) NOT NULL CHECK (price_per_night > 0),
    room_status ENUM('Available','Occupied','Maintenance')
);

-- Bảng Bookings
CREATE TABLE Bookings (
    booking_id INT PRIMARY KEY,
    guest_id INT NOT NULL,
    check_in_date DATETIME NOT NULL,
    check_out_date DATETIME NOT NULL,
    total_charge DECIMAL(12,2) NOT NULL CHECK (total_charge > 0),
    booking_status ENUM('Pending','Completed','Cancelled'),
    room_id INT NOT NULL,
    FOREIGN KEY (guest_id) REFERENCES Guests(guest_id),
    FOREIGN KEY (room_id) REFERENCES Rooms(room_id),
    CHECK (check_out_date > check_in_date)
);

-- Bảng Room_Log
CREATE TABLE Room_Log (
    log_id INT PRIMARY KEY,
    room_id INT NOT NULL,
    action_type ENUM('Check-in','Check-out','Maintenance','Cancelled'),
    change_note VARCHAR(200) NOT NULL,
    logged_at DATETIME DEFAULT NOW(),
    FOREIGN KEY (room_id) REFERENCES Rooms(room_id)
);

-- 1.2 DML: CHÈN DỮ LIỆU
INSERT INTO Guests VALUES
(1,'Nguyen Van A','anv@gmail.com','901234567',150),
(2,'Tran Thi B','btt@gmail.com','912345678',500),
(3,'Le Van C','cle@yahoo.com','922334455',0),
(4,'Pham Minh D','dpham@hotmail.com','933445566',1000),
(5,'Hoang Anh E','ehoang@gmail.com','944556677',20);

INSERT INTO Guest_Profiles VALUES
(101,1,'123 Le Loi, Q1, HCM','1990-05-15','12345'),
(102,2,'456 Nguyen Hue, Q1, HCM','1985-10-20','23456'),
(103,3,'789 Phan Chu Trinh, Da Nang','1995-12-01','34567'),
(104,4,'101 Hoang Hoa Tham, Ha Noi','1988-03-25','45678'),
(105,5,'202 Tran Hung Dao, Can Tho','2000-07-10','56789');

INSERT INTO Rooms VALUES
(1,'Room 101','Standard',100000,'Available'),
(2,'Room 202','Deluxe',5000000,'Occupied'),
(3,'Room 303','Suite',300000,'Available'),
(4,'Room 104','Standard',200000,'Occupied'),
(5,'Room 205','Deluxe',2000000,'Maintenance');

INSERT INTO Bookings VALUES
(1001,1,'2023-11-15 10:30','2023-11-18 12:00',300000,'Completed',1),
(1002,2,'2023-12-01 14:20','2023-12-04 12:00',20000000,'Completed',2),
(1003,1,'2021-01-10 09:15','2021-01-11 12:00',5000000,'Pending',2),
(1004,3,'2023-05-20 16:45','2023-05-22 12:00',900000,'Cancelled',3),
(1005,4,'2024-01-18 11:00','2024-01-20 12:00',8000000,'Completed',4);

INSERT INTO Room_Log VALUES
(1,1,'Check-in','Guest checked in','2023-10-01 08:00'),
(2,1,'Check-out','Guest checked out','2023-11-15 10:35'),
(3,4,'Maintenance','Room reported as damaged','2023-11-20 15:00'),
(4,2,'Check-in','New guest arrival','2023-11-25 09:00'),
(5,3,'Maintenance','Schedule maintenance','2023-12-01 13:00');

-- UPDATE: cộng 200 điểm cho khách có email @gmail.com
UPDATE Guests
SET loyalty_points = loyalty_points + 200
WHERE email LIKE '%@gmail.com';
-- DELETE: xóa Room_Log trước ngày 2023-11-10
DELETE FROM Room_Log
WHERE logged_at < '2023-11-10';

-- PHẦN 2: TRUY VẤN CƠ BẢN
-- Câu 1
SELECT room_name, price_per_night, room_status
FROM Rooms
WHERE price_per_night > 1000000
   OR room_status = 'Maintenance'
   OR room_type = 'Suite';

-- Câu 2
SELECT full_name, email
FROM Guests
WHERE email LIKE '%@gmail.com'
  AND loyalty_points BETWEEN 50 AND 300;

-- Câu 3
SELECT *
FROM Bookings
ORDER BY total_charge DESC
LIMIT 3 OFFSET 1;
-- PHẦN 3: TRUY VẤN NÂNG CAO

-- Câu 1
SELECT g.full_name, gp.national_id, b.booking_id, b.check_in_date, b.total_charge
FROM Bookings b
JOIN Guests g ON b.guest_id = g.guest_id
JOIN Guest_Profiles gp ON g.guest_id = gp.guest_id;

-- Câu 2
SELECT g.full_name, SUM(b.total_charge) AS total_spent
FROM Guests g
JOIN Bookings b ON g.guest_id = b.guest_id
WHERE b.booking_status = 'Completed'
GROUP BY g.full_name
HAVING SUM(b.total_charge) > 20000000;

-- Câu 3
SELECT r.*
FROM Rooms r
JOIN Bookings b ON r.room_id = b.room_id
WHERE b.booking_status = 'Completed'
ORDER BY r.price_per_night DESC
LIMIT 1;

-- PHẦN 4: INDEX & VIEW
-- Composite Index
CREATE INDEX idx_booking_status_cgh
ON Bookings(booking_status, check_in_date);

-- View
CREATE VIEW vw_guest_booking_stats AS
SELECT g.full_name AS GuestName,
       COUNT(b.booking_id) AS TotalBookings,
       SUM(CASE WHEN b.booking_status <> 'Cancelled' THEN b.total_charge ELSE 0 END) AS TotalPaid
FROM Guests g
LEFT JOIN Bookings b ON g.guest_id = b.guest_id
GROUP BY g.full_name;
-- PHẦN 5: TRIGGER
-- Trigger 1
DELIMITER //
CREATE TRIGGER trg_after_update_booking_status
AFTER UPDATE ON Bookings
FOR EACH ROW
BEGIN
   IF NEW.booking_status = 'Completed' THEN
      INSERT INTO Room_Log(room_id, action_type, change_note, logged_at)
      VALUES (NEW.room_id, 'Check-out', 'Booking Completed', NOW());
   END IF;
END;
//
DELIMITER ;
-- Trigger 2
DELIMITER //
CREATE TRIGGER trg_update_loyalty_points
AFTER INSERT ON Bookings
FOR EACH ROW
BEGIN
   IF NEW.booking_status = 'Completed' THEN
      UPDATE Guests
      SET loyalty_points = loyalty_points + (FLOOR(NEW.total_charge / 1000000) * 2)
      WHERE guest_id = NEW.guest_id;
   END IF;
END;
//
DELIMITER ;
-- PHẦN 6: STORED PROCEDURE
DELIMITER //
CREATE PROCEDURE sp_get_room_status(IN p_room_id INT)
BEGIN
   DECLARE r_status VARCHAR(20);
   SELECT room_status INTO r_status FROM Rooms WHERE room_id = p_room_id;
   IF r_status = 'Available' THEN
      SELECT 'Phòng trống' AS message;
   ELSEIF r_status = 'Occupied' THEN
      SELECT 'Đang có khách' AS message;
   ELSEIF r_status = 'Maintenance' THEN
      SELECT 'Bảo trì' AS message;
   END IF;
END;
//
DELIMITER ;