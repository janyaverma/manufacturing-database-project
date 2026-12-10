# Business Requirements

The main goal of this project was to move manufacturing records from spreadsheets to a relational database and improve data quality, tracking and operational controls. The table below shows the original requirements and what I was able to implement.

| ID | Requirement | Status | My implementation and remaining work |
|---|---|---|---|
| BR01 | Give suppliers, material batches, machines, production orders and individual components unique IDs so they can be tracked. | Partial | I created primary keys for all 10 tables and linked orders to machines, materials, suppliers and inspections. The original codes are not always unique. Individual component IDs, separate customer-order records and accurate matching of all historical orders and batches are still missing. |
| BR02 | Maintain valid relationships between tables and prevent the use of unsuitable materials or unavailable machines. | Partial | I added 10 foreign keys, including the links from material usage to inventory and low-stock alerts to raw materials. The database does not yet check whether the selected material belongs to the selected batch, whether it is suitable for the order, or whether a machine is under maintenance. |
| BR03 | Clean inconsistent, duplicate, missing and invalid data while preserving historical records. | Partial | I standardized supplier names, units and production statuses, cleaned identifiers, converted dates and quantities, and added constraints. I kept the original source file unchanged. Some material grades, missing values, uncertain matches and stock balances still need review. |
| BR04 | Prevent machine double-booking and production with insufficient materials, and maintain inventory levels. | Partial | I created triggers to check scheduling conflicts, update stock when material usage is inserted or updated, and record low-stock alerts. Stock is not reserved or checked when an order is first created. Existing scheduling conflicts and stock differences remain unresolved. Usage deletions and simultaneous transactions need further work and testing. |
| BR05 | Limit machine operators to their assigned machines, supervisors to their production lines, and procurement staff to supplier pricing. | Not implemented | I stored employee roles in the `Employees` table but did not implement role-based access control (RBAC), user permissions or row-level access restrictions. Supplier pricing is not stored. |
| BR06 | Automate monthly reports on OEE, machine efficiency, material consumption by line, supplier defect rates and supplier quality. | Not implemented | I implemented database triggers and CSV exports, but did not create monthly KPI queries, scheduled reports or supplier scorecards. |

## Data needed for reporting

The following reports would require additional data or further cleaning before they could be calculated reliably.

| Metric | Data needed / current limitation |
|---|---|
| Overall Equipment Effectiveness (OEE) | Availability × Performance × Quality. Requires planned production time, actual running time, ideal cycle time, total units produced and good units produced. The current data does not adequately capture these inputs. |
| Machine efficiency | Requires a clear definition of efficiency and actual output, running time or standard capacity. Planned schedules and quantities do not measure actual performance. |
| Material consumption by production line | Requires accurate usage quantities, consumption dates and production-line details. The database stores plants and machines but not production lines or usage timestamps. |
| Supplier defect rate and quality scorecard | Requires received/inspected quantities and defects linked to each supplier, as well as scoring rules. A failed production inspection does not necessarily mean that the supplier provided defective material. |

See [Database Design](database_design.md) for the implementation details and validation results.
