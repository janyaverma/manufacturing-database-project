# Database Design

## 1. Overview and ER diagram

I created `data_manage_auto_project` in Microsoft SQL Server. Instead of keeping all operational data in one flat table, I divided it into related tables for suppliers, customers, materials, machines, production, inventory, material usage, employees, quality checks and low-stock alerts.

The final database contains 10 tables, 10 primary keys and 10 foreign keys.

![Final manufacturing database ER diagram](../assets/er_diagram_v2.svg)

Version 1 shows my initial design. Version 2 shows the final schema after the changes made during migration and automation.

## 2. Tables and their purpose

| Table | What one row is intended to represent |
|---|---|
| `Suppliers` | One standardized supplier name |
| `Customers` | One distinct customer name, not a customer order |
| `RawMaterials` | One material name and grade combination |
| `Machines` | One machine name, type and plant combination |
| `ProductionOrders` | One production order |
| `MaterialInventory` | One received material batch record |
| `ProductionMaterialUsage` | One material batch usage entry for a production order |
| `Employees` | One employee |
| `QualityChecks` | One quality inspection record |
| `MaterialLowStockLog` | One low-stock alert for an affected inventory row |

Primary keys uniquely identify database rows. However, because some source identifiers are unreliable and joins can create multiple matches, unique database IDs do not guarantee that each row represents a distinct real-world order, batch or inspection.

## 3. Table relationships

I used foreign keys to connect related tables. Each parent record can have zero or many child records. In the table below, `1` means a child record must reference a parent, while `0..1` means the reference can be NULL.

| Parent key | Foreign key in child table | Child to parent |
|---|---|---|
| `Customers.CustomerID` | `ProductionOrders.CustomerID` | 1 |
| `Machines.MachineID` | `ProductionOrders.AssignedMachineID` | 0..1 |
| `Suppliers.SupplierID` | `MaterialInventory.SupplierID` | 1 |
| `RawMaterials.RawMaterialID` | `MaterialInventory.MaterialID` | 1 |
| `ProductionOrders.ProductionID` | `ProductionMaterialUsage.ProductionOrderID` | 1 |
| `RawMaterials.RawMaterialID` | `ProductionMaterialUsage.MaterialID` | 0..1* |
| `MaterialInventory.BatchID` | `ProductionMaterialUsage.BatchID` | 0..1* |
| `ProductionOrders.ProductionID` | `QualityChecks.ProductionOrderID` | 1 |
| `Employees.EmployeeID` | `QualityChecks.InspectorID` | 1 |
| `RawMaterials.RawMaterialID` | `MaterialLowStockLog.MaterialID` | 1 |

\* These columns were added without an explicit NULL or NOT NULL declaration. I have treated them as nullable based on the SQL scripts; this still needs to be checked in the live database. No cascading update or delete rules are defined.

`ProductionMaterialUsage` acts as a linking table between production orders and material batches because an order can use multiple batches, and a batch can be used for multiple orders.

## 4. Design decisions

- **Primary keys:** I used automatically generated integer IDs (`IDENTITY`) as surrogate keys because several IDs in the source data did not uniquely identify suppliers, customers or machines. I removed those unreliable code columns from the target tables. Batch, production and inspection codes are retained but are not unique.
- **Separate tables:** I separated material details from inventory batches and added a unique constraint on `MaterialName` and `MaterialGrade` together. This prevents duplicate combinations but does not identify differently written grades with the same meaning.
- **Data types:** I used `INT` for IDs and planned component counts, `DECIMAL(10,2)` for material quantities, `DATE` or `DATETIME` for dates, and `VARCHAR` or `NVARCHAR` for text. Supplier and customer names and the production plant code use `VARCHAR`.
- **Validation:** I added CHECK constraints for production statuses, date order, inspection results, inventory units and non-negative remaining stock. These checks do not reject NULL where the column allows it. Positive usage quantities, suitable materials and matching plant IDs are not separately checked.
- **Repeated information:** `PlantID` is stored in both machines and production orders. Material usage stores both `BatchID` and `MaterialID`, although the batch already identifies the material. These values could become inconsistent. The design reduces repeated data, but I have not established that every table is in third normal form (3NF).
- **Low-stock alerts:** I created a separate log table to save material details and stock quantity at the time of an alert. It does not store the batch ID or unit.

