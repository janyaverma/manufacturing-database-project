# Project Brief

## 1. Background

A manufacturing company producing industrial machinery components currently manages its operational data through an Excel file, covering raw material inventory, suppliers, production schedules, machine maintenance, quality inspections, and customer orders.

As operations have expanded, the existing system has become inefficient and difficult to maintain.

## 2. Problem Statement

The existing data management system presents the following challenges:

- Duplicate, inconsistent, and invalid records.
- Inadequate unique identification and traceability.
- Lack of enforceable relationships between operational entities.
- Production scheduling conflicts and insufficient inventory validation.
- Unrestricted access to sensitive operational and financial information.
- Inefficient reporting and performance analysis.

## 3. Project Objectives

- Design a normalized relational database to centralize manufacturing data.
- Migrate existing data while preserving integrity and historical accuracy.
- Standardize data and enforce business rules.
- Improve operational traceability, scheduling, and inventory control.
- Implement role-based access control.
- Automate operational reporting and performance analysis.

## 4. Project Scope

The project covers the following business domains:

- Supplier management
- Raw material and inventory management
- Machine and maintenance management
- Customer order management
- Production planning and scheduling
- Material consumption
- Quality assurance

Technical activities include source data profiling, database design, data cleaning, migration, validation, security, automation, reporting, and testing.

## 5. Business Requirements

Detailed functional and operational requirements are documented in [business_requirements.md](business_requirements.md).

## 6. Expected Deliverables

- Relational database schema and entity-relationship diagram.
- Data cleaning and migration scripts.
- Database constraints and business rule enforcement mechanisms.
- Role-based access control implementation.
- Automated reporting processes.
- Data validation and testing results.
- Technical documentation.

## 7. Success Criteria

- Source data is migrated and reconciled without undocumented data loss.
- Entity and referential integrity are maintained.
- Supported business rules are enforced and tested.
- Unauthorized data access is restricted.
- Supported performance metrics are calculated accurately.
- Migration and reporting processes are reproducible.

## 8. Assumptions and Limitations

- The provided dataset represents the available historical operational data.
- Traceability and business rule enforcement depend on the availability and quality of source attributes.
- Performance metrics requiring unavailable data cannot be reliably calculated.
- Additional limitations and assumptions will be documented following source data profiling and requirements analysis.