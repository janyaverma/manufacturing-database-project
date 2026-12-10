USE data_manage_auto_project;

-----in this file i will apply automated mechanisms and rules so that the data remains consistent and follows business rules when being used---------

-------------------------------------------------------------------------------------------------------------------------------------------------------------

-- Scenario-1 
-- if result = failed, then status = rework required

-- Result from QualityCheck Table
-- Status from ProductionOrders Table

UPDATE ProductionOrders
SET [Status] = 'Rework Required'
WHERE ProductionID IN
(
SELECT ProductionOrderID FROM QualityChecks WHERE Result = 'Failed'
)


SELECT * FROM ProductionOrders
WHERE ProductionID IN
(
SELECT ProductionOrderID FROM QualityChecks WHERE Result = 'Failed'
)

-- trigger on QualityChecks -- after insert -- check result -- if failed -- storedprocedure run [ProductionOrders Table, ProductionID -- Status = Rework Required]q

CREATE TRIGGER UpdateProductionStatus_OnFail
ON QualityChecks
AFTER INSERT
AS
BEGIN
	
	UPDATE P
	SET P.Status = 'Rework Required'
	FROM Inserted AS I
	INNER JOIN
	ProductionOrders AS P
	ON
	I.ProductionOrderID = P.ProductionID
	WHERE I.Result = 'Failed'

END

-------------------------------------------------------------------------------------------------------------------------------------------------------------

-- Scenario-2
-- Update in ProductionMaterialUsage Table -> Trigger -> Respective Changes in MaterialInventory Table


select * from MaterialInventory
select * from ProductionMaterialUsage

-- so, insert -> insert magic table
-- update -> deleted magic table [old value], insert magic table [new value]


CREATE TRIGGER Trigger_UpdateMaterialRemaining
ON ProductionMaterialUsage
AFTER INSERT, UPDATE
AS
BEGIN

	-- update case
	IF EXISTS(SELECT 1 FROM Deleted)
	BEGIN

		UPDATE M
		SET M.RemainingQuantity = M.RemainingQuantity + D.QuantityUsed -- Eg 500 + 100 = 600 = RemainingQuantity
		FROM Deleted AS D
		INNER JOIN
		MaterialInventory AS M
		ON
		D.BatchID = M.BatchID
		AND
		D.MaterialID = M.MaterialID

	END

	-- insert case
	UPDATE M
	SET M.RemainingQuantity = M.RemainingQuantity - I.QuantityUsed -- Eg 600 - 150 = 450
	FROM MaterialInventory AS M
	INNER JOIN
	Inserted AS I
	ON
	I.BatchID = M.BatchID
	AND
	I.MaterialID = M.MaterialID

	IF EXISTS(
		SELECT 1
		FROM MaterialInventory AS M
		INNER JOIN
		Inserted AS I
		ON
		I.BatchID = M.BatchID
		AND
		I.MaterialID = M.MaterialID)

		BEGIN

		RAISERROR('Insufficient Material',16,1)
		ROLLBACK TRANSACTION
		RETURN

		END
END

-- corrected trigger

