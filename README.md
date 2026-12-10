# Manufacturing Database Creation, Data Migration & Automation

## Overview

A guided data engineering and relational database project that migrates manufacturing operational data from a flat, spreadsheet-based dataset to Microsoft SQL Server. The project focuses on data modeling, data cleaning, migration, referential integrity and database-level operational automation.

## Business Problem

The manufacturing company manages supplier, inventory, machine, production order and quality inspection records through spreadsheets. Unreliable identifiers, inconsistent values, redundant records and disconnected relationships make data difficult to validate and trace. Limited scheduling and inventory controls also increase the risk of machine double-booking and insufficient stock. Unrestricted data access and manual reporting are additional business concerns.

The objective is to centralize these records in a relational database and introduce enforceable relationships, validation rules and automated operational controls. See the [business requirements](docs/business_requirements.md) for the complete requirements and implementation status.

## Dataset

| Source | Description |
|---|---|
| [`raw.csv`](data/raw/raw.csv) | 10,000 records and 27 fields covering suppliers, raw material batches, machines, customers, production orders, material usage and quality inspections. Originally supplied as `ABC_10000.csv`. |
| [`employees_raw.txt`](data/raw/employees_raw.txt) | 15 employee records containing names and roles. |

Original source files are retained separately from the [processed table exports](data/processed/). See the [data dictionary](docs/data_dictionary.md) for field definitions and source-to-target mappings.

## Implementation

- **Database design:** Decomposed the flat dataset into ten related operational tables, using integer surrogate primary keys, foreign keys, appropriate data types and validation constraints.
- **Data cleaning and migration:** Profiled source identifiers, standardized selected supplier names, units, statuses, dates and quantities, and migrated records using T-SQL transformations and joins. Unreliable supplier, customer and machine identifiers were replaced with generated keys.
- **Business rules and automation:** Implemented database triggers for scheduling conflicts, inventory adjustments, quality failures and low-stock alerts.
- **Testing and validation:** Used test DML to exercise operational controls and reviewed exported data for key uniqueness, referential consistency, missing values and inventory reconciliation.
- **Data export and backup:** Implemented SQL-based CSV exports using `bcp` and created a SQL Server database backup.

## Database Design

**Database:** `data_manage_auto_project`  
**Final operational schema:** 10 tables, 10 primary keys and 10 foreign keys, including two foreign keys added after the original migration.

![Final manufacturing database ER diagram](assets/er_diagram_v2.svg)

The schema separates master data from production orders, inventory batches, consumption records, quality inspections and low-stock alerts. `ProductionMaterialUsage` connects production orders to inventory batches, enabling order-level material traceability where source mappings are reliable.

## Operational Automation

| Control | Implemented behavior |
|---|---|
| Machine scheduling | Checks overlapping schedules on the same machine during applicable order inserts and updates. |
| Inventory management | Adjusts remaining stock on material usage inserts and updates and rejects negative balances. |
| Quality inspection | Changes the linked production order status to `Rework Required` when a failed inspection is inserted. |
| Low-stock monitoring | Logs inventory below 500 units and suggests a replenishment quantity based on a target of 4,000 units. Both values are project-defined. |

## Validation and Limitations

The supplied processed exports contain 141,466 rows across ten tables, including retained test records. Review of these exports found no duplicate primary keys or unmatched non-null references across the ten final relationships. However, 5,492 inventory balances differ from initial quantity minus aggregated known consumption, and 52,759 consumption records lack a quantity. Ambiguous source identifiers and migration joins limit historical accuracy.

Full historical reconciliation, maintenance-window validation, material suitability and reservation controls, role-based access control (RBAC), automated KPI reporting and comprehensive concurrency testing remain outstanding. See [database design](docs/database_design.md) for technical findings and [business requirements](docs/business_requirements.md) for requirement coverage.

## Technology Stack

- Microsoft SQL Server (T-SQL)
- SQL Server Management Studio (SSMS) 19
- SQL Server `bcp` utility for CSV exports
- Git and GitHub for version control and publication

## Repository Structure

```text
├── assets/                 # Initial and final ER diagrams
├── data/
│   ├── raw/                # Original source files
│   └── processed/          # Operational table CSV exports
├── database/               # Local SQL Server backup (Git-ignored)
├── docs/
│   ├── business_requirements.md
│   ├── data_dictionary.md
│   ├── database_design.md
│   └── project_brief.md
├── sql/
│   ├── 01_db_&_schema_creation.sql
│   ├── 02_data_cleaning_&_migration.sql
│   ├── 03_auto_mech_&_rules.sql
│   └── 04_export_processed_data.sql
├── .gitignore
└── README.md
```

## Setup and Execution

**Prerequisites:** A compatible SQL Server instance, SSMS, and permissions to create databases, tables, constraints and triggers. CSV export additionally requires `bcp`, appropriate server permissions and writable output paths.

The SQL scripts document an interactive development workflow rather than a verified, repeatable deployment pipeline. Use a fresh, disposable database and review statements individually; the scripts contain exploratory queries, hard-coded constraint names, deletes, reseeds and test DML.

1. Create `data_manage_auto_project` using [01 — database and schema creation](sql/01_db_%26_schema_creation.sql). Execute database creation as a separate batch, select the database and create tables in dependency order. Skip exploratory drop statements that do not apply to a fresh database.
2. Import `data/raw/raw.csv` into `dbo.raw` with text-based staging columns (the migration expects `NVARCHAR(MAX)` for the raw fields), and import the employee file into `dbo.employees_raw`, preserving headers and source values.
3. Review and execute the intended schema alterations, cleaning and migration statements in [02 — data cleaning and migration](sql/02_data_cleaning_%26_migration.sql). Resolve instance-specific constraint names and distinguish final statements from intermediate experiments.
4. Apply the final trigger definitions and operational rules in [03 — automation and rules](sql/03_auto_mech_%26_rules.sql), including the two final foreign keys (usage-to-inventory and low-stock-to-material). Verify constraints and isolate test DML from historical data.
5. Optionally run [04 — processed data export](sql/04_export_processed_data.sql) after configuring local export and backup paths. This script temporarily enables `xp_cmdshell`; review its security implications and ensure it is disabled afterward.

A local `.bak` file can be restored using SSMS as an alternative to reconstruction, provided it is refreshed after schema changes and is compatible with the target SQL Server version. Database backups are excluded from Git by `.gitignore`. The processed CSV files are available for offline inspection without a running SQL Server instance.

## Documentation

| Document | Description |
|---|---|
| [Project Brief](docs/project_brief.md) | Business context, objectives, scope and deliverables. |
| [Business Requirements](docs/business_requirements.md) | Requirements, implementation status and reporting feasibility. |
| [Data Dictionary](docs/data_dictionary.md) | Source mappings, column definitions, data types and constraints. |
| [Database Design](docs/database_design.md) | Schema, design decisions, migration, automation and validation findings. |

## Project Status

**Completed within the delivered scope.** Database design, source data migration, operational automation, testing, exports and documentation have been completed. The project demonstrates the core database engineering workflow; it is not a production-ready manufacturing system or a fully reconciled historical database.

## Acknowledgements

This project is based on a guided project from the Data Analytics Mentorship Program (DAMP) by CampusX.
