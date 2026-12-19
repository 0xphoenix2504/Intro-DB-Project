# Hospital Management Database

A MySQL 8 database for a hospital, built for the **Introduction to Databases** course project. The database enforces the hospital's rules itself, runs its daily operations as transactions, and answers a manager's questions with SQL reports.

![Schema diagram](docs/schema_diagram.png)

## Contents

- [Features](#features)
- [Repository structure](#repository-structure)
- [Requirements](#requirements)
- [Quick start](#quick-start)
- [Database design](#database-design)
- [Business rules](#business-rules)
- [Operations](#operations)
- [Reports](#reports)
- [Delete and update decisions](#delete-and-update-decisions)
- [Design notes](#design-notes)
- [Author](#author)

## Features

- 12 InnoDB tables with 1:1, 1:N and M:N relationships and a self-referencing table
- 15 business rules enforced by the database, not by the application
- 7 stored procedures and 10 triggers for rules that a `CHECK` constraint cannot express
- Transactions with row locking (`SELECT ... FOR UPDATE`), full rollback and partial rollback with `SAVEPOINT`
- Realistic sample data: 72 appointments, 12 admissions, 46 invoices over several months, with empty optional values, patients with no activity, and medications and rooms that were never used
- 26 manager reports: inner, left, right and self joins, subqueries up to three levels, window functions, grouping by month and category, ranking, missing records and Gold / Silver / Bronze classification

## Repository structure

```
.
├── sql/
│   ├── 01_schema.sql          Tables, keys, constraints (R1-R8)
│   ├── 02_rules.sql           Triggers and procedures (R9-R15)
│   ├── 03_data.sql            Sample data
│   ├── 04_rule_tests.sql      15 statements that must be rejected
│   ├── 05_operations.sql      10 operations and delete / update demos
│   └── 06_reports.sql         26 manager reports
├── docs/
│   ├── schema_diagram.png
│   ├── Hospital_DB_Business_Rules.pdf
│   └── Hospital_DB_Project_Report.pdf
└── README.md
```

## Requirements

- MySQL **8.0.16 or later** (older versions silently ignore `CHECK` constraints)
- InnoDB engine (default)

Check your version with `SELECT VERSION();`.

## Quick start

Run the scripts in order. `01_schema.sql` drops and recreates `hospital_db`, so it always starts from a clean database.

```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_rules.sql
mysql -u root -p < sql/03_data.sql
```

These three scripts must finish **with no errors**.

Or from the MySQL shell:

```sql
SOURCE sql/01_schema.sql
SOURCE sql/02_rules.sql
SOURCE sql/03_data.sql
```

### Running the demonstration scripts

The demonstration scripts change data, so **rebuild the database (01, 02, 03) before each one**.

| Script | How to run | Expected result |
|---|---|---|
| `04_rule_tests.sql` | `mysql --force -u root -p < sql/04_rule_tests.sql` | 15 errors, one per rule, and no `Query OK` |
| `05_operations.sql` | run block by block, in one session | 1 intended error (`Insufficient stock`) and 1 warning message (SAVEPOINT) |
| `06_reports.sql` | run query by query | 26 result sets |

Notes:

- In 05, the variables `@app` and `@inv` are shared between operations, so keep the same session.
- The `RESTRICT` example at the end of 05 is a comment. Run `DELETE FROM patients WHERE patient_id = 1;` by itself and it must fail.

## Database design

| Table | Purpose | Key / relationship |
|---|---|---|
| `departments` | Hospital departments | PK `department_id`; optional `head_doctor_id` -> `doctors` |
| `employees` | All staff | FK `department_id` (1:N); `manager_id` -> `employees` (self-reference) |
| `doctors` | Doctor data | **1:1** with `employees` (shared primary key) |
| `patients` | Patient records | `national_id` is unique |
| `rooms` | Rooms and bed capacity | `room_type`: General, Private, ICU |
| `appointments` | Outpatient visits | FK to `patients` and `doctors` |
| `admissions` | In-patient stays | FK to `patients`, `rooms`, `doctors` |
| `medications` | Drug catalog and stock | `category`, `unit_price`, `stock_qty` |
| `prescriptions` | Prescription header | FK to `patients` and `doctors` |
| `prescription_items` | Drugs in a prescription | **M:N** bridge, composite primary key |
| `billing_invoices` | Patient invoices | FK to `patients` |
| `payments` | Payments against invoices | FK to `billing_invoices` |

Relationship summary: 1:1 `employees` - `doctors`; 1:N `departments` - `employees`, `patients` - `appointments`, `billing_invoices` - `payments`; M:N `prescriptions` - `medications`; self-reference `employees.manager_id`.

## Business rules

| # | Rule | Enforced by |
|---|---|---|
| R1 | A patient's national ID is unique | `UNIQUE` + `NOT NULL` |
| R2 | A doctor cannot have two appointments at the same date and time | `UNIQUE (doctor_id, appointment_datetime)` |
| R3 | Appointment status is Scheduled, Completed or Cancelled | `ENUM` |
| R4 | Medication price and stock can never be negative | `CHECK` |
| R5 | Discharge is after admission (or empty while admitted) | `CHECK` |
| R6 | Prescribed quantity is greater than zero | `CHECK` + composite primary key |
| R7 | Every doctor is a registered employee, at most once | 1:1 shared primary key + foreign key |
| R8 | A department with employees cannot be deleted | `ON DELETE RESTRICT` |
| R9 | An employee cannot be their own manager | `BEFORE INSERT` and `BEFORE UPDATE` triggers |
| R10 | A room cannot hold more current patients than its capacity | Procedure `admit_patient` (transaction + row lock) and triggers |
| R11 | Medication cannot be dispensed beyond the stock | Procedure `dispense_medication` (transaction + row lock) and `CHECK` |
| R12 | Payments of an invoice cannot exceed its total | `BEFORE INSERT` / `UPDATE` triggers |
| R13 | A doctor has at most 20 active appointments per day | `BEFORE INSERT` / `UPDATE` triggers |
| R14 | An admitted patient cannot book an outpatient appointment | `BEFORE INSERT` trigger (2 tables) |
| R15 | A doctor prescribes only to patients they treat | `BEFORE INSERT` trigger (3 tables) |

R1-R9 use data types and constraints. R10-R15 depend on other rows or tables, which `CHECK` cannot see in MySQL, so they use triggers or transactions inside stored procedures.

## Operations

| # | Operation | Technique |
|---|---|---|
| 1 | Book an appointment | `INSERT`, rules R2, R13, R14 apply |
| 2 | Complete an appointment and create its invoice | `complete_appointment`, transaction on 2 tables |
| 3 | Pay part of an invoice | `INSERT`, rule R12 applies |
| 4 | Cancel an appointment | `UPDATE` |
| 5 | Admit a patient | `admit_patient`, row lock |
| 6 | Discharge a patient and bill the stay | `discharge_patient`, transaction on 2 tables |
| 7 | Dispense medication | `dispense_medication` |
| 8 | Prescription with no stock for one drug | `create_prescription`, **everything is rolled back** |
| 9 | Same prescription, second drug skipped | `create_prescription_partial`, **partial rollback** with `SAVEPOINT` |
| 10 | Raise the price by 10% of drugs prescribed more than 100 units | `UPDATE` based on a subquery |

`05_operations.sql` also shows what happens to child rows on `CASCADE`, `SET NULL`, `UPDATE CASCADE` and `RESTRICT`.

## Reports

`06_reports.sql` has 26 questions, each written in plain English above its query. Examples:

- Appointments with patient, doctor and department (inner joins)
- Departments with no employees, and rooms with nobody in them (left and right joins)
- Who manages each employee (self join)
- Medications priced above their category average (correlated subquery)
- Top 2 busiest doctors in each department (`DENSE_RANK`)
- Patients who never booked, medications never prescribed, rooms never used
- Gold, Silver and Bronze patients by total paid
- Patients treated by a Cardiology doctor (three levels of nesting)
- Outstanding balance of every unpaid invoice and its age

## Delete and update decisions

Every foreign key uses `ON UPDATE CASCADE`, so a changed key reaches all child rows. `ON DELETE` depends on whether the child has meaning without its parent.

| Parent -> Child | ON DELETE | Why |
|---|---|---|
| `departments` -> `employees` | RESTRICT | Staff must be reassigned first |
| `departments.head_doctor_id` -> `doctors` | SET NULL | A department stays if its head leaves |
| `employees` -> `employees` (manager) | SET NULL | The team stays with no manager |
| `employees` -> `doctors` | CASCADE | A doctor record needs its employee record |
| `patients` -> appointments, admissions, prescriptions, invoices | RESTRICT | Medical and financial history must be kept |
| `doctors` -> appointments, admissions, prescriptions | RESTRICT | A doctor with history is deactivated, not deleted |
| `rooms` -> `admissions` | RESTRICT | Past stays must point to a room |
| `prescriptions` -> `prescription_items` | CASCADE | Lines need their header |
| `medications` -> `prescription_items` | RESTRICT | A prescribed drug stays in the catalog |
| `billing_invoices` -> `payments` | RESTRICT | Money records must stay |

## Design notes

- **Self-managers:** a row inserted with an explicit `employee_id` can name itself as its manager, so R9 uses a trigger on both `INSERT` and `UPDATE`. A `CHECK` is not possible, because MySQL refuses it on a column used in a foreign key with `SET NULL`.
- **Cancelled slots:** the unique key on doctor and time also blocks re-booking a cancelled slot. To allow it, delete the cancelled row, or replace the key with a trigger.
- **Stock:** `add_prescription_line` locks the medication row, checks the stock and deducts it inside the caller's transaction, so two users cannot take the last box together.
- **Invoice status:** `billing_invoices` has no status column. Paid, partial and unpaid are calculated from `payments` in the reports.
- **Sample data:** `03_data.sql` must run after `02_rules.sql`, so every inserted row passes the triggers. Doctor 3 has exactly 20 appointments on 2026-11-02 to demonstrate R13.

## Author

**Eng. Abdelrahman**
