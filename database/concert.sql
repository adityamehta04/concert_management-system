CREATE DATABASE ConcertManagementSystem;
USE ConcertManagementSystem;
CREATE TABLE Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    role ENUM('Admin','Customer','Artist') NOT NULL
);
CREATE TABLE Artists (
    artist_id INT AUTO_INCREMENT PRIMARY KEY,
    artist_name VARCHAR(100) NOT NULL,
    genre VARCHAR(100),
    contact_details VARCHAR(150),
    performance_fee DECIMAL(10,2)
);
CREATE TABLE Events (
    event_id INT AUTO_INCREMENT PRIMARY KEY,
    event_name VARCHAR(100) NOT NULL,
    event_date DATE NOT NULL,
    venue VARCHAR(150) NOT NULL,
    total_seats INT NOT NULL,
    available_seats INT NOT NULL,
    ticket_price DECIMAL(10,2) NOT NULL,
    artist_id INT,

    FOREIGN KEY (artist_id)
    REFERENCES Artists(artist_id)
    ON DELETE SET NULL
);
CREATE TABLE Bookings (
    booking_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    event_id INT NOT NULL,
    number_of_tickets INT NOT NULL,
    total_amount DECIMAL(10,2),
    booking_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id)
    REFERENCES Users(user_id)
    ON DELETE CASCADE,

    FOREIGN KEY (event_id)
    REFERENCES Events(event_id)
    ON DELETE CASCADE
);
CREATE TABLE Payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT UNIQUE,
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    payment_method VARCHAR(50),
    payment_status ENUM('Pending','Completed','Failed') DEFAULT 'Pending',

    FOREIGN KEY (booking_id)
    REFERENCES Bookings(booking_id)
    ON DELETE CASCADE
);
INSERT INTO Users(name,email,password,role)
VALUES
('Admin User','admin@gmail.com','admin123','Admin'),
('Aditya','aditya@gmail.com','12345','Customer'),
('Karan Artist','artist@gmail.com','artist123','Artist');
INSERT INTO Artists(artist_name,genre,contact_details,performance_fee)
VALUES
('Arijit Singh','Bollywood','9876543210',500000),
('Divine','Rap','9876543222',300000);
INSERT INTO Events(event_name,event_date,venue,total_seats,available_seats,ticket_price,artist_id)
VALUES
('Bollywood Night','2026-06-15','Delhi Stadium',500,500,2500,1),
('Rap Concert','2026-07-01','Mumbai Arena',300,300,1800,2);

CREATE VIEW Financial_Report AS
SELECT
    E.event_name,
    COUNT(B.booking_id) AS total_bookings,
    SUM(B.total_amount) AS revenue
FROM Events E
LEFT JOIN Bookings B
ON E.event_id = B.event_id
GROUP BY E.event_name;

DELIMITER //

CREATE PROCEDURE BookTickets(
    IN p_user_id INT,
    IN p_event_id INT,
    IN p_tickets INT,
    IN p_payment_method VARCHAR(50)
)
BEGIN
    DECLARE seat_count INT;
    DECLARE ticket_cost DECIMAL(10,2);
    DECLARE total DECIMAL(10,2);
    DECLARE new_booking_id INT;

    START TRANSACTION;

    SELECT available_seats, ticket_price
    INTO seat_count, ticket_cost
    FROM Events
    WHERE event_id = p_event_id;

    IF seat_count >= p_tickets THEN

        SET total = p_tickets * ticket_cost;

        INSERT INTO Bookings(user_id,event_id,number_of_tickets,total_amount)
        VALUES(p_user_id,p_event_id,p_tickets,total);

        SET new_booking_id = LAST_INSERT_ID();

        INSERT INTO Payments(booking_id,payment_method,payment_status)
        VALUES(new_booking_id,p_payment_method,'Completed');

        UPDATE Events
        SET available_seats = available_seats - p_tickets
        WHERE event_id = p_event_id;

        COMMIT;

    ELSE
        ROLLBACK;
    END IF;
END //

DELIMITER ;

DELIMITER //

CREATE TRIGGER reduce_seats
AFTER INSERT ON Bookings
FOR EACH ROW
BEGIN
    UPDATE Events
    SET available_seats = available_seats - NEW.number_of_tickets
    WHERE event_id = NEW.event_id;
END //

DELIMITER ;

DELIMITER //

CREATE FUNCTION TotalRevenue()
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    DECLARE total DECIMAL(10,2);

    SELECT SUM(total_amount)
    INTO total
    FROM Bookings;

    RETURN total;
END //

DELIMITER ;

DELIMITER //

CREATE PROCEDURE BookingReport()
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE bookingInfo VARCHAR(255);

    DECLARE cur CURSOR FOR
    SELECT CONCAT('Booking ID: ', booking_id,
                  ', Amount: ', total_amount)
    FROM Bookings;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    OPEN cur;

    read_loop: LOOP
        FETCH cur INTO bookingInfo;

        IF done THEN
            LEAVE read_loop;
        END IF;

        SELECT bookingInfo;
    END LOOP;

    CLOSE cur;
END //

DELIMITER ;

