# logistics-db-project
# Delivery & Logistics Management System

Database course project: a MySQL database for a delivery company that handles orders, driver assignments, routes, cash-on-delivery (COD) collection and payments. A Python notebook connects to it and produces reports and charts.

## Repository structure

```
logistics-db-project/
├── sql/
│   ├── 01_database.sql      # Database, 9 tables, constraints and sample data (Part B)
│   ├── 02_views.sql         # 3 views (Part C)
│   ├── 03_procedures.sql    # 4 stored procedures (Part C)
│   ├── 04_triggers.sql      # 3 triggers (Part C)
│   ├── 05_testing.sql       # Data checks and automated tests (18 tests)
│   └── 0_full_database.sql  # All-in-one: schema, data, views, procedures, triggers
├── python/
│   ├── CSDL_Final.ipynb     # Main notebook (Google Colab or local Jupyter)
│   ├── csdl_final.py        # Same code exported as a script
│   └── requirements.txt
├── outputs/
│   ├── csv/                 # 8 exported result tables
│   └── image/               # 7 charts (PNG)
└── report/                  # Final report and ERD
```

## Requirements

- **MySQL 8.0.16 or later.** The scripts use the `utf8mb4_0900_ai_ci` collation and enforced `CHECK` constraints, so they do not run on MariaDB or older XAMPP builds.
- Python 3.9+ with the packages in `python/requirements.txt` (`mysql-connector-python`, `pandas`, `matplotlib`, `ipython`).

## Database

### Tables

| Table | Description |
|---|---|
| `customer` | Customers (individuals and shops) who create orders |
| `staff` | Company staff; creates orders and assignments |
| `driver` | Drivers, region and availability (`Available` / `Busy` / `Offline`) |
| `route` | Route legs with origin, destination, distance and estimated time (minutes) |
| `orders` | Delivery orders: addresses, receiver, shipping fee, COD amount, status |
| `order_route` | Many-to-many link between orders and routes, ordered by `route_sequence` |
| `assignment` | Driver assignments per order, with start/end time and result |
| `cod_collection` | COD collected from receivers (partial or full) |
| `payment` | `Customer` = shipping fee paid by the customer; `Driver` = COD remitted by the driver |

Order status: `Pending` → `In Transit` → `Delivered`, or `Cancelled`.

### Sample data

| Table | Rows | Required |
|---|---|---|
| customer | 20 | ≥ 20 |
| staff | 10 | ≥ 10 |
| driver | 12 | ≥ 10 |
| route | 15 | ≥ 15 |
| orders | 45 (20 Delivered, 10 In Transit, 10 Pending, 5 Cancelled) | ≥ 40 |
| order_route | 86 | – |
| assignment | 40 | – |
| cod_collection | 60 (partial and full) | ≥ 50 |
| payment | 51 | – |

Sample data is inserted directly in its final state. The stored procedures and triggers are demonstrated in `05_testing.sql`.

### Views

| View | Purpose |
|---|---|
| `v_order_summary` | One row per order: customer, staff, current driver, route path, fees, COD collected, remaining and COD status |
| `v_monthly_shipping_revenue` | Orders, shipping fees (cancelled excluded) and COD collected per month |
| `v_driver_performance` | Orders handled, successful / failed deliveries, success rate and average delivery time per driver |

### Stored procedures

| Procedure | Purpose |
|---|---|
| `sp_assign_driver(order_id, driver_id, staff_id, assigned_date)` | Checks that the order and driver are available, creates the assignment, sets the order to `In Transit` and the driver to `Busy` |
| `sp_monthly_cod_report(year, month)` | Returns COD collected in a month (used by the Python notebook) |
| `sp_complete_delivery(assignment_id, result, failure_reason)` | Records a completed or failed delivery and releases the driver |
| `sp_cancel_order(order_id, cancel_reason)` | Cancels an order and any active assignment, and releases the driver |

### Triggers

| Trigger | Purpose |
|---|---|
| `trg_cod_before_insert` | Rejects COD for cancelled or non-COD orders, and amounts above the remaining COD |
| `trg_cod_after_insert` | Recalculates total COD; when it reaches `cod_amount` and delivery is completed, sets the order to `Delivered` |
| `trg_payment_before_insert` | Validates payments, e.g. rejects customer payments above the shipping fee |

## How to run

### 1. Create the database

**Option A – one file (recommended).** Run `0_full_database.sql`, which drops any existing `delivery_logistics` database and builds everything in one step:

```bash
cd sql
mysql -u root -p < 0_full_database.sql
```

**Option B – separate scripts.** Run the four scripts in order, from MySQL Workbench (File → Open SQL Script → Execute) or the command line:

```bash
cd sql
mysql -u root -p < 01_database.sql
mysql -u root -p < 02_views.sql
mysql -u root -p < 03_procedures.sql
mysql -u root -p < 04_triggers.sql
```

Option B must be run on a fresh database, because the tables are created without `IF NOT EXISTS`. To rebuild, run `DROP DATABASE IF EXISTS delivery_logistics;` first.

### 2. Run the tests

```bash
mysql -u root -p --table < 05_testing.sql
```

Expected result: **18/18 tests PASS (ALL TESTS PASSED)**. Test records are removed at the end, so the sample data is unchanged.

### 3. Run the Python notebook

Set `MODE` in the first code cell of `python/CSDL_Final.ipynb`:

- **`cloud`** (recommended for grading): open the notebook in a hosted Google Colab session and run all cells. It installs MySQL, downloads the SQL files from this repository (`REPO`, `REF`) and builds a temporary database. Nothing needs to be installed locally.
- **`local`**: first create the database (step 1), then run the notebook in Jupyter or a Colab local runtime. It connects to `127.0.0.1:3306`, database `delivery_logistics`, user `root` (change `LOCAL_*` if needed) and prompts for the password.

Or run the script version locally:

```bash
cd python
pip install -r requirements.txt
python csdl_final.py      # MODE = "local" in the file
```

The notebook validates the sample data, queries the three views, calls `sp_monthly_cod_report`, checks that view, procedure and table totals agree, and writes the charts and CSV files to `outputs/` (plus `logistics_outputs.zip`).

## Outputs

**Charts** (`outputs/image/`): monthly order volume, order status, shipping fees, monthly COD, COD status, driver performance, payment status.

**CSV** (`outputs/csv/`): sample data counts, order summary, monthly shipping revenue, monthly COD report, COD reconciliation, driver performance, customer payment status, management KPIs.

## Documents

## Documents

- **Final Report:** [Delivery & Logistics Database Project](report/)
- **Entity-Relationship Diagram (ERD):** [ERD.png](report/ERD.png)
