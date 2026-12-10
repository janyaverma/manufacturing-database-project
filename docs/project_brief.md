# Project Brief

## Background

A manufacturing company that produces industrial machinery components manages its supplier, inventory, machine, production and quality inspection records using spreadsheets. This makes it difficult to maintain consistent data, track materials and orders, prevent scheduling conflicts and generate reliable reports.

## Objective

My goal was to design a relational database, clean and migrate the existing data, and automate common operations using SQL. This is a guided project from the Data Analytics Mentorship Program (DAMP) by CampusX.

## What I did

- Studied the business requirements and explored the source data.
- Designed and created `data_manage_auto_project` using Microsoft SQL Server, T-SQL and SQL Server Management Studio (SSMS).
- Cleaned, transformed and migrated supplier, customer, material, machine, production, inventory, usage, employee and inspection data into related tables.
- Created primary keys, foreign keys and validation constraints to improve data integrity.
- Implemented triggers for machine scheduling checks, inventory updates, failed quality inspections and low-stock alerts.
- Exported the processed tables as CSV files and created a database backup.

The main dataset (`data/raw/raw.csv`) contains 10,000 records and 27 columns. A separate file (`data/raw/employees_raw.txt`) contains 15 employee records. The final database has 10 tables, 10 primary keys and 10 foreign keys. The exported data also includes records created while testing the database.

## Deliverables

| Deliverable | Location |
|---|---|
| Original and processed data | `data/raw/`, `data/processed/` |
| Database and schema creation | `sql/01_db_&_schema_creation.sql` |
| Data cleaning and migration | `sql/02_data_cleaning_&_migration.sql` |
| Database rules and triggers | `sql/03_auto_mech_&_rules.sql` |
| CSV export and backup | `sql/04_export_processed_data.sql` |
| Database backup | `database/data_manage_auto_project.bak` |
| Initial and final ER diagrams | `assets/er_diagram_v1.svg`, `assets/er_diagram_v2.svg` |
| Documentation | [Business Requirements](business_requirements.md), [Data Dictionary](data_dictionary.md), [Database Design](database_design.md) |

## Project status

I completed the main database design, migration, trigger implementation and data export work. Some historical data and inventory balances still need to be checked and corrected. Individual component tracking, maintenance availability checks, stock reservation at order creation, role-based access control and automated KPI reporting were not completed.

This is a learning and portfolio project, not a production-ready system. I used the SQL scripts step by step during development; they are not a tested automatic setup process. The final foreign key changes need to be reflected in the saved SQL and backup. Backup restoration and full database testing remain unverified.
