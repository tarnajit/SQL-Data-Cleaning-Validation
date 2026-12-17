-- SQL Data Cleaning & Validation | Tarnajit Okram
-- Independent demonstration using fictional customer data.
-- SQL Server / SSMS. Run in a fresh database, or use the existing
-- project database only if neither demonstration table exists.
IF DB_ID(N'DataCleaning_Portfolio') IS NULL
    EXEC(N'CREATE DATABASE DataCleaning_Portfolio');
GO
USE DataCleaning_Portfolio;
GO
IF OBJECT_ID(N'dbo.Customers', N'U') IS NOT NULL
   OR OBJECT_ID(N'dbo.Customers_Cleaned', N'U') IS NOT NULL
    THROW 50001, 'Demo tables already exist. Use a fresh database; existing data was not changed.', 1;

-- 1. Create raw dataset
CREATE TABLE dbo.Customers (
    RecordID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT,
    CustomerName VARCHAR(100),
    Email VARCHAR(100),
    City VARCHAR(50),
    Age INT,
    PurchaseAmount DECIMAL(10,2)
);
INSERT INTO dbo.Customers (CustomerID, CustomerName, Email, City, Age, PurchaseAmount)
VALUES
(101, 'Rahul Sharma', 'rahul@example.com', 'Delhi', 28, 2500),
(102, ' Priya Singh ', 'priya@example.com', 'mumbai', 32, 3500),
(103, 'Amit Das', NULL, 'Kolkata', 25, 1800),
(104, 'Neha Gupta', 'neha@example.com', 'DELHI', -5, 4200),
(101, 'Rahul Sharma', 'rahul@example.com', 'Delhi', 28, 2500),
(105, 'Ravi Kumar', 'invalidemail', 'Chennai', 35, -500),
(106, NULL, 'anita@example.com', 'Mumbai', 29, 2800),
(107, 'Sanjay Roy', 'sanjay@example.com', NULL, 150, 3100),
(108, 'Meena Devi', 'MEENA@EXAMPLE.COM', 'Imphal', 30, 2200),
(109, 'Anil Paul', 'anil@example.com', ' Kolkata ', 40, 5000);
SELECT * FROM dbo.Customers ORDER BY RecordID;

-- 2. Profile raw data
SELECT CustomerID, COUNT(*) AS RecordCount
FROM dbo.Customers GROUP BY CustomerID HAVING COUNT(*) > 1;
SELECT * FROM dbo.Customers
WHERE CustomerName IS NULL OR Email IS NULL OR City IS NULL;
SELECT * FROM dbo.Customers WHERE Age < 0 OR Age > 120;
SELECT * FROM dbo.Customers WHERE PurchaseAmount < 0;
SELECT * FROM dbo.Customers WHERE Email NOT LIKE '%_@_%._%';

-- 3. Clean a copy; preserve raw data
SELECT * INTO dbo.Customers_Cleaned FROM dbo.Customers;
WITH Duplicates AS (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY CustomerID ORDER BY RecordID
    ) AS RowNum
    FROM dbo.Customers_Cleaned
)
DELETE FROM Duplicates WHERE RowNum > 1;
UPDATE dbo.Customers_Cleaned
SET CustomerName = TRIM(CustomerName),
    Email = LOWER(TRIM(Email)),
    City = UPPER(TRIM(City));
UPDATE dbo.Customers_Cleaned SET Age = NULL WHERE Age < 0 OR Age > 120;
UPDATE dbo.Customers_Cleaned SET PurchaseAmount = NULL WHERE PurchaseAmount < 0;
-- Basic email pattern check, not verification of deliverability.
UPDATE dbo.Customers_Cleaned SET Email = NULL WHERE Email NOT LIKE '%_@_%._%';
SELECT * FROM dbo.Customers_Cleaned ORDER BY RecordID;

-- 4. Before/after validation (NULL fields are tracked separately)
SELECT 'Raw' AS Dataset, COUNT(*) AS TotalRecords,
    COUNT(DISTINCT CustomerID) AS UniqueCustomers,
    COUNT(*) - COUNT(DISTINCT CustomerID) AS Duplicates,
    SUM(CASE WHEN Age < 0 OR Age > 120 THEN 1 ELSE 0 END) AS InvalidAges,
    SUM(CASE WHEN PurchaseAmount < 0 THEN 1 ELSE 0 END) AS NegativeAmounts,
    SUM(CASE WHEN Email NOT LIKE '%_@_%._%' THEN 1 ELSE 0 END) AS InvalidEmails
FROM dbo.Customers
UNION ALL
SELECT 'Cleaned', COUNT(*), COUNT(DISTINCT CustomerID),
    COUNT(*) - COUNT(DISTINCT CustomerID),
    SUM(CASE WHEN Age < 0 OR Age > 120 THEN 1 ELSE 0 END),
    SUM(CASE WHEN PurchaseAmount < 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN Email NOT LIKE '%_@_%._%' THEN 1 ELSE 0 END)
FROM dbo.Customers_Cleaned;

-- 5. Outstanding missing values for source review
SELECT
    SUM(CASE WHEN CustomerName IS NULL THEN 1 ELSE 0 END) AS MissingNames,
    SUM(CASE WHEN Email IS NULL THEN 1 ELSE 0 END) AS MissingEmails,
    SUM(CASE WHEN City IS NULL THEN 1 ELSE 0 END) AS MissingCities,
    SUM(CASE WHEN Age IS NULL THEN 1 ELSE 0 END) AS MissingAges,
    SUM(CASE WHEN PurchaseAmount IS NULL THEN 1 ELSE 0 END) AS MissingAmounts
FROM dbo.Customers_Cleaned;