ALTER TRIGGER Trigger_UpdateMaterialRemaining
ON ProductionMaterialUsage
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Skip inventory adjustment if QuantityUsed and BatchID/MaterialID weren't changed
    IF EXISTS (SELECT 1 FROM Deleted)
       AND NOT UPDATE(QuantityUsed)
       AND NOT UPDATE(BatchID)
       AND NOT UPDATE(MaterialID)
    BEGIN
        RETURN;
    END

    -- 1. Restore previous quantities on UPDATE (aggregated by BatchID + MaterialID)
    IF EXISTS (SELECT 1 FROM Deleted)
    BEGIN
        UPDATE M
        SET M.RemainingQuantity = M.RemainingQuantity + D.TotalDeletedQty
        FROM MaterialInventory AS M
        INNER JOIN (
            SELECT BatchID, MaterialID, SUM(QuantityUsed) AS TotalDeletedQty
            FROM Deleted
            WHERE BatchID IS NOT NULL
            GROUP BY BatchID, MaterialID
        ) AS D
            ON D.BatchID = M.BatchID
           AND D.MaterialID = M.MaterialID;
    END

    -- 2. Deduct new quantities on INSERT or UPDATE (aggregated by BatchID + MaterialID)
    UPDATE M
    SET M.RemainingQuantity = M.RemainingQuantity - I.TotalInsertedQty
    FROM MaterialInventory AS M
    INNER JOIN (
        SELECT BatchID, MaterialID, SUM(QuantityUsed) AS TotalInsertedQty
        FROM Inserted
        WHERE BatchID IS NOT NULL
        GROUP BY BatchID, MaterialID
    ) AS I
        ON I.BatchID = M.BatchID
       AND I.MaterialID = M.MaterialID;

    -- 3. Abort and roll back ONLY if remaining quantity dropped below 0
    IF EXISTS (
        SELECT 1
        FROM MaterialInventory AS M
        INNER JOIN Inserted AS I
            ON I.BatchID = M.BatchID
           AND I.MaterialID = M.MaterialID
        WHERE M.RemainingQuantity < 0
    )
    BEGIN
        RAISERROR('Insufficient Material', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END;


--resolving BatchID and BatchCode misidentification

EXEC sp_rename 'dbo.ProductionMaterialUsage.BatchID', 'BatchCode', 'COLUMN';

SELECT * FROM ProductionMaterialUsage;
SELECT * FROM MaterialInventory;
SELECT * FROM MaterialInventory WHERE BatchCode = 'RM-0004';

ALTER TABLE ProductionMaterialUsage
ADD BatchID INT;

SELECT 
    BatchCode, 
    MaterialID, 
    COUNT(*) AS DuplicateCount
FROM MaterialInventory
GROUP BY BatchCode, MaterialID
HAVING COUNT(*) > 1;

---------------------------------------------------------------------------

BEGIN TRANSACTION;

-- 1. Pause the inventory-deduction trigger
DISABLE TRIGGER Trigger_UpdateMaterialRemaining ON ProductionMaterialUsage;

-- 2. Backfill BatchID safely
UPDATE t
SET t.BatchID = s.BatchID
FROM ProductionMaterialUsage AS t
INNER JOIN MaterialInventory AS s
    ON  LTRIM(RTRIM(t.BatchCode)) = LTRIM(RTRIM(s.BatchCode))
    AND t.MaterialID = s.MaterialID
WHERE t.BatchID IS NULL;

-- 3. Re-enable the trigger for future live transactions
ENABLE TRIGGER Trigger_UpdateMaterialRemaining ON ProductionMaterialUsage;

COMMIT TRANSACTION;

------------------------------------------------------------

-- test

SELECT * FROM MaterialInventory WHERE BatchID = 105;
SELECT * FROM ProductionMaterialUsage WHERE BatchID = 105;
EXEC sp_help 'ProductionMaterialUsage';


INSERT INTO ProductionMaterialUsage(ProductionOrderID, BatchID, QuantityUsed, MaterialID)
VALUES (5, 105, 200, 573);

-------------------------------------------------------------------------------------------------------------------------------------------------------------
--correcting mispelled column name 'InititalQuantity' -> 'InitialQuantity'

EXEC sp_rename 'dbo.MaterialInventory.InititalQuantity', 'InitialQuantity', 'COLUMN';
-------------------------------------------------------------------------------------------
-- correcting discrepencies in initialquanity, remainingquantity, and used quantity cols

SELECT *
FROM MaterialInventory
WHERE RemainingQuantity < 0;

SELECT TOP 20
    m.BatchID,
    m.MaterialID,
    m.InitialQuantity,
    m.RemainingQuantity AS CurrentRemaining,
    ISNULL(SUM(u.QuantityUsed), 0) AS TotalUsedInUsageTable,
    m.InitialQuantity - ISNULL(SUM(u.QuantityUsed), 0) AS TrueCalculatedRemaining
FROM MaterialInventory AS m
LEFT JOIN ProductionMaterialUsage AS u
    ON m.BatchID = u.BatchID
   AND m.MaterialID = u.MaterialID
WHERE m.RemainingQuantity < 0
GROUP BY m.BatchID, m.MaterialID, m.InitialQuantity, m.RemainingQuantity;

DISABLE TRIGGER Trigger_UpdateMaterialRemaining ON ProductionMaterialUsage;

UPDATE MaterialInventory
SET RemainingQuantity = 0
WHERE RemainingQuantity < 0;

ALTER TABLE MaterialInventory
ADD CONSTRAINT CK_MaterialInventory_RemainingNonNegative
CHECK (RemainingQuantity >= 0);

ENABLE TRIGGER Trigger_UpdateMaterialRemaining ON ProductionMaterialUsage;

SELECT * FROM ProductionMaterialUsage;
SELECT * FROM MaterialInventory;

--===========================================================================================

-- Scenario-3
-- Preventing same machine to be assigned to multiple projects at the same time

CREATE TRIGGER Check_MachineSchedule
ON ProductionOrders
AFTER INSERT, UPDATE
AS 
BEGIN

	IF EXISTS(
		SELECT 1 FROM Inserted AS I
		INNER JOIN
		ProductionOrders AS P
		ON
		I.AssignedMachineID = P.AssignedMachineID
		AND
		I.ProductionID <> P.ProductionID
		WHERE
		I.Status NOT IN ('Completed', 'Canceled')
		-- this is the overlap logic
		-- 1. the order's START is before the existing order's END
		AND
		(I.ScheduledStartDate < P.ScheduledEndDate
		-- 2. the new order's END is after the existing order's START
		AND
		I.ScheduledEndDate > P.ScheduledStartDate)
		)
		
		BEGIN
		
			-- if a conflict is found, raise an error and cancel the operation
			RAISERROR('Schedule Conflict: The assigned machine is already occupied during this time period',16,1)
			ROLLBACK TRANSACTION
			RETURN

		END

END

-- test

SELECT * FROM ProductionOrders WHERE ProductionID = 170;

INSERT INTO ProductionOrders(
							ProductionCode,
							CustomerID,
							ComponentToProduce,
							QuantityToProduce,
							OrderDate,
							ScheduledStartDate,
							ScheduledEndDate, 
							[Status],
							AssignedMachineID,
							PlantID)
			VALUES(
					1001,
					38,
					'Component E6',
					88,
					'2023-12-19 12:20:00.000',
					'2024-10-02 01:30:00.000',
					'2024-10-02 14:30:00.000',
					'Scheduled',
					35,
					'P1');

EXEC sp_help 'ProductionOrders';
EXEC sp_help 'Machines';

SELECT MAX(ScheduledEndDate) FROM ProductionOrders;

INSERT INTO ProductionOrders(
							ProductionCode,
							CustomerID,
							ComponentToProduce,
							QuantityToProduce,
							OrderDate,
							ScheduledStartDate,
							ScheduledEndDate, 
							[Status],
							AssignedMachineID,
							PlantID)
			VALUES(
					1001,
					38,
					'Component E6',
					88,
					'2026-12-19 12:20:00.000',
					'2027-10-02 01:30:00.000',
					'2028-10-02 14:30:00.000',
					'Scheduled',
					35,
					'P1');

--===========================================================================================

-- Scenario-4

CREATE TABLE MaterialLowStockLog(
			LogID INT PRIMARY KEY IDENTITY(1,1),
			MaterialID INT NOT NULL,
			MaterialName NVARCHAR(100),
			MaterialGrade NVARCHAR(50),
			AlertTriggerQuantity DECIMAL(10,2), -- how was much left when triggered 
			QuantityToOrder DECIMAL(10,2), -- the new calculated col
			AlertDate DATETIME DEFAULT GETDATE()
			);

SELECT * FROM MaterialInventory;
SELECT * FROM RawMaterials;

CREATE TRIGGER Trigger_LowStock
ON MaterialInventory
AFTER INSERT, UPDATE
AS
BEGIN

	INSERT INTO MaterialLowStockLog(
									MaterialID, 
									MaterialName, 
									MaterialGrade, 
									AlertTriggerQuantity,
									QuantityToOrder)
	SELECT I.MaterialID, M.MaterialName, M.MaterialGrade, I.RemainingQuantity, (4000-I.RemainingQuantity) 
	FROM Inserted AS I
	INNER JOIN
	RawMaterials AS M
	ON
	I.MaterialID = M.RawMaterialID
	WHERE I.RemainingQuantity < 500

END

-- test-1

SELECT * FROM MaterialLowStockLog;
SELECT * FROM MaterialInventory;


INSERT INTO
MaterialInventory(BatchCode,
				  MaterialID,
				  SupplierID,
				  ReceivedDate,
				  InitialQuantity,
				  RemainingQuantity,
				  Unit)
VALUES('RM-0001',
		2320,
		2,
		'2026-05-13',
		400.00,
		400.00,
		'kg');

-- test-2

UPDATE MaterialInventory
SET RemainingQuantity = 400
WHERE BatchID = 3;

SELECT * FROM MaterialLowStockLog;

-- Fixing remaining inconsistencies
ALTER TABLE dbo.ProductionMaterialUsage
WITH CHECK
ADD CONSTRAINT FK_ProductionMaterialUsage_MaterialInventory
    FOREIGN KEY (BatchID)
    REFERENCES dbo.MaterialInventory(BatchID);

ALTER TABLE dbo.MaterialLowStockLog
WITH CHECK
ADD CONSTRAINT FK_MaterialLowStockLog_RawMaterials
    FOREIGN KEY (MaterialID)
    REFERENCES dbo.RawMaterials(RawMaterialID);