See the [Data Dictionary](data_dictionary.md) for all columns, data types and constraints.

## 5. Data cleaning and migration

I imported the source files into `raw` and `employees_raw` in SQL Server. I also created a working copy called `Dummy` so I could clean data without changing the original source file. I populated the main tables first, followed by tables that depend on them through foreign keys.

| Area | What I did and its limitations |
|---|---|
| Suppliers, customers and machines | I used cleaned supplier names, distinct customer names and machine name/type/plant combinations instead of unreliable source IDs. When loading production orders, I matched machine name and type without plant, which can result in incorrect or multiple matches. |
| Batch and production codes | I kept the first seven characters of batch codes and the last four characters of production codes after standardizing production-code separators. Shortening codes can cause different original codes to become identical. |
| Dates and quantities | I used SQL conversion functions to convert text to dates and numbers. Mixed date formats can still be ambiguous. Maintenance and receipt dates no longer include time, and orders with invalid date sequences were filtered out. |
| Material usage | I joined source data to production orders using the shortened code, schedule, quantity and component, then joined inventory using batch codes. I assumed that the recorded usage quantity applied to all materials matched to a batch code. This can create extra usage rows and overstate consumption. I did not create a source-row mapping or a separate log of rejected records. |
| Remaining inventory | I calculated `InitialQuantity - QuantityUsed`, used initial quantity where remaining stock was NULL, and set negative balances to zero to keep the original initial quantities unchanged. My initial update did not sum all usage rows for each batch, so this did not fully correct historical balances. |
| Batch references | I renamed the old text `BatchID` in material usage to `BatchCode`, added an integer `BatchID`, and filled it using the batch code and material ID. I temporarily disabled the inventory trigger inside a transaction during this update. The lookup columns are not unique, so some matches may be ambiguous. |
| Quality checks | I joined inspections to orders using multiple fields and matched inspector names to employees. Rows with missing inspection codes or no matching records were excluded. Some inspection dates and results are still NULL. The CSV has no separate `Notes` column; unrelated notes in `InspectorName` were not migrated. |

I kept the original raw CSV. The higher number of rows in the processed tables does not prove that every original record was migrated correctly.

## 6. Database rules and automation

I implemented four triggers in `sql/03_auto_mech_&_rules.sql` to automate common database operations. The final inventory trigger is the corrected version defined using `ALTER TRIGGER`.

### Quality inspection status

`UpdateProductionStatus_OnFail` runs after an INSERT into `QualityChecks`. If a result is `Failed`, it changes the linked production order's status to `Rework Required`. I also updated existing failed orders once.

It does not handle inspection result updates or restore the order status after a successful reinspection. The scheduling trigger can also reject the resulting order update.

### Inventory updates

`Trigger_UpdateMaterialRemaining` runs after an INSERT or UPDATE on `ProductionMaterialUsage`. It sums the old and new usage quantities by batch and material and updates the corresponding remaining stock. For an update, the calculation is:

```text
New remaining stock = Current remaining stock + Old usage - New usage
```

The trigger rejects changes that would result in negative stock. The CHECK constraint on remaining stock may reject the update before the trigger's custom error is raised.

It does not handle DELETE operations or reserve inventory when a production order is created. Missing quantities or balances and incorrect batch-material combinations can also affect the calculation.

### Machine scheduling

`Check_MachineSchedule` runs after an INSERT or UPDATE on `ProductionOrders`. It checks for overlapping time slots on the same machine for orders being inserted or updated whose status is not `Completed` or `Canceled`.

The overlap condition is:

```sql
new.Start < existing.End AND new.End > existing.Start
```

