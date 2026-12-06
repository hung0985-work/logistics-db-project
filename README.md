# Delivery & Logistics Management System

A database course project designed to manage the operations of a delivery and logistics company using MySQL. The system handles delivery orders, driver assignments, transportation routes, cash-on-delivery (COD) collections, and payments.

The project also includes a Python notebook that connects to the database, validates data consistency, and generates analytical reports and visualizations to support management decision-making.

## Repository Structure

```text
logistics-db-project/
├── sql/
│   ├── 01_database.sql       # Database, 9 tables, constraints and sample data
│   ├── 02_views.sql          # 3 analytical views
│   ├── 03_procedures.sql     # 4 stored procedures
│   ├── 04_triggers.sql       # 3 triggers
│   ├── 05_testing.sql        # Data validation and 18 automated tests
│   └── 0_full_database.sql   # All-in-one database setup
├── python/
│   ├── CSDL_Final.ipynb       # Main analytical notebook
│   ├── csdl_final.py          # Standalone Python script
│   └── requirements.txt      # Python dependencies
├── outputs/
│   ├── csv/                  # 8 exported result tables
│   └── image/                # 7 analytical charts (PNG)
├── report/
│   ├── ERD.png                # Entity-relationship diagram
│   └── [GROUP1]-Final_Report_Delivery_Logistics.pdf   # Project documentation (PDF)
└── README.md
```

## Requirements

- **MySQL 8.0.16 or later.** The SQL scripts use the `utf8mb4_0900_ai_ci` collation and enforced `CHECK` constraints. They are not compatible with MariaDB or older XAMPP builds.
- **Python 3.9 or later.** Required packages are listed in `python/requirements.txt`:
  - `mysql-connector-python`
  - `pandas`
  - `matplotlib`
  - `ipython`

For Google Colab execution, MySQL and the required Python packages are installed automatically by the notebook.

## Database

### Tables

The database consists of nine relational tables:

| Table | Description |
|---|---|
| `customer` | Customers, including individuals and shops, who create delivery orders |
| `staff` | Company staff responsible for creating orders and driver assignments |
| `driver` | Drivers, operating regions, and availability status (`Available`, `Busy`, or `Offline`) |
| `route` | Transportation route legs, including origin, destination, distance, and estimated travel time |
| `orders` | Delivery orders containing addresses, receiver information, shipping fees, COD amounts, and order status |
| `order_route` | Many-to-many relationship between orders and routes, ordered by `route_sequence` |
| `assignment` | Driver assignments for delivery orders, including start time, end time, and delivery result |
| `cod_collection` | Partial or full COD collections from receivers |
| `payment` | Customer shipping fee payments and driver COD remittances |

The main order lifecycle is:

```text
Pending → In Transit → Delivered
```

Eligible orders may also transition to `Cancelled`, subject to the implemented business rules.

### Sample Data

| Table | Sample Records | Minimum Required |
|---|---:|---:|
| `customer` | 20 | 20 |
| `staff` | 10 | 10 |
| `driver` | 12 | 10 |
| `route` | 15 | 15 |
| `orders` | 45 | 40 |
| `order_route` | 86 | — |
| `assignment` | 40 | — |
| `cod_collection` | 60 | 50 |
| `payment` | 51 | — |

The sample dataset includes 45 delivery orders distributed across four statuses:

| Order Status | Number of Orders |
|---|---:|
| Delivered | 20 |
| In Transit | 10 |
| Pending | 10 |
| Cancelled | 5 |
| **Total** | **45** |

The COD collection records include both partial and full collections.

Sample data is inserted directly in its final state. The behavior of the stored procedures and triggers is demonstrated separately in `05_testing.sql`.

### Views

| View | Purpose |
|---|---|
| `v_order_summary` | Provides one row per order, including customer, staff, current driver, route path, shipping fee, COD collected, remaining COD, and COD status |
| `v_monthly_shipping_revenue` | Summarizes monthly orders, shipping fees excluding cancelled orders, and collected COD amounts |
| `v_driver_performance` | Reports orders handled, successful and failed deliveries, delivery success rates, and average delivery times by driver |

### Stored Procedures

| Stored Procedure | Purpose |
|---|---|
| `sp_assign_driver(order_id, driver_id, staff_id, assigned_date)` | Validates order and driver availability, creates a driver assignment, updates the order to `In Transit`, and sets the driver to `Busy` |
| `sp_monthly_cod_report(year, month)` | Returns COD collection information for a specified month and is used by the Python notebook |
| `sp_complete_delivery(assignment_id, result, failure_reason)` | Records successful or failed delivery results and releases the assigned driver |
| `sp_cancel_order(order_id, cancel_reason)` | Cancels an eligible order and its active assignment, if applicable, and releases the assigned driver |

### Triggers

| Trigger | Purpose |
|---|---|
| `trg_cod_before_insert` | Rejects COD collections for cancelled or non-COD orders and prevents collections exceeding the remaining COD amount |
| `trg_cod_after_insert` | Recalculates total collected COD and updates the order to `Delivered` when the required COD amount has been collected and delivery has been completed |
| `trg_payment_before_insert` | Validates payment transactions, including preventing customer payments from exceeding the required shipping fee |

