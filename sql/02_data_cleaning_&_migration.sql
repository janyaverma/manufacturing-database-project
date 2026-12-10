USE data_manage_auto_project;

-- 1. data cleaning and migration from original source to my sql database
--=========================================================================================
-- Suppliers Table

SELECT * FROM Suppliers;

SELECT * FROM raw;

SELECT SupplierID, SupplierName FROM raw;

SELECT DISTINCT SupplierID FROM raw;

SELECT DISTINCT SupplierName FROM raw;

SELECT DISTINCT SupplierID, SupplierName FROM raw;

ALTER TABLE Suppliers
DROP UQ__Supplier__44BE981B52C04D88;

EXEC sp_help 'Suppliers';

ALTER TABLE Suppliers 
DROP COLUMN SupplierCode;

SELECT * FROM Suppliers;
SELECT * FROM raw;

--

SELECT 
DISTINCT  
	CASE
		WHEN SupplierName LIKE '%PlasticPro%' THEN 'PlasticPro Inc.'
		WHEN SupplierName LIKE 'Global%Metals' THEN 'GlobalMetals'
		WHEN SupplierName LIKE 'Precision Fasteners' THEN 'PrecisionFasteners'
		WHEN SupplierName LIKE 'Copper%Co.' THEN 'CopperCo'
		WHEN SupplierName LIKE 'Steel%Corp' THEN 'SteelCorp'
		WHEN SupplierName LIKE 'Alu%Works' THEN 'AluWorks'
		ELSE SupplierName
	END
FROM raw WHERE SupplierName IS NOT NULL;

INSERT INTO Suppliers(SupplierName)
SELECT 
DISTINCT  
	CASE
		WHEN SupplierName LIKE '%PlasticPro%' THEN 'PlasticPro Inc.'
		WHEN SupplierName LIKE 'Global%Metals' THEN 'GlobalMetals'
		WHEN SupplierName LIKE 'Precision Fasteners' THEN 'PrecisionFasteners'
		WHEN SupplierName LIKE 'Copper%Co.' THEN 'CopperCo'
		WHEN SupplierName LIKE 'Steel%Corp' THEN 'SteelCorp'
		WHEN SupplierName LIKE 'Alu%Works' THEN 'AluWorks'
		ELSE SupplierName
	END
FROM raw WHERE SupplierName IS NOT NULL;

SELECT * FROM Suppliers;

--
--=========================================================================================
-- Customers Table

SELECT * FROM raw;
SELECT * FROM Customers;

SELECT DISTINCT CustomerOrderID FROM raw;
SELECT DISTINCT CustomerName FROM raw;

SELECT DISTINCT CustomerOrderID, CustomerName FROM raw;

EXEC sp_help 'Customers';

ALTER TABLE Customers
DROP UQ__Customer__0667852193239463;

ALTER TABLE Customers
DROP COLUMN CustomerCode;

SELECT * FROM Customers;

--

SELECT DISTINCT CustomerName FROM raw;

INSERT INTO Customers(CustomerName)
SELECT DISTINCT CustomerName FROM raw;

SELECT * FROM Customers;

--
--=========================================================================================
-- RawMaterials Table

SELECT * FROM RawMaterials;
SELECT * FROM raw;

SELECT DISTINCT MaterialName FROM raw;
SELECT DISTINCT MaterialGrade FROM raw;
SELECT DISTINCT MaterialName, MaterialGrade FROM raw;

INSERT INTO RawMaterials(MaterialName, MaterialGrade)
SELECT DISTINCT MaterialName, MaterialGrade FROM raw;

SELECT * FROM RawMaterials;

--
--=========================================================================================
-- Machines Table

SELECT * FROM Machines;
SELECT * FROM raw;

--

SELECT DISTINCT MachineID FROM raw;

EXEC sp_help 'Machines';
ALTER TABLE Machines
DROP UQ__Machines__DB84B5B8645CB848;

ALTER TABLE Machines
DROP COLUMN MachineCode;

--
-- MachineName

SELECT DISTINCT MachineName FROM raw;
SELECT DISTINCT TRIM(REPLACE(REPLACE(MachineName,'P1-',''),'P2-','')) FROM raw;

-- MachineType

SELECT DISTINCT TRIM(MachineType) FROM raw;

-- PlantID

SELECT MachineName FROM raw;
SELECT DISTINCT LEFT(MachineName, 2) FROM raw;

-- LastMaintenanceDate

