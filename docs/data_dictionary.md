# Data Dictionary

## 1. Source dataset

| Attribute | Description |
| --- | --- |
| File | `raw.csv` |
| Format | CSV |
| Records | 10,000 (excluding header) |
| Fields | 27 |
| Scope | Supplier, raw material inventory, machine, customer order, production, material consumption and quality inspection data |
| Granularity | Combined operational records containing attributes from multiple manufacturing entities. A unique business-level row grain has not yet been established. |

Sections 1–2 document the original, uncleaned dataset. Section 3 documents the initial target schema. The supplied course file is `ABC_10000.csv`, referred to in the project as `raw.csv`. The supplied CSV contains 10,000 records and 27 fields; it has no separate `Notes` column.

## 2. Source field definitions

### 2.1 Suppliers and raw materials

| Field | Description | Source example |
| --- | --- | --- |
| `SupplierID` | Identifier of the supplier providing the raw material. | `S-04` |
| `SupplierName` | Name of the supplier. | `PlasticPro Inc.` |
| `RawMaterialBatchID` | Identifier of a specific raw material delivery or batch. | `RM-0001-A` |
| `MaterialName` | Name or type of raw material. | `PVC Pellets` |
| `MaterialGrade` | Grade or specification of the raw material. | `Type 1` |
| `InitialQuantity` | Quantity of raw material originally received in the batch. | `4,466` |
| `Unit` | Unit of measurement for the batch quantity. | `KG` |
| `ReceiveDate` | Date on which the raw material batch was received. | `13-05-2025` |

### 2.2 Machines and maintenance

| Field | Description | Source example |
| --- | --- | --- |
| `MachineID` | Identifier of the machine associated with a production job. | `M-301` |
| `MachineName` | Name of the machine, which may include a plant identifier. | `P1-Robotic Welder 1` |
| `MachineType` | Category of manufacturing equipment. | `Welder` |
| `LastMaintenanceDate` | Last recorded maintenance or service date of the machine; may include a time. | `01-03-2025 10:55` |

### 2.3 Customer and production orders

| Field | Description | Source example |
| --- | --- | --- |
| `CustomerOrderID` | Identifier of the customer order associated with production. | `C-500` |
| `CustomerName` | Name of the customer who placed the order. | `Customer 10` |
| `OrderDate` | Date the customer placed the order; may include a time. | `09-05-2025 21:52` |
| `ProductionOrderID` | Identifier of the production job or work order. May include a plant prefix, such as `P1` or `P2`. | `P1-25-1001` |
| `ComponentToProduce` | Name or designation of the component to be manufactured. | `Component D3` |
| `QuantityToProduce` | Planned production quantity for the work order. | `844` |
| `ScheduledStart` | Planned start date and time of the production job. | `18-05-2025 01:21` |
| `ScheduledEnd` | Planned end date and time of the production job. | `19-05-2025 00:21` |
| `Status` | Recorded status of the production order. | `Scheduled` |

### 2.4 Material consumption

| Field | Description | Source example |
| --- | --- | --- |
| `MaterialUsedBatchID` | Identifier of the raw material batch consumed for the production order. | `RM-0002` |
| `QuantityUsed` | Recorded quantity of material consumed for the production order. | `874` |

### 2.5 Quality inspections

| Field | Description | Source example |
| --- | --- | --- |
| `QualityCheckID` | Identifier of the quality inspection. | `QC-202` |
| `CheckTimestamp` | Recorded date and time of the quality inspection. | `03-13-2025 03:04` |
| `Result` | Outcome of the quality inspection: `Passed` or `Failed`. | `Passed` |
| `InspectorName` | Name of the person performing the quality inspection. The source also contains unrelated notes in this field. | `John Doe` |

## 3. Target database schema

The following definitions reflect `01.sql` (v1), not a proposed corrected schema. `PK` = primary key, `FK` = foreign key, `UQ` = unique constraint, `IDENTITY` = generated integer using seed 1 and increment 1. Nullability is shown under standard SQL Server settings. The source-to-target mapping and cleaning rules are not finalized.

See [database design](database_design.md) for entity grains, relationships, table-level rules and unresolved design decisions.

### 3.1 `Suppliers`

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `SupplierID` | `INT` | PK, IDENTITY | Generated supplier identifier. |
| `SupplierCode` | `NVARCHAR(50)` | NOT NULL, UQ | Original supplier identifier after validated mapping. |
| `SupplierName` | `VARCHAR(50)` | NOT NULL | Supplier name. |

### 3.2 `Customers`

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `CustomerID` | `INT` | PK, IDENTITY | Generated identifier for the intended customer entity; grain unresolved. |
| `CustomerCode` | `NVARCHAR(50)` | NOT NULL, UQ | Intended source code from `CustomerOrderID`; mapping unresolved. |
| `CustomerName` | `VARCHAR(100)` | NOT NULL | Customer name. |

### 3.3 `RawMaterials`

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `RawMaterialID` | `INT` | PK, IDENTITY | Generated material identifier. |
| `MaterialName` | `NVARCHAR(50)` | NOT NULL | Material name or type. |
| `MaterialGrade` | `NVARCHAR(50)` | NULL | Material grade or specification. |

Composite unique constraint: (`MaterialName`, `MaterialGrade`).

### 3.4 `Machines`

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `MachineID` | `INT` | PK, IDENTITY | Generated machine identifier. |
| `MachineCode` | `NVARCHAR(50)` | NOT NULL, UQ | Original machine identifier after validated mapping. |
| `MachineName` | `NVARCHAR(50)` | NOT NULL | Machine name. |
| `MachineType` | `NVARCHAR(50)` | NULL | Machine category. |
| `PlantID` | `NVARCHAR(10)` | NOT NULL | Plant identifier; derivation requires validation. |
| `LastMaintenanceDate` | `DATE` | NULL | Last recorded service date (date only). |

### 3.5 `ProductionOrders`

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `ProductionID` | `INT` | PK, IDENTITY | Generated production-order identifier. |
| `ProductionCode` | `NVARCHAR(20)` | NOT NULL | Source production-order code. |
| `ComponentToProduce` | `NVARCHAR(255)` | NOT NULL | Component designation. |
| `QuantityToProduce` | `INT` | NOT NULL | Planned number of components. |
| `OrderDate` | `DATETIME` | NOT NULL | Customer order date and time. |
| `ScheduledStartDate` | `DATETIME` | NOT NULL, CHECK | Scheduled production start. |
| `ScheduledEndDate` | `DATETIME` | NOT NULL, CHECK | Scheduled production end. |
| `Status` | `NVARCHAR(50)` | NOT NULL, CHECK | Recorded production status. |
| `CustomerID` | `INT` | NOT NULL, FK → `Customers.CustomerID` | Reference to the intended customer entity. |
| `AssignedMachineID` | `INT` | NULL, FK → `Machines.MachineID` | Reference to the assigned machine, if assigned. |

### 3.6 `MaterialInventory`

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `BatchID` | `INT` | PK, IDENTITY | Generated inventory batch identifier. |
| `BatchCode` | `NVARCHAR(50)` | NULL, UQ | Source batch code. |
| `MaterialID` | `INT` | NOT NULL, FK → `RawMaterials.RawMaterialID` | Reference to the material definition. |
| `SupplierID` | `INT` | NOT NULL, FK → `Suppliers.SupplierID` | Reference to the supplying organization. |
| `ReceivedDate` | `DATE` | NOT NULL | Date the material batch was received. |
| `InititalQuantity` | `DECIMAL(10,2)` | NOT NULL | Initial received quantity; existing DDL spelling. |
| `RemainingQuantity` | `DECIMAL(10,2)` | NOT NULL | Remaining batch quantity; derivation to be defined. |
| `Unit` | `NVARCHAR(10)` | NOT NULL | Unit of measurement for batch quantities. |

### 3.7 `ProductionMaterialUsage`

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `UsageID` | `INT` | PK, IDENTITY | Generated consumption-record identifier. |
| `ProductionOrderID` | `INT` | NOT NULL, FK → `ProductionOrders.ProductionID` | Reference to the production order. |
| `BatchID` | `INT` | NOT NULL, FK → `MaterialInventory.BatchID` | Reference to the consumed inventory batch. |
| `QuantityUsed` | `DECIMAL(10,2)` | NOT NULL | Recorded quantity consumed, in the corresponding batch unit subject to validation. |

### 3.8 `Employees`

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `EmployeeID` | `INT` | PK, IDENTITY | Generated employee identifier. |
| `FullName` | `NVARCHAR(100)` | NOT NULL | Employee name; source inspector identity mapping pending. |
| `Role` | `NVARCHAR(50)` | NOT NULL | Employee role; assignment rule pending. |

### 3.9 `QualityChecks`

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `QualityCheckID` | `INT` | PK, IDENTITY | Generated inspection identifier. |
| `QualityCheckCode` | `NVARCHAR(100)` | NOT NULL | Source inspection code. |
| `CheckTimeStamp` | `DATETIME` | NOT NULL | Recorded inspection date and time. |
| `InspectorID` | `INT` | NOT NULL, FK → `Employees.EmployeeID` | Reference to the inspecting employee. |
| `ProductionOrderID` | `INT` | NOT NULL, FK → `ProductionOrders.ProductionID` | Reference to the inspected production order. |
| `Result` | `NVARCHAR(10)` | NULL, CHECK | Inspection outcome: `Pass`, `Fail` or `NULL`. |
