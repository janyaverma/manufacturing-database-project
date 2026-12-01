# Business Requirements

## Objective

Design and implement a relational database for a manufacturing company producing industrial machinery components. Migrate existing operational data while preserving historical accuracy, improving data integrity and traceability, and enabling controlled production scheduling, secure access, and automated reporting.

## BR01 — Unique Identification and Traceability

- Ensure unique identification of suppliers, raw material batches, machines, production orders, and individual manufactured components.
- Enable traceability from manufactured components to their production orders, machines, raw material batches, suppliers, and quality inspections, where supported by the available data.

## BR02 — Relational Integrity

- Establish and enforce valid relationships between suppliers, inventory, machines, customer orders, production orders, material consumption, and quality inspections.
- Prevent production orders from referencing nonexistent machines or material batches, using unsuitable material grades, or being scheduled during machine unavailability due to maintenance.

## BR03 — Data Standardization and Validation

- Identify and resolve duplicate, missing, invalid, inconsistent, and ambiguous records during migration.
- Standardize identifiers, material grades (e.g., `SS-304` and `Stainless 304`, where equivalent), units of measurement (e.g., `Kg` and `KG`), and other inconsistent values.
- Enforce appropriate data types, constraints, and validation rules to prevent invalid future entries.
- Preserve the original source data, document significant cleaning decisions, and reconcile migrated records against the source.

## BR04 — Production Scheduling and Inventory Control

- Prevent overlapping production schedules for the same machine.
- Prevent the creation of production orders when available inventory is insufficient for the required raw materials.
- Maintain accurate inventory balances based on material receipts and consumption.

## BR05 — Role-Based Access Control (RBAC)

- Restrict machine operators to production tasks assigned to their machines.
- Restrict line supervisors to production schedules for their respective lines.
- Restrict supplier pricing information to authorized procurement personnel.
- Protect sensitive customer, financial, and operational information through least-privilege access.

## BR06 — Reporting and Automation

Enable automated, consolidated monthly reporting for:

- Overall Equipment Effectiveness (OEE).
- Machine efficiency.
- Raw material consumption rates by production line.
- Supplier defect rates and quality scorecards.

Define the calculation, reporting granularity, and data requirements for each metric before implementation.