SELECT 
TRIM(REPLACE(REPLACE(MachineName,'P1-',''),'P2-','')), 
TRIM(MachineType),
LEFT(MachineName, 2),
MAX(LastMaintenanceDate) 
FROM raw
GROUP BY 
TRIM(REPLACE(REPLACE(MachineName,'P1-',''),'P2-','')), 
TRIM(MachineType),
LEFT(MachineName, 2)

--

INSERT INTO Machines(MachineName, MachineType, PlantID, LastMaintenanceDate)
SELECT 
TRIM(REPLACE(REPLACE(MachineName,'P1-',''),'P2-','')), 
TRIM(MachineType),
LEFT(MachineName, 2),
MAX(TRY_CONVERT(DATE, LastMaintenanceDate)) 
FROM raw
GROUP BY 
TRIM(REPLACE(REPLACE(MachineName,'P1-',''),'P2-','')), 
TRIM(MachineType),
LEFT(MachineName, 2)

SELECT * FROM Machines;

--
--=========================================================================================
-- MaterialInventory Table

SELECT * FROM raw;
SELECT * FROM MaterialInventory;

-- RawMaterialBatchID

SELECT DISTINCT RawMaterialBatchID FROM raw;
SELECT DISTINCT LEFT(RawMaterialBatchID,7) FROM raw;

-- SupplierID

SELECT * FROM Suppliers;

-- ReceiveDate

SELECT ReceiveDate FROM raw;

SELECT ReceiveDate, TRY_CONVERT(DATE, ReceiveDate, 105) FROM raw;

-- InitialQuantity

SELECT InitialQuantity FROM raw;

SELECT InitialQuantity FROM raw WHERE InitialQuantity LIKE '%[^0-9.]%'

SELECT InitialQuantity, CAST(CAST(REPLACE(REPLACE(REPLACE(InitialQuantity, '$',''),',',''),' ','') AS FLOAT) AS DECIMAL(10,2)) FROM raw;

--
-- RemainingQuantity
--
-- Unit

EXEC sp_help 'MaterialInventory';

ALTER TABLE MaterialInventory
ADD CONSTRAINT Check_Unit CHECK(Unit IN ('kg','m','pcs','ft','sq_ft','lb'))

SELECT DISTINCT Unit FROM raw;

SELECT DISTINCT StandardUnit FROM
(
SELECT 
Unit,
	CASE
		WHEN LOWER(TRIM(Unit)) IN ('kg','kgs') THEN 'kg'
		WHEN LOWER(TRIM(Unit)) IN ('pc','pcs','pieces','piece') THEN 'pcs'
		WHEN LOWER(TRIM(Unit)) IN ('meters','meter','m') THEN 'm'
		WHEN LOWER(TRIM(Unit)) IN ('lbs','lb') THEN 'lb'
		WHEN LOWER(TRIM(Unit)) IN ('feet','ft') THEN 'ft'
		WHEN LOWER(TRIM(Unit)) IN ('sq ft','sq_ft','square feet') THEN 'sq_ft'
		ELSE NULL
	END AS StandardUnit
FROM raw
)k

--
-- Preparing for Joining

WITH T AS
(
	SELECT 
		LEFT(RawMaterialBatchID,7) AS RawMaterialBatchID,
		TRY_CONVERT(DATE, ReceiveDate, 105) AS ReceivedDate,
		CAST(CAST(REPLACE(REPLACE(REPLACE(InitialQuantity, '$',''),',',''),' ','') AS FLOAT) AS DECIMAL(10,2)) AS InitialQuantity,
		CASE
			WHEN LOWER(TRIM(Unit)) IN ('kg','kgs') THEN 'kg'
			WHEN LOWER(TRIM(Unit)) IN ('pc','pcs','pieces','piece') THEN 'pcs'
			WHEN LOWER(TRIM(Unit)) IN ('meters','meter','m') THEN 'm'
			WHEN LOWER(TRIM(Unit)) IN ('lbs','lb') THEN 'lb'
			WHEN LOWER(TRIM(Unit)) IN ('feet','ft') THEN 'ft'
			WHEN LOWER(TRIM(Unit)) IN ('sq ft','sq_ft','square feet') THEN 'sq_ft'
			ELSE NULL
		END AS StandardUnit, SupplierName, MaterialName, MaterialGrade
	FROM raw
)
SELECT * FROM T

--

SELECT * INTO Dummy FROM raw;
SELECT * FROM Dummy;

Update Dummy
SET SupplierName =
LTRIM(RTRIM(
	CASE
		WHEN SupplierName LIKE '%PlasticPro%' THEN 'PlasticPro Inc.'
		WHEN SupplierName LIKE 'Global%Metals' THEN 'GlobalMetals'
		WHEN SupplierName LIKE 'Precision Fasteners' THEN 'PrecisionFasteners'
		WHEN SupplierName LIKE 'Copper%Co.' THEN 'CopperCo'
		WHEN SupplierName LIKE 'Steel%Corp' THEN 'SteelCorp'
		WHEN SupplierName LIKE 'Alu%Works' THEN 'AluWorks'
		ELSE SupplierName
	END
))

SELECT DISTINCT SupplierName FROM Dummy WHERE SupplierName IS NOT NULL;

-- Joining

WITH T AS
(
	SELECT 
		LEFT(RawMaterialBatchID,7) AS RawMaterialBatchID,
		TRY_CONVERT(DATE, ReceiveDate, 105) AS ReceivedDate,
		CAST(CAST(REPLACE(REPLACE(REPLACE(InitialQuantity, '$',''),',',''),' ','') AS FLOAT) AS DECIMAL(10,2)) AS InitialQuantity,
		CASE
			WHEN LOWER(TRIM(Unit)) IN ('kg','kgs') THEN 'kg'
			WHEN LOWER(TRIM(Unit)) IN ('pc','pcs','pieces','piece') THEN 'pcs'
			WHEN LOWER(TRIM(Unit)) IN ('meters','meter','m') THEN 'm'
			WHEN LOWER(TRIM(Unit)) IN ('lbs','lb') THEN 'lb'
			WHEN LOWER(TRIM(Unit)) IN ('feet','ft') THEN 'ft'
			WHEN LOWER(TRIM(Unit)) IN ('sq ft','sq_ft','square feet') THEN 'sq_ft'
			ELSE NULL
		END AS StandardUnit, 
		SupplierName, 
		MaterialName, 
		MaterialGrade
	FROM Dummy
)
SELECT 
T.RawMaterialBatchID,
M.RawMaterialID,
S.SupplierID,
T.ReceivedDate,
T.InitialQuantity,
T.StandardUnit
FROM 
T 
INNER JOIN
Suppliers AS S
ON
S.SupplierName = T.SupplierName
INNER JOIN
RawMaterials AS M
ON
M.MaterialGrade = T.MaterialGrade AND M.MaterialName = T.MaterialName

--
-- Insert into MaterialInventory

-- Remove Constraint
ALTER TABLE MaterialInventory
ALTER COLUMN RemainingQuantity DECIMAL(10,2) NULL

ALTER TABLE MaterialInventory
DROP UQ__Material__B22ADA8E9BFE1A17;

EXEC sp_help 'MaterialInventory';

WITH T AS
(
	SELECT 
		LEFT(RawMaterialBatchID,7) AS RawMaterialBatchID,
		TRY_CONVERT(DATE, ReceiveDate, 105) AS ReceivedDate,
		CAST(CAST(REPLACE(REPLACE(REPLACE(InitialQuantity, '$',''),',',''),' ','') AS FLOAT) AS DECIMAL(10,2)) AS InitialQuantity,
		CASE
			WHEN LOWER(TRIM(Unit)) IN ('kg','kgs') THEN 'kg'
			WHEN LOWER(TRIM(Unit)) IN ('pc','pcs','pieces','piece') THEN 'pcs'
			WHEN LOWER(TRIM(Unit)) IN ('meters','meter','m') THEN 'm'
			WHEN LOWER(TRIM(Unit)) IN ('lbs','lb') THEN 'lb'
			WHEN LOWER(TRIM(Unit)) IN ('feet','ft') THEN 'ft'
			WHEN LOWER(TRIM(Unit)) IN ('sq ft','sq_ft','square feet') THEN 'sq_ft'
			ELSE NULL
		END AS StandardUnit, 
		SupplierName, 
		MaterialName, 
		MaterialGrade
	FROM Dummy
)
INSERT INTO MaterialInventory(BatchCode, MaterialID, SupplierID, ReceivedDate, InititalQuantity, Unit)
SELECT
T.RawMaterialBatchID,
M.RawMaterialID,
S.SupplierID,
T.ReceivedDate,
T.InitialQuantity,
T.StandardUnit
FROM 
T 
INNER JOIN
Suppliers AS S
ON
S.SupplierName = T.SupplierName
INNER JOIN
RawMaterials AS M
ON
M.MaterialGrade = T.MaterialGrade AND M.MaterialName = T.MaterialName

