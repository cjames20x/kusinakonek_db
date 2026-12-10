# KusinaKonek

**A Database Management System for Multi-Branch Restaurant Inventory**

Project presented to the Faculty of the College of Computer and Information Sciences, Polytechnic University of the Philippines (Sta. Mesa, Manila), in partial fulfilment of the requirements for the degree Bachelor of Science in Computer Science. November 2026.

## Overview

KusinaKonek is a centralized inventory database for a local restaurant chain with several branches. It keeps every branch's ingredients, food supplies, and materials in one place, so staff can track stock, log deliveries and usage, watch expiration dates, and move stock between branches instead of buying more right away.

## Objectives

1. Provide a centralized database for the inventory records of all branches.
2. Let employees monitor ingredient and supply quantities at their assigned branch.
3. Record incoming deliveries, outgoing supplies, and other inventory transactions accurately.
4. Monitor low-stock items and expiration dates to prevent shortages and reduce food waste.
5. Let employees request and manage stock transfers between branches.
6. Generate inventory reports on stock levels, usage, and transaction history.

## Tech Stack

| Layer | Technology |
|---|---|
| Database | MySQL 8.0.16+ (needed for `CHECK` constraints) |
| Backend | Python (FastAPI) |
| Data format | JSON |
| Auth | JWT with role-based access control and branch isolation (`branch_id`) |
| Platform | Web-based, used in a browser |

## Database Design

| Table | Purpose |
|---|---|
| `branches` | The 5 restaurant branches |
| `users` | Employees, their roles, and their branch (`branch_id` is NULL for system admins) |
| `categories`, `items` | Item catalog with unit of measure, reorder threshold, and perishability |
| `branch_inventory` | Real-time total stock per branch and item |
| `suppliers` | Suppliers of deliveries |
| `inventory_batches` | Batches with expiration dates (FIFO/FEFO), plus supplier and invoice number |
| `stock_transfers`, `stock_transfer_items` | Branch-to-branch transfer requests and their items |
| `stock_transactions` | Audit ledger of every stock movement; `quantity_delta` is negative for usage, spoilage, and transfer out, and each transfer movement links to its transfer |

### Conventions

- Total stock per branch and item (`branch_inventory.total_quantity`) always equals the sum of its ledger entries and the sum of its batches.
- A transfer deducts stock from the source branch when it becomes `in_transit`, and adds it to the destination branch when it is `completed`.
- Quantities cannot go below zero, and a transfer cannot have the same source and destination branch.

## Roles

| Role | Main permissions |
|---|---|
| `admin` | Manage information across all branches |
| `branch_manager` | Oversee branch inventory, approve transfers, stock in and out |
| `inventory_staff` | Record deliveries (stock in), monitor inventory |
| `kitchen_staff` | View inventory and record usage (stock out) |

## Setup

1. Install MySQL 8.0.16 or newer.
2. Run the script. **It drops and recreates the `kusinakonek` database, so any existing data in it is deleted.**

   ```bash
   mysql -u root -p < kusinakonek_db.sql
   ```

   Or, from inside the `mysql>` prompt:

   ```sql
   SOURCE path/to/kusinakonek_db.sql;
   ```

3. Check it:

   ```sql
   USE kusinakonek;
   SHOW TABLES;   -- 10 tables
   ```

## Sample Data and Queries

The script loads 5 branches, 10 users, 10 items, 14 batches, 10 transfers, and 23 ledger transactions. It ends with 6 sample queries:

1. Login lookup
2. Stock levels of a branch
3. Low-stock alert
4. Batches expiring within 3 days
5. Inventory summary for any date range (set `@b`, `@i`, `@s`, and `@e`, where `@e` is the end date plus one day)
6. Pending transfer requests

## Planned API (FastAPI)

- `POST /api/v1/auth/login`
- `POST /api/v1/inventory/stock-in`
- `POST /api/v1/inventory/stock-out`
- `POST /api/v1/transfers/request`
- `PUT /api/v1/transfers/{transfer_id}/status`
- `GET /api/v1/branches/{branch_id}/alerts`
- `GET /api/v1/reports/inventory-summary`

## Authors

- Baptista, Nicko Adrian
- Delos Reyes, Ariane Joy
- Eustaquio, Christian James
- Paldeng, Jamesdale
