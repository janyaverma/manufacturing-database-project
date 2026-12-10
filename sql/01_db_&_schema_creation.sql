-- 1. creating and loading database

CREATE DATABASE data_manage_auto_project;

USE data_manage_auto_project;

-- 2. creating relations/tables

-- Suppliers Table

CREATE TABLE Suppliers(
	SupplierID INT PRIMARY KEY IDENTITY(1,1),
	SupplierCode NVARCHAR(50) NOT NULL UNIQUE,
	SupplierName VARCHAR(50) NOT NULL
);

SELECT * FROM Suppliers;

-- Customers Table

CREATE TABLE Customers(
	CustomerID INT PRIMARY KEY IDENTITY(1,1),
	CustomerCode NVARCHAR(50) NOT NULL UNIQUE,
	CustomerName VARCHAR(100) NOT NULL
);

SELECT * FROM Customers;

-- RawMaterials Table

CREATE TABLE RawMaterials(
	RawMaterialID INT PRIMARY KEY IDENTITY(1,1),
	MaterialName NVARCHAR(50) NOT NULL,
	MaterialGrade NVARCHAR(50) NULL,
	CONSTRAINT Unique_Material UNIQUE(MaterialName,MaterialGrade)
);

SELECT * FROM RawMaterials;

-- Machines Table

CREATE TABLE Machines(
	MachineID INT PRIMARY KEY IDENTITY(1,1),
	MachineCode NVARCHAR(50) NOT NULL UNIQUE,
	MachineName NVARCHAR(50) NOT NULL,
	MachineType NVARCHAR(50) NULL,
	PlantID NVARCHAR(10) NOT NULL,
	LastMaintenanceDate DATE NULL
);

SELECT * FROM Machines;

-- ProductionOrders Table

CREATE TABLE ProductionOrders(
	ProductionID INT PRIMARY KEY IDENTITY(1,1),
	ProductionCode NVARCHAR(20) NOT NULL,
	ComponentToProduce NVARCHAR(255) NOT NULL,
	QuantityToProduce INT NOT NULL,
	OrderDate DATETIME NOT NULL,
	ScheduledStartDate DATETIME NOT NULL,
	ScheduledEndDate DATETIME NOT NULL,
	[Status] NVARCHAR(50) NOT NULL,
	CustomerID INT NOT NULL,
	AssignedMachineID INT NULL,

	FOREIGN KEY (CustomerID) REFERENCES Customers(CustomerID),
	FOREIGN KEY (AssignedMachineID) REFERENCES Machines(MachineID),
	CONSTRAINT Check_Production_Status CHECK([Status] IN ('Scheduled','In Progress','Completed','On Hold','Canceled', 'Rework Required','Rework Completed', 'Quoted', 'Pending Materials')),
	CONSTRAINT Check_Order_Dates CHECK(ScheduledStartDate >= OrderDate), 
	CONSTRAINT Check_Scheduled_Sequence CHECK(ScheduledEndDate >= ScheduledStartDate)
);

SELECT * FROM ProductionOrders;

-- MaterialInventory Table

CREATE TABLE MaterialInventory(
	BatchID INT PRIMARY KEY IDENTITY(1,1),
	BatchCode NVARCHAR(50) UNIQUE,
	MaterialID INT NOT NULL,
	SupplierID INT NOT NULL,
	ReceivedDate DATE NOT NULL,
	InititalQuantity DECIMAL(10,2) NOT NULL,
	RemainingQuantity DECIMAL(10,2) NOT NULL,
	Unit NVARCHAR(10) NOT NULL,

	FOREIGN KEY (MaterialID) REFERENCES RawMaterials(RawMaterialID),
	FOREIGN KEY (SupplierID) REFERENCES Suppliers(SupplierID)

);

SELECT * FROM MaterialInventory;

-- ProductionMaterialUsage Table

CREATE TABLE ProductionMaterialUsage(
	UsageID INT PRIMARY KEY IDENTITY(1,1),
	ProductionOrderID INT NOT NULL,
	BatchID INT NOT NULL,
	QuantityUsed DECIMAL(10,2) NOT NULL,

	FOREIGN KEY (ProductionOrderID) REFERENCES ProductionOrders(ProductionID),
	FOREIGN KEY (BatchID) REFERENCES MaterialInventory(BatchID)
);

SELECT * FROM ProductionMaterialUsage;

-- Employees Table

CREATE TABLE Employees(
	EmployeeID INT PRIMARY KEY IDENTITY(1,1),
	FullName NVARCHAR(100) NOT NULL,
	[Role] NVARCHAR(50) NOT NULL
);

SELECT * FROM Employees;

-- QualityCheck Table
DROP TABLE QualityChecks;

CREATE TABLE QualityChecks(
	QualityCheckID INT PRIMARY KEY IDENTITY(1,1),
	QualityCheckCode NVARCHAR(100) NOT NULL,
	CheckTimeStamp DATETIME NULL,
	InspectorID INT NOT NULL,
	ProductionOrderID INT NOT NULL,
	Result NVARCHAR(10),

	FOREIGN KEY (ProductionOrderID) REFERENCES ProductionOrders(ProductionID),
	FOREIGN KEY (InspectorID) REFERENCES Employees(EmployeeID),
	CONSTRAINT Result CHECK(RESULT IN ('Passed','Failed'))
);

SELECT * FROM QualityChecks;

EXEC sp_help 'Machines';