## How to Run

### 1. Create the Database

Two database setup options are available.

#### Option A — All-in-One Setup (Recommended)

Run `0_full_database.sql` to create the database, tables, constraints, sample data, views, stored procedures, and triggers in a single step.

> **Warning:** This script drops the existing `delivery_logistics` database before rebuilding it. All existing data in that database will be deleted.

Using the MySQL command line:

```bash
cd sql
mysql -u root -p < 0_full_database.sql
```

Alternatively, open `sql/0_full_database.sql` in MySQL Workbench and execute the entire script.

#### Option B — Separate SQL Scripts

Run the following scripts sequentially:

```bash
cd sql
mysql -u root -p < 01_database.sql
mysql -u root -p < 02_views.sql
mysql -u root -p < 03_procedures.sql
mysql -u root -p < 04_triggers.sql
```

The scripts can also be executed individually in MySQL Workbench using **File → Open SQL Script → Execute**.

This option must be executed on a fresh database because the tables are created without `IF NOT EXISTS`.

To rebuild an existing database, execute the following statement first:

```sql
DROP DATABASE IF EXISTS delivery_logistics;
```

### 2. Run the Automated Tests

After completing the database setup, run `05_testing.sql` to validate the implemented business rules, stored procedures, triggers, and data constraints.

From the `sql/` directory:

```bash
mysql -u root -p --table < 05_testing.sql
```

Alternatively, open `sql/05_testing.sql` in MySQL Workbench and execute the entire script.

Expected result:

```text
18/18 tests PASS
ALL TESTS PASSED
```

The testing script includes cleanup operations for temporary test records.

### 3. Run the Python Notebook

[![Open In Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/hung0985-work/logistics-db-project/blob/main/python/CSDL_Final.ipynb)

The main analytical notebook is available at:

[`python/CSDL_Final.ipynb`](python/CSDL_Final.ipynb)

The notebook supports two execution modes, configured through the `MODE` variable in the first code cell.

#### Cloud Mode — Google Colab (Recommended)

```python
MODE = "cloud"
```

Open the notebook in a hosted Google Colab session and select **Runtime → Run all**.

The notebook automatically:

1. Installs MySQL and the required dependencies.
2. Downloads the SQL scripts from this repository using the configured `REPO` and `REF` variables.
3. Creates and initializes a temporary MySQL database.
4. Connects to the database and validates the sample data.
5. Executes analytical queries and generates reports.
6. Exports result tables and visualizations.

No local MySQL installation or manual database setup is required.

#### Local Mode — Jupyter Notebook

```python
MODE = "local"
```

Complete the database setup in Step 1 before running the notebook locally.

The default connection configuration is:

| Parameter | Default Value |
|---|---|
| Host | `127.0.0.1` |
| Port | `3306` |
| Database | `delivery_logistics` |
| User | `root` |

Update the `LOCAL_*` configuration variables if your MySQL environment uses different connection settings.

The notebook prompts for the MySQL password during execution.

#### Standalone Python Script

The analytical workflow can also be executed as a standalone Python script.

Set `MODE = "local"` in `python/csdl_final.py`, then run:

```bash
cd python
pip install -r requirements.txt
python csdl_final.py
```

### 4. Analytical Workflow

The Python notebook and standalone script perform the following operations:

- Validate the sample dataset and record counts.
- Retrieve analytical results from the three database views.
- Execute the `sp_monthly_cod_report` stored procedure.
- Reconcile COD totals across database tables, views, and stored procedure results.
- Analyze delivery operations, shipping revenue, COD collections, driver performance, and customer payments.
- Calculate management KPIs.
- Export analytical results as CSV files and charts as PNG images.

The generated results are saved to `outputs/`. A compressed archive, `logistics_outputs.zip`, is also generated.

## Outputs

### Charts

The project generates seven analytical charts, available in [`outputs/image/`](outputs/image/):

| No. | Chart |
|---:|---|
| 1 | Monthly Order Volume |
| 2 | Order Status Distribution |
| 3 | Monthly Shipping Fees |
| 4 | Monthly COD Collections |
| 5 | COD Status Distribution |
| 6 | Driver Performance |
| 7 | Customer Payment Status |

### CSV Reports

The project exports eight analytical result tables, available in [`outputs/csv/`](outputs/csv/):

| No. | Report |
|---:|---|
| 1 | Sample Data Counts |
| 2 | Order Summary |
| 3 | Monthly Shipping Revenue |
| 4 | Monthly COD Report |
| 5 | COD Reconciliation |
| 6 | Driver Performance |
| 7 | Customer Payment Status |
| 8 | Management KPIs |

## Documents

- **Final Report:** [Delivery & Logistics Management System — Final Project Report](report/%5BGROUP1%5D-Final_Report_Delivery_Logistics.pdf)
- **Entity-Relationship Diagram (ERD):** [ERD.png](report/ERD.png)