SELECT * FROM MaterialInventory;

--

DELETE FROM MaterialInventory;
DBCC CHECKIDENT('MaterialInventory', RESEED, 0);

--
--=========================================================================================
-- ProductionOrders Table

SELECT * FROM ProductionOrders;
SELECT * FROM raw;

ALTER TABLE ProductionOrders
ADD PlantID VARCHAR(10);

-- ProductionCode

SELECT DISTINCT ProductionOrderID FROM raw;
SELECT DISTINCT REPLACE(REPLACE(ProductionOrderID, '/','-'),'_','-') FROM raw;
SELECT DISTINCT RIGHT(REPLACE(REPLACE(ProductionOrderID, '/','-'),'_','-'),4) FROM raw;

-- CustomerID

SELECT * FROM Customers;

SELECT * FROM 
Dummy AS D
INNER JOIN
Customers AS C
ON
D.CustomerName = C.CustomerName;

--
-- ComponentToProduce

SELECT DISTINCT ComponentToProduce FROM Dummy;

--
-- QuantityToProduce

SELECT DISTINCT QuantityToProduce FROM Dummy;

EXEC sp_help 'ProductionOrders';

SELECT CAST(Ceiling(QuantityToProduce) AS INT) FROM Dummy;

--
-- OrderDate

SELECT OrderDate FROM Dummy;
SELECT DISTINCT OrderDate FROM Dummy;

SELECT OrderDate, TRY_CONVERT(DATETIME, OrderDate, 105) FROM Dummy;
SELECT OrderDate, TRY_CONVERT(DATETIME, OrderDate, 110) FROM Dummy;

SELECT OrderDate, COALESCE(
							TRY_CONVERT(DATETIME, OrderDate, 105),
							TRY_CONVERT(DATETIME, OrderDate, 110)) AS ConvertedDate
FROM Dummy;

--
-- ScheduledStartDate and ScheduledEndDate

SELECT * FROM Dummy;
SELECT * FROM ProductionOrders;
SELECT ScheduledStart, ScheduledEnd FROM Dummy;

SELECT TRY_CONVERT(DATETIME, ScheduledStart, 105), TRY_CONVERT(DATETIME, ScheduledEnd, 105) FROM Dummy;

--
-- Status

SELECT [Status] FROM Dummy;
SELECT DISTINCT [Status] FROM Dummy;

EXEC sp_help 'ProductionOrders';

UPDATE Dummy
SET [Status] = CASE TRIM([Status])
    WHEN 'Cancelled' THEN 'Canceled'
    WHEN 'Rework Complete' THEN 'Rework Completed'
    ELSE TRIM([Status])
END
WHERE TRIM([Status]) IN ('Cancelled', 'Rework Complete');

--
-- AssignedMachineID and PlantID

UPDATE Dummy
SET
MachineName = TRIM(REPLACE(REPLACE(MachineName,'P1-',''),'P2-','')),
MachineType = TRIM(MachineType);

SELECT * FROM Dummy;

SELECT * FROM Machines AS M
INNER JOIN
Dummy AS D
ON
M.MachineName = D.MachineName
AND
M.MachineType = D.MachineType;

--
-- Joining Dummy, Customers, and Machines Table to later insert values into ProductionOrders Table

SELECT 
RIGHT(REPLACE(REPLACE(ProductionOrderID, '/','-'),'_','-'),4) AS ProductionCode,
ComponentToProduce AS ComponentToProduce,
CAST(Ceiling(QuantityToProduce) AS INT) AS QuantityToProduce,
COALESCE(TRY_CONVERT(DATETIME, OrderDate, 105),TRY_CONVERT(DATETIME, OrderDate, 110)) AS OrderDate,
TRY_CONVERT(DATETIME, ScheduledStart, 105) AS ScheduleStart,
TRY_CONVERT(DATETIME, ScheduledEnd, 105) AS ScheduledEnd,
[Status] AS [Status],
C.CustomerID AS CustomerID,
M.MachineID AS AssignedMachineID,
M.PlantID
FROM Dummy AS D
INNER JOIN
Customers AS C
ON
C.CustomerName = D.CustomerName
INNER JOIN
Machines AS M
ON
M.MachineName = D.MachineName AND M.MachineType = D.MachineType;

--
-- Insertion into ProductionOrders Table

SELECT * FROM ProductionOrders;

