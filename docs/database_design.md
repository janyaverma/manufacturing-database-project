# Database Design

## 1. Design Overview

The initial relational schema (v1) centralizes manufacturing operational data in Microsoft SQL Server, using the database `data_manage_auto_project`. It separates master data from inventory, production, consumption and inspection records to reduce redundancy and support order- and batch-level traceability.

This document describes the DDL in [`01_db_&_schema_creation.sql`](../sql/01.sql). The schema contains nine tables and eight foreign keys. Migration, advanced business rules and execution-based validation are pending. Column definitions are documented in the [data dictionary](data_dictionary.md#3-target-database-schema).

## 2. Entities and Granularity

| Table | Intended row grain |
|---|---|
| `Suppliers` | One supplier |
| `Customers` | One intended customer record; source identity unresolved |
| `RawMaterials` | One material name and grade combination |
| `Machines` | One machine; source identity requires validation |
| `ProductionOrders` | One intended production order |
| `MaterialInventory` | One intended received material batch |
| `ProductionMaterialUsage` | One recorded order–batch consumption entry |
| `Employees` | One intended employee record |
| `QualityChecks` | One recorded inspection of a production order |

These are intended entity grains; generated primary keys guarantee row identity, not the uniqueness of the underlying business event. Source identity and deduplication rules must be validated before migration.

## 3. Entity-Relationship Diagram

![Initial manufacturing database ER diagram showing nine entities, primary keys, foreign keys and relationship multiplicities](/assets/er_diagram_v1.svg)

Multiplicity notation: `1` = exactly one, `0..1` = optional single record, `0..*` = zero or more records. The diagram shows declared foreign-key relationships, not all manufacturing business rules.

## 4. Relationships and Cardinality

| Parent (referenced key) | Child (foreign key) | Child → parent | Parent → children |
|---|---|---|---|
| `Customers.CustomerID` | `ProductionOrders.CustomerID` | 1 | 0..* |
| `Machines.MachineID` | `ProductionOrders.AssignedMachineID` | 0..1 | 0..* |
| `RawMaterials.RawMaterialID` | `MaterialInventory.MaterialID` | 1 | 0..* |
| `Suppliers.SupplierID` | `MaterialInventory.SupplierID` | 1 | 0..* |
| `ProductionOrders.ProductionID` | `ProductionMaterialUsage.ProductionOrderID` | 1 | 0..* |
| `MaterialInventory.BatchID` | `ProductionMaterialUsage.BatchID` | 1 | 0..* |
| `ProductionOrders.ProductionID` | `QualityChecks.ProductionOrderID` | 1 | 0..* |
| `Employees.EmployeeID` | `QualityChecks.InspectorID` | 1 | 0..* |

`ProductionMaterialUsage` resolves the many-to-many association between production orders and inventory batches. Multiple usage entries for the same order–batch pair are currently permitted; their event grain must be established during cleaning.

## 5. Relational Schema

`PK` = primary key; `FK` = foreign key (references in Section 4); `UQ` = unique constraint; `NULL` = nullable in the initial design. All other attributes are required. All primary keys are `INT IDENTITY(1,1)`.

```text
Suppliers (
    SupplierID [PK],
    SupplierCode [UQ],
    SupplierName
)

Customers (
    CustomerID [PK],
    CustomerCode [UQ],
    CustomerName
)

RawMaterials (
    RawMaterialID [PK],
    MaterialName,
    MaterialGrade [NULL]
)
    UQ (MaterialName, MaterialGrade)

Machines (
    MachineID [PK],
    MachineCode [UQ],
    MachineName,
    MachineType [NULL],
    PlantID,
    LastMaintenanceDate [NULL]
)

ProductionOrders (
    ProductionID [PK],
    ProductionCode,
    ComponentToProduce,
    QuantityToProduce,
    OrderDate,
    ScheduledStartDate,
    ScheduledEndDate,
    Status,
    CustomerID [FK],
    AssignedMachineID [FK, NULL]
)

MaterialInventory (
    BatchID [PK],
    BatchCode [UQ, NULL],
    MaterialID [FK],
    SupplierID [FK],
    ReceivedDate,
    InititalQuantity,
    RemainingQuantity,
    Unit
)

ProductionMaterialUsage (
    UsageID [PK],
    ProductionOrderID [FK],
    BatchID [FK],
    QuantityUsed
)

Employees (
    EmployeeID [PK],
    FullName,
    Role
)

QualityChecks (
    QualityCheckID [PK],
    QualityCheckCode,
    CheckTimeStamp,
    InspectorID [FK],
    ProductionOrderID [FK],
    Result [NULL]
)
```

## 6. Key Design Decisions

- **Surrogate keys:** Generated integer primary keys provide compact, stable internal identifiers. Original identifiers are retained as business codes for source reconciliation. Business-code uniqueness is enforced only where declared in the DDL; identity values do not replace source mapping.
- **Material master and inventory:** `RawMaterials` describes material specifications; `MaterialInventory` records individual batches, suppliers and quantities. This avoids repeating material definitions for each batch.
- **Consumption and quality:** Separate usage and inspection tables allow multiple records per production order without repeating order attributes.
- **Data types:** `NVARCHAR` supports Unicode for most textual attributes; supplier and customer names currently use `VARCHAR`. `DECIMAL(10,2)` stores material quantities, `INT` stores planned component counts, and temporal attributes use `DATE` or `DATETIME` as specified in the DDL.
- **Plant identification:** `Machines.PlantID` is a required attribute intended to be derived from validated source machine identifiers or names. Plant mapping and inconsistencies remain unresolved.

## 7. Implemented Integrity Constraints

| Constraint | Enforcement in v1 |
|---|---|
| Primary keys | Unique, non-null surrogate identifier in each table. |
| Foreign keys | Eight declared relationships; all required except `AssignedMachineID`. No cascading referential actions are specified. |
| Unique constraints | `SupplierCode`, `CustomerCode`, `MachineCode`, `BatchCode`, and the composite pair (`MaterialName`, `MaterialGrade`). |
| Production status | `Scheduled`, `In Progress`, `Completed`, `On Hold`, `Canceled`, `Rework Required`, `Rework Completed`, `Quoted`, `Pending Materials`. |
| Schedule sequence | `ScheduledStartDate >= OrderDate`; `ScheduledEndDate >= ScheduledStartDate`. |
| Inspection result | `Pass` or `Fail` when non-null; the check does not prohibit `NULL`. |

The constraints are declared in the SQL script. Their runtime behavior and migration compatibility have not been independently tested for this documentation.

## 8. Design Limitations and Pending Decisions

### Before migration

- **Source identity:** The source dictionary describes `CustomerOrderID` as an order identifier, not a customer identifier. All 14 distinct nonblank order codes are associated with multiple nonblank customer names in the supplied CSV (trimmed, case-sensitive comparison). Resolve the customer/customer-order grain and mapping before loading. Supplier and machine codes also have multiple associated name values; distinguish aliases from conflicting identities.
- **Business-code uniqueness:** `ProductionCode` and `QualityCheckCode` are not unique in v1. Raw production, inspection and batch identifiers repeat in the source. Determine whether records are duplicates, reused codes or distinct events before enforcing additional uniqueness. `BatchCode` is nullable in the DDL under standard SQL Server settings; decide whether missing codes are valid. Employee names alone are not reliable unique identifiers.
- **Validation:** Quantity sign and balance checks, unit standardization, required inspection results and appropriate date precision need review. `LastMaintenanceDate` is `DATE`, although source values may contain a time; `ReceivedDate` also has date-only precision. Resolve status/result mappings and missing required values before loading.
- **Historical preservation:** The supplied CSV has no separate `Notes` field; unstructured notes occur in `InspectorName`. Preserve them in the raw source and define a documented mapping or exception strategy. `RemainingQuantity` and `Role` have no direct source field; establish supported derivation or assignment rules. Do not fabricate values.
- **Naming:** `MaterialInventory.InititalQuantity` is the existing DDL spelling. A rename to `InitialQuantity` is recommended before migration; the current dictionary and relational schema intentionally retain the implemented name.

### Later implementation

- Overlapping schedules, maintenance availability, material suitability and inventory sufficiency require cross-row or cross-table rules, appropriate transaction handling and supporting data. The current date checks enforce only within-row sequencing.
- Individual component identifiers, maintenance intervals, production-line assignments, required material quantities, user-to-machine/line assignments and supplier pricing are not modeled in v1.
- Actual runtime, downtime, ideal cycle time, produced/good counts and supplier-attributed defects are not established by the current schema. Assess metric feasibility before implementing reporting; inspection failure is not automatically supplier defect evidence.

Resolve migration-blocking issues before loading data. Update this document and the dictionary when the DDL changes. See [business requirements](business_requirements.md) for the complete target scope.
