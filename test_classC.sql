CREATE DATABASE QLThuVien;
USE QLThuVien;

CREATE TABLE Category (
    CategoryID VARCHAR(5) PRIMARY KEY,
    CategoryName VARCHAR(50) NOT NULL
);

INSERT INTO Category (CategoryID, CategoryName) VALUES
('C0001', 'Science'),
('C0002', 'Literature'),
('C0003', 'Technology');


CREATE TABLE Book (
    BookID VARCHAR(6) PRIMARY KEY,
    Title VARCHAR(100) NOT NULL,
    Author VARCHAR(50),
    PublishYear INT,
    CategoryID VARCHAR(5),
    FOREIGN KEY (CategoryID) REFERENCES Category(CategoryID)
);

INSERT INTO Book (BookID, Title, Author, PublishYear, CategoryID) VALUES
('B00001', 'Physics Basic', 'John Smith', 2020, 'C0001'),
('B00002', 'SQL Master', 'David Lee', 2021, 'C0003'),
('B00003', 'Romeo & Juliet', 'Shakespeare', 2018, 'C0002'),
('B00004', 'Advanced Chemistry', 'Alice Brown', 2022, 'C0001'),
('B00005', 'Modern Web Dev', 'Kevin White', 2020, 'C0003');


CREATE TABLE Reader (
    ReaderID VARCHAR(6) PRIMARY KEY,
    FullName VARCHAR(50),
    Gender VARCHAR(10),
    Phone VARCHAR(15)
);

INSERT INTO Reader (ReaderID, FullName, Gender, Phone) VALUES
('R00001', 'Nguyen Van A', 'Male', '0987654321'),
('R00002', 'Tran Thi B', 'Female', '0912345678'),
('R00003', 'Le Van C', 'Male', '0978123456');


CREATE TABLE Borrow (
    ReaderID VARCHAR(6),
    BookID VARCHAR(6),
    BorrowDate DATE,
    ReturnDate DATE,
    FineAmount DECIMAL(8,2),
    PRIMARY KEY (ReaderID, BookID),
    FOREIGN KEY (ReaderID) REFERENCES Reader(ReaderID),
    FOREIGN KEY (BookID) REFERENCES Book(BookID)
);

INSERT INTO Borrow (ReaderID, BookID, BorrowDate, ReturnDate, FineAmount) VALUES
('R00001', 'B00001', '2025-05-01', '2025-05-10', 100000),
('R00002', 'B00002', '2025-05-03', '2025-05-12', 0),
('R00001', 'B00004', '2025-05-05', '2025-05-15', 200000),
('R00003', 'B00003', '2025-05-02', '2025-05-09', 0);

-- Phần A: Cơ bản
-- Câu 1: Tạo View hiển thị thông tin sách cơ bản
-- Tạo View
CREATE VIEW ViewBookBasic AS
SELECT b.BookID, b.Title, c.CategoryName
FROM Book b
JOIN Category c ON b.CategoryID = c.CategoryID;

SELECT * FROM ViewBookBasic;

-- Câu 2: Tạo Index cho cột Title
CREATE INDEX idxTitle ON Book(Title);

-- Câu 3: Stored Procedure hiển thị sách thể loại "Science"
DELIMITER //
CREATE PROCEDURE GetScienceBooks()
BEGIN
    SELECT b.*, c.CategoryName
    FROM Book b
    JOIN Category c ON b.CategoryID = c.CategoryID
    WHERE c.CategoryName = 'Science';
END //
DELIMITER ;

CALL GetScienceBooks();

-- Phần B: Khá
-- Câu 4: View thống kê số lượng sách theo thể loại
-- a) Tạo View thống kê
CREATE VIEW ViewBookCountByCategory AS
SELECT c.CategoryName, COUNT(b.BookID) AS TotalBooks
FROM Category c
LEFT JOIN Book b ON c.CategoryID = b.CategoryID
GROUP BY c.CategoryName;

-- b) Truy vấn thể loại có nhiều sách nhất
SELECT CategoryName, TotalBooks
FROM ViewBookCountByCategory
WHERE TotalBooks = (SELECT MAX(TotalBooks) FROM ViewBookCountByCategory);

-- Câu 5: Tìm sách được mượn nhiều nhất theo thể loại
DELIMITER //
CREATE PROCEDURE GetMostBorrowedBook(IN varCategoryID VARCHAR(5))
BEGIN
    SELECT b.BookID, b.Title, COUNT(br.BookID) AS BorrowCount
    FROM Book b
    JOIN Borrow br ON b.BookID = br.BookID
    WHERE b.CategoryID = varCategoryID
    GROUP BY b.BookID, b.Title
    HAVING BorrowCount = (
        SELECT MAX(cnt)
        FROM (
            SELECT COUNT(BookID) AS cnt
            FROM Borrow br2
            JOIN Book b2 ON br2.BookID = b2.BookID
            WHERE b2.CategoryID = varCategoryID
            GROUP BY br2.BookID
        ) AS temp
    );
END //
DELIMITER ;

CALL GetMostBorrowedBook('C0001');

-- Phần C: Giỏi
-- Câu 6: Quản lý cập nhật tiền phạt
-- a) Tạo View hiển thị lượt mượn sách Science với ràng buộc CHECK OPTION
CREATE VIEW ViewScienceBorrow AS
SELECT br.*
FROM Borrow br
JOIN Book b ON br.BookID = b.BookID
JOIN Category c ON b.CategoryID = c.CategoryID
WHERE c.CategoryName = 'Science'
WITH CHECK OPTION;

-- b) Viết Stored Procedure cập nhật tiền phạt
DELIMITER //
CREATE PROCEDURE UpdateFineScience(
    IN varReaderID VARCHAR(6),
    IN varBookID VARCHAR(6),
    INOUT inoutFineAmount DECIMAL(8,2)
)
BEGIN
    IF inoutFineAmount > 500000 THEN
        SET inoutFineAmount = 500000;
    END IF;

    UPDATE ViewScienceBorrow
    SET FineAmount = inoutFineAmount
    WHERE ReaderID = varReaderID AND BookID = varBookID;
END //
DELIMITER ;

-- c) GỌI THỦ TỤC KIỂM TRA
-- 1. Khai báo biến session
SET @current_fine = 650000;

-- 2. Gọi thủ tục cập nhật cho độc giả R00001 mượn sách B00001 (Sách Science)
CALL UpdateFineScience('R00001', 'B00001', @current_fine);

-- 3. Hiển thị lại giá trị tiền phạt mới (Kỳ vọng: 500,000)
SELECT @current_fine AS NewFineAmount;

-- 4. Kiểm tra dữ liệu trong View
SELECT * FROM ViewScienceBorrow;