# Data Dictionary

## 1. Source files

| Source | Records | Description |
|---|---:|---|
| `data/raw/raw.csv` | 10,000 | Original CSV with 27 columns (`ABC_10000.csv`). It combines different types of manufacturing records in one table without a reliable unique ID for each row. |
| `data/raw/employees_raw.txt` | 15 | Employee names and job roles. |

I kept the original CSV unchanged. The course description mentions a `Notes` column, but the actual CSV does not contain it. Some unrelated notes appear in `InspectorName`.

## 2. Source-to-target mapping

This table shows how I mapped each source column to the final database, including the main changes I made during cleaning. Section 3 lists the final database columns. See [Database Design](database_design.md) for migration limitations.

| Source field | Meaning | Target / treatment |
|---|---|---|
| `SupplierID` | Supplier code | Not migrated as a column because the same code could refer to different supplier names. |
| `SupplierName` | Supplier company | `Suppliers.SupplierName`; cleaned different spellings of supplier names, then matched suppliers to inventory. |
| `RawMaterialBatchID` | Material delivery/batch code | `MaterialInventory.BatchCode`; first seven characters. |
| `MaterialName` | Material type/name | `RawMaterials.MaterialName`; distinct name-grade pairs. |
| `MaterialGrade` | Material grade or specification | `RawMaterials.MaterialGrade`; kept with the material name; different names for equivalent grades were not standardized. |
| `InitialQuantity` | Received quantity | `MaterialInventory.InitialQuantity`; removed currency symbols, commas and spaces, then converted through `FLOAT` to decimal. |
| `Unit` | Batch measurement unit | `MaterialInventory.Unit`; standardized unit names. |
| `ReceiveDate` | Batch receipt date | `MaterialInventory.ReceivedDate`; `TRY_CONVERT` style 105. |
| `MachineID` | Source machine code | Not migrated as a column because the source code did not reliably identify machines. |
| `MachineName` | Machine name, often beginning with a plant code | `Machines.MachineName` (removed plant prefix and extra spaces), `Machines.PlantID` (first two characters). |
| `MachineType` | Equipment category | `Machines.MachineType`; trimmed. |
| `LastMaintenanceDate` | Last recorded service time/date | `Machines.LastMaintenanceDate`; kept the latest valid date for each machine name, type and plant combination. |
| `CustomerOrderID` | External customer order code | Not migrated as a column because one code could refer to multiple customer names. |
| `CustomerName` | Ordering customer | `Customers.CustomerName`; kept distinct names and matched customers to production orders. |
| `OrderDate` | Customer order date/time | `ProductionOrders.OrderDate`; used date style 105 first and style 110 if conversion failed. |
| `ProductionOrderID` | Source work-order code | `ProductionOrders.ProductionCode`; standardized separators and kept the last four characters. |
| `ComponentToProduce` | Name of component to be produced | `ProductionOrders.ComponentToProduce`. |
| `QuantityToProduce` | Planned component count | `ProductionOrders.QuantityToProduce`; rounded up with `CEILING`, then converted to `INT`. |
| `ScheduledStart` | Planned production start | `ProductionOrders.ScheduledStartDate`; style 105. |
| `ScheduledEnd` | Planned production end | `ProductionOrders.ScheduledEndDate`; style 105. |
| `Status` | Production state | `ProductionOrders.Status`; standardized `Cancelled` and `Rework Complete`; changed orders with failed inspections to `Rework Required`. |
| `MaterialUsedBatchID` | Consumed batch code | `ProductionMaterialUsage.BatchCode`; matched inventory to obtain `MaterialID` and later the integer `BatchID`. |
| `QuantityUsed` | Recorded material consumption | `ProductionMaterialUsage.QuantityUsed`; decimal value; missing quantities remain NULL. |
| `QualityCheckID` | Source inspection code | `QualityChecks.QualityCheckCode`; excluded records with missing inspection codes. |
| `CheckTimestamp` | Inspection date/time | `QualityChecks.CheckTimeStamp`; style 105, nullable. |
| `Result` | Inspection outcome | `QualityChecks.Result`; `Passed`, `Failed` or NULL. |
| `InspectorName` | Inspector name (also contains unrelated notes) | matched `Employees.FullName` to obtain `QualityChecks.InspectorID`. No separate notes column was created. |

I mapped `FullName` and `Role` from the employee file directly to the corresponding columns in `Employees`.

## 3. Final database tables

**Notation:** `PK` = primary key, `FK` = foreign key, `NN` = NOT NULL (required value), `NULL` = missing value allowed, `UQ` = unique constraint. All primary keys are automatically generated integers (`INT IDENTITY(1,1)`) and cannot be NULL. An asterisk (`*`) marks columns treated as nullable because the scripts do not specify otherwise; this still needs to be checked in the live database. Row counts come from the processed CSVs and include test records. They do not necessarily represent unique real-world events.

### `Suppliers` — 6 rows

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `SupplierID` | INT | PK | Automatically generated supplier ID. |
| `SupplierName` | VARCHAR(50) | NN | Standardized supplier name. |

### `Customers` — 98 rows

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `CustomerID` | INT | PK | Automatically generated customer ID. |
| `CustomerName` | VARCHAR(100) | NN | Customer name. |

### `RawMaterials` — 5,031 rows

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `RawMaterialID` | INT | PK | Automatically generated material ID. |
| `MaterialName` | NVARCHAR(50) | NN | Material type/name. |
| `MaterialGrade` | NVARCHAR(50) | NULL | Grade or specification. |

UQ: (`MaterialName`, `MaterialGrade`).