INSERT INTO
ProductionOrders(
ProductionCode, 
ComponentToProduce, 
QuantityToProduce, 
OrderDate, 
ScheduledStartDate,
ScheduledEndDate,
[Status],
CustomerID,
AssignedMachineID,
PlantID
)
SELECT 
RIGHT(REPLACE(REPLACE(ProductionOrderID, '/','-'),'_','-'),4) AS ProductionCode,
ComponentToProduce AS ComponentToProduce,
CAST(Ceiling(QuantityToProduce) AS INT) AS QuantityToProduce,
COALESCE(TRY_CONVERT(DATETIME, OrderDate, 105),TRY_CONVERT(DATETIME, OrderDate, 110)) AS OrderDate,
TRY_CONVERT(DATETIME, ScheduledStart, 105) AS ScheduleStart,
TRY_CONVERT(DATETIME, ScheduledEnd, 105) AS ScheduledEnd,
[Status] AS [Status],
C.CustomerID AS CustomerID,
M.MachineID AS AssignedMachineID,
M.PlantID
FROM Dummy AS D
INNER JOIN
Customers AS C
ON
C.CustomerName = D.CustomerName
INNER JOIN
Machines AS M
ON
M.MachineName = D.MachineName AND M.MachineType = D.MachineType
WHERE 
TRY_CONVERT(DATETIME, ScheduledEnd, 105) >= TRY_CONVERT(DATETIME, ScheduledStart, 105)
AND
TRY_CONVERT(DATETIME, ScheduledStart, 105) >= COALESCE(TRY_CONVERT(DATETIME, OrderDate, 105),TRY_CONVERT(DATETIME, OrderDate, 110));

SELECT * FROM ProductionOrders;

DELETE FROM ProductionOrders;
DBCC CHECKIDENT('ProductionOrders', RESEED, 0);

--
--=========================================================================================
-- ProductionMaterialUsage Table

SELECT * FROM ProductionMaterialUsage;
SELECT * FROM Dummy;
SELECT * FROM MaterialInventory;
SELECT * FROM RawMaterials;
SELECT * FROM ProductionOrders;

EXEC sp_help 'MaterialInventory';
EXEC sp_help 'ProductionMaterialUsage';

ALTER TABLE ProductionMaterialUsage
DROP CONSTRAINT FK__Productio__Batch__7B5B524B;

-- add column

ALTER TABLE ProductionMaterialUsage
ADD MaterialID INT;

-- creating constraint on newly created column

ALTER TABLE ProductionMaterialUsage
ADD CONSTRAINT fk_production FOREIGN KEY (MaterialID) REFERENCES RawMaterials(RawMaterialID);

SELECT * FROM ProductionMaterialUsage;
EXEC sp_help 'ProductionMaterialUsage';

SELECT * FROM ProductionOrders;

-- applying cleaning steps of ProductionOrders table into Dummy table as well

UPDATE Dummy
SET ProductionOrderID = RIGHT(REPLACE(REPLACE(ProductionOrderID, '/','-'),'_','-'),4),
	ScheduledStart = TRY_CONVERT(DATETIME, ScheduledStart, 105),
	ScheduledEnd = TRY_CONVERT(DATETIME, ScheduledEnd, 105),
	QuantityToProduce = CAST(Ceiling(QuantityToProduce) AS INT);

-- now joining ProductionOrders table and Dummy table

SELECT * FROM
Dummy AS D
INNER JOIN
ProductionOrders AS P
ON
D.ProductionOrderID = P.ProductionCode
AND
D.ScheduledStart = P.ScheduledStartDate
AND
D.ScheduledEnd = P.ScheduledEndDate
AND 
D.QuantityToProduce = P.QuantityToProduce
AND 
D.ComponentToProduce = P.ComponentToProduce;

-- checking

SELECT DISTINCT MaterialUsedBatchID FROM Dummy;

SELECT DISTINCT BatchCode FROM MaterialInventory
WHERE BatchCode
IN
(
SELECT DISTINCT MaterialUsedBatchID FROM Dummy
);

SELECT * FROM ProductionOrders;
SELECT * FROM ProductionMaterialUsage;
SELECT * FROM MaterialInventory;
SELECT * FROM Dummy;

EXEC sp_help 'MaterialInventory';
EXEC sp_help 'ProductionMaterialUsage';
EXEC sp_help 'ProductionOrders';

ALTER TABLE ProductionMaterialUsage
ALTER COLUMN BatchID NVARCHAR(10);

-- editing to make insertion possible

ALTER TABLE ProductionMaterialUsage
ALTER COLUMN QuantityUsed DECIMAL(10,2) NULL;

-- joining and inserting