This allows one positive-duration job to start when another ends. Existing orders used for comparison are not filtered by status. The trigger does not correct earlier scheduling conflicts, check maintenance periods or guarantee that simultaneous scheduling requests cannot conflict.

### Low-stock alerts

`Trigger_LowStock` runs after an INSERT or UPDATE on `MaterialInventory`. If an affected batch has less than 500 units remaining, it adds a record to `MaterialLowStockLog` and calculates the suggested reorder quantity:

```text
Quantity to order = 4000 - RemainingQuantity
```

I chose 500 as the low-stock threshold and used 4000 as the target quantity for this project. The same values apply across different measurement units. Repeated updates can create repeated alerts. This is a log, not an automatic notification or purchase order system.

Triggers can roll back rejected changes. I have not completed testing for all transaction cases or simultaneous requests.

## 7. Data export and backup

I used a cursor, a temporary view, `bcp` and `xp_cmdshell` in `sql/04_export_processed_data.sql` to export the processed tables as CSV files. I also created a full database backup. The script includes a step to disable `xp_cmdshell` after export.

The export requires SQL Server permissions, the command-line utility and correct local file paths. Exports are not scheduled automatically, and the script does not verify every export's success. Backup restoration has not been tested as part of the documented validation.

The SQL scripts contain the steps I took while developing the database, including manual imports, exploratory queries, generated constraint names, deletions, identity reseeding, trigger changes and test statements. They should be reviewed and executed step by step on a separate database, not rerun directly on an existing database. The export script also temporarily enables operating system commands through SQL Server, so its permissions and paths need to be checked before reuse.

## 8. Testing and limitations

I used test records during development to check scheduling, material usage and low-stock alerts. Additional AI-assisted checks of the exported CSVs (141,466 rows across 10 tables) identified the following results. These are checks of the exported data, not live SQL Server tests.

| Check | Result |
|---|---|
| Duplicate primary keys | None found |
| Non-NULL foreign key references with no matching parent | None found across all 10 relationships, including the two added later |
| Usage material not matching its inventory batch | None found |
| Negative stored stock balances | None found |
| Stored balances different from initial stock minus total known usage | 5,492 batches |
| Negative balances if calculated using total known usage | 5,422 batches |
| Extra inventory rows sharing the same batch code and material ID | 125 rows beyond the distinct pairs |
| Missing usage quantities | 52,759 records |
| Missing inspection dates and results | 289 dates and 268 results |
| Test data still present | A material usage insert, a future production order and a low-stock inventory insert; two alert records were exported |

For these checks, blank fields and fields containing only NUL characters were treated as missing. To compare inventory balances, usage quantities were grouped by integer `BatchID` and summed. Missing quantities were ignored, and batches without known usage were treated as having zero usage for this comparison only. The values were compared to two decimal places. This is not proof of actual historical consumption, and the differences cannot all be attributed to the original data.

### Final foreign key changes

I added two foreign keys after the initial migration and automation work:

- `FK_ProductionMaterialUsage_MaterialInventory`: connects `ProductionMaterialUsage.BatchID` to `MaterialInventory.BatchID`.
- `FK_MaterialLowStockLog_RawMaterials`: connects `MaterialLowStockLog.MaterialID` to `RawMaterials.RawMaterialID`.

The exported data satisfies both relationships. I have not documented a live check of whether both constraints are enabled and trusted by SQL Server. The saved SQL scripts and any retained backup need to include these changes.

### Remaining improvements

My main priorities for future improvements would be to fix uncertain source matches, reconcile historical inventory balances, separate test records from actual data, and make the migration easier to rerun safely. I would also make usage references mandatory where appropriate and consider a combined foreign key on batch and material ID (or remove the repeated material ID) to prevent inconsistent references.

Further testing is needed for transaction failures and simultaneous operations. Maintenance scheduling, stock reservations, role-based access and monthly KPI reports remain incomplete. See [Business Requirements](business_requirements.md).