### `Machines` — 56 rows

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `MachineID` | INT | PK | Automatically generated machine ID. |
| `MachineName` | NVARCHAR(50) | NN | Machine name after removing the recognized plant prefix. |
| `MachineType` | NVARCHAR(50) | NULL | Equipment category. |
| `PlantID` | NVARCHAR(10) | NN | Plant code extracted from source machine name. |
| `LastMaintenanceDate` | DATE | NULL | Latest valid maintenance date for the machine group; does not store maintenance start and end times. |

### `ProductionOrders` — 2,216 rows

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `ProductionID` | INT | PK | Automatically generated production order row ID. |
| `ProductionCode` | NVARCHAR(20) | NN | Shortened source work-order code; not unique. |
| `ComponentToProduce` | NVARCHAR(255) | NN | Component name; not a unique ID for each produced item. |
| `QuantityToProduce` | INT | NN | Planned quantity of components. |
| `OrderDate` | DATETIME | NN | Customer order date/time. |
| `ScheduledStartDate` | DATETIME | NN, CHECK | Planned start; must be at or after `OrderDate`. |
| `ScheduledEndDate` | DATETIME | NN, CHECK | Planned end; must be at or after `ScheduledStartDate`. |
| `Status` | NVARCHAR(50) | NN, CHECK | Production order state. |
| `CustomerID` | INT | NN, FK → `Customers.CustomerID` | Ordering customer. |
| `AssignedMachineID` | INT | NULL, FK → `Machines.MachineID` | Assigned equipment, if known. |
| `PlantID` | VARCHAR(10) | NULL* | Plant copied from the matched machine during migration. |

Allowed statuses: `Scheduled`, `In Progress`, `Completed`, `On Hold`, `Canceled`, `Rework Required`, `Rework Completed`, `Quoted`, `Pending Materials`.

### `MaterialInventory` — 9,919 rows

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `BatchID` | INT | PK | Automatically generated inventory batch row ID. |
| `BatchCode` | NVARCHAR(50) | NULL* | Shortened source batch code; not unique. |
| `MaterialID` | INT | NN, FK → `RawMaterials.RawMaterialID` | Material definition. |
| `SupplierID` | INT | NN, FK → `Suppliers.SupplierID` | Supplier company. |
| `ReceivedDate` | DATE | NN | Recorded receipt date. |
| `InitialQuantity` | DECIMAL(10,2) | NN | Received quantity; renamed from `InititalQuantity`. |
| `RemainingQuantity` | DECIMAL(10,2) | NULL, CHECK | Stored remaining stock; cannot be negative when present. Historical balances still need to be checked. |
| `Unit` | NVARCHAR(10) | NN, CHECK | Measurement unit for batch quantities. |

Allowed units: `kg`, `m`, `pcs`, `ft`, `sq_ft`, `lb`. Only unit names were standardized; quantities were not converted between units.

### `ProductionMaterialUsage` — 123,477 rows

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `UsageID` | INT | PK | Automatically generated material usage ID. |
| `ProductionOrderID` | INT | NN, FK → `ProductionOrders.ProductionID` | Related production order. |
| `BatchCode` | NVARCHAR(10) | NULL* | Original text batch reference, kept by renaming the old `BatchID` column. |
| `QuantityUsed` | DECIMAL(10,2) | NULL | Recorded consumption quantity; NULL is unknown, not necessarily zero. |
| `MaterialID` | INT | NULL*, FK → `RawMaterials.RawMaterialID` | Material ID, which can also be obtained from the inventory batch. |
| `BatchID` | INT | NULL*, FK → `MaterialInventory.BatchID` | Integer ID of the inventory batch. |

### `Employees` — 15 rows

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `EmployeeID` | INT | PK | Automatically generated employee ID. |
| `FullName` | NVARCHAR(100) | NN | Employee name. |
| `Role` | NVARCHAR(50) | NN | Employee job role; does not control database access. |

### `QualityChecks` — 646 rows

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `QualityCheckID` | INT | PK | Automatically generated inspection ID. |
| `QualityCheckCode` | NVARCHAR(100) | NN | Source inspection code; not unique. |
| `CheckTimeStamp` | DATETIME | NULL | Recorded inspection date/time. |
| `InspectorID` | INT | NN, FK → `Employees.EmployeeID` | Inspecting employee. |
| `ProductionOrderID` | INT | NN, FK → `ProductionOrders.ProductionID` | Inspected production order. |
| `Result` | NVARCHAR(10) | NULL*, CHECK | Inspection outcome (`Passed` or `Failed` when non-null). |

### `MaterialLowStockLog` — 2 rows

| Column | Data type | Constraints | Description |
|---|---|---|---|
| `LogID` | INT | PK | Automatically generated alert ID. |
| `MaterialID` | INT | NN, FK → `RawMaterials.RawMaterialID` | Material for which the alert was created. |
| `MaterialName` | NVARCHAR(100) | NULL* | Material name copied at alert creation. |
| `MaterialGrade` | NVARCHAR(50) | NULL* | Material grade copied at alert creation. |
| `AlertTriggerQuantity` | DECIMAL(10,2) | NULL* | Batch balance at alert creation (below 500). |
| `QuantityToOrder` | DECIMAL(10,2) | NULL* | Suggested replenishment quantity: 4000 minus batch balance. |
| `AlertDate` | DATETIME | NULL*, DEFAULT GETDATE() | Date and time when the alert was created. |

The log does not store the batch ID or unit. Its quantities refer to an affected batch, not the total stock of a material. Quantities in different units should not be added together.