INSERT INTO
ProductionMaterialUsage(ProductionOrderID, BatchID, QuantityUsed, MaterialID)
SELECT P.ProductionID, M.BatchCode, D.QuantityUsed, M.MaterialID 
FROM Dummy AS D
INNER JOIN
ProductionOrders AS P
ON
D.ProductionOrderID = P.ProductionCode
AND
D.ScheduledStart = P.ScheduledStartDate
AND
D.ScheduledEnd = P.ScheduledEndDate
AND 
D.QuantityToProduce = P.QuantityToProduce
AND 
D.ComponentToProduce = P.ComponentToProduce
INNER JOIN
MaterialInventory AS M
ON
M.BatchCode = D.MaterialUsedBatchID;

SELECT * FROM ProductionMaterialUsage;
SELECT * FROM MaterialInventory;

DELETE FROM ProductionMaterialUsage;
DBCC CHECKIDENT('ProductionMaterialUsage', RESEED, 0);

--=========================================================================================
-- MaterialInventory Table | Populating RemainingQuantity Column

SELECT * FROM MaterialInventory;
SELECT * FROM ProductionMaterialUsage;

SELECT * FROM
ProductionMaterialUsage AS P
INNER JOIN
MaterialInventory AS M
ON
P.BatchID = M.BatchCode
AND
P.MaterialID = M.MaterialID

UPDATE M
SET M.RemainingQuantity = (M.InititalQuantity - P.QuantityUsed)
FROM
ProductionMaterialUsage AS P
INNER JOIN
MaterialInventory AS M
ON
P.BatchID = M.BatchCode
AND
P.MaterialID = M.MaterialID;

SELECT * FROM MaterialInventory;

UPDATE MaterialInventory
SET RemainingQuantity = InititalQuantity WHERE RemainingQuantity IS NULL;

--=========================================================================================
-- Employees Table

SELECT * FROM employees_raw;
SELECT * FROM Employees;

INSERT INTO Employees(FullName, [Role])
SELECT * FROM employees_raw;

--=========================================================================================
-- QualityCheck Table

SELECT * FROM QualityChecks;

-- QualityCheckCode column

SELECT QualityCheckID FROM Dummy WHERE QualityCheckID IS NOT NULL;

-- ProductionOrderID column

SELECT * FROM ProductionOrders;

-- ProductionOrders Table JOIN Dummy Table

SELECT * FROM
Dummy AS D
INNER JOIN
ProductionOrders AS P
ON
D.ProductionOrderID = P.ProductionCode
AND
D.ScheduledStart = P.ScheduledStartDate
AND
D.ScheduledEnd = P.ScheduledEndDate
AND 
D.QuantityToProduce = P.QuantityToProduce
AND 
D.ComponentToProduce = P.ComponentToProduce
WHERE QualityCheckID IS NOT NULL;

-- Joining above table with Employees table

SELECT * FROM
Dummy AS D
INNER JOIN
ProductionOrders AS P
ON
D.ProductionOrderID = P.ProductionCode
AND
D.ScheduledStart = P.ScheduledStartDate
AND
D.ScheduledEnd = P.ScheduledEndDate
AND 
D.QuantityToProduce = P.QuantityToProduce
AND 
D.ComponentToProduce = P.ComponentToProduce
INNER JOIN
Employees AS E
ON
E.FullName = D.InspectorName
WHERE QualityCheckID IS NOT NULL;

-- Filter and insert into QualityCheck table

INSERT INTO
QualityChecks(QualityCheckCode, CheckTimeStamp, InspectorID, ProductionOrderID, Result)
SELECT 
D.QualityCheckID, TRY_CONVERT(DATETIME, D.CheckTimestamp, 105), E.EmployeeID, P.ProductionID, D.Result
FROM
Dummy AS D
INNER JOIN
ProductionOrders AS P
ON
D.ProductionOrderID = P.ProductionCode
AND
D.ScheduledStart = P.ScheduledStartDate
AND
D.ScheduledEnd = P.ScheduledEndDate
AND 
D.QuantityToProduce = P.QuantityToProduce
AND 
D.ComponentToProduce = P.ComponentToProduce
INNER JOIN
Employees AS E
ON
E.FullName = D.InspectorName
WHERE QualityCheckID IS NOT NULL;

-- editing

ALTER TABLE QualityChecks
ALTER COLUMN CheckTimeStamp DATETIME NULL;

SELECT DISTINCT Result FROM Dummy;
SELECT * FROM QualityChecks;


-----------------------THE END--------------------------------------