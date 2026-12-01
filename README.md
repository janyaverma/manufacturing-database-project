# Manufacturing Database Creation, Data Migration & Automation

## Overview

A guided database and data engineering project focused on transitioning manufacturing operational data from spreadsheet-based management to a centralized relational database. The objective is to improve data integrity, traceability, scheduling, inventory control, security and reporting.

## Dataset

The source dataset (`raw.csv`, supplied as `ABC_10000.csv`) contains 10,000 records and 27 fields covering suppliers, raw material batches, machines, customer and production orders, material consumption and quality inspections. See the [data dictionary](docs/data_dictionary.md) for source and target definitions.

## Technology Stack

- Microsoft SQL Server (T-SQL)
- SQL Server Management Studio (SSMS) 19

## Repository Structure

Core paths relevant to the current database design and documentation:

```text
├── README.md
├── docs/
│   ├── project_brief.md
│   ├── business_requirements.md
│   ├── data_dictionary.md
│   ├── database_design.md
│   └── assets/
│       ├── er_diagram_v1.svg
│       └── er_diagram_v1.dot
└── sql/
    └── 01.sql
```

## Documentation

| Document | Description |
|---|---|
| [Project Brief](docs/project_brief.md) | Business context, scope, deliverables and success criteria. |
| [Business Requirements](docs/business_requirements.md) | Functional and operational requirements. |
| [Data Dictionary](docs/data_dictionary.md) | Source fields and implemented target column definitions. |
| [Database Design](docs/database_design.md) | ER diagram, relational schema, design decisions and limitations. |

## Project Status

**In development — initial schema creation completed.**

Completed stages: business understanding, source understanding and profiling, repository setup, database design and initial schema creation. Source identity resolution and schema validation remain open before migration.

The [schema creation script](sql/01.sql) defines nine tables, surrogate primary keys, eight foreign keys, unique constraints and initial validation checks. Data cleaning and transformation are the next stage, followed by migration and reconciliation, business rules, security, automation, reporting, testing and final documentation.

## Setup and Execution

1. Connect to a Microsoft SQL Server instance using SSMS with permission to create a database and tables.
2. Open `sql/01.sql`. Execute `CREATE DATABASE data_manage_auto_project;` first as a separate batch on a fresh instance where the database does not exist.
3. Select `data_manage_auto_project` as the active database and execute the table-creation statements in the supplied order (parent tables before dependent tables).
4. Review the created tables and constraints. The script is not designed for repeated execution against an existing schema; do not rerun it blindly.

No data migration, reconciliation or automated reporting results are available at this stage. Execution-based validation will be documented when performed.

## Acknowledgements

This project is based on a guided project from the Data Analytics Mentorship Program (DAMP) by CampusX.
