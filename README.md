# DVD Rental Database — SQL Capstone Project

A full end-to-end SQL capstone project built on the PostgreSQL DVD Rental Database,
demonstrating SQL skills across data definition, manipulation, querying,
and business intelligence visualization.

---

## Project Overview

This project simulates a real-world database workflow for a DVD rental store chain.
It covers the full data lifecycle — from creating and populating tables with proper
constraints, to writing optimized analytical queries, to delivering business dashboards
for store managers.

---

## Tech Stack

| Tool | Purpose |
|---|---|
| PostgreSQL | Primary database |
| pgAdmin | Query execution and database management |
| Metabase | Business intelligence and dashboarding |
| GitHub | Version control and project documentation |

---

## Project Structure
```
dvd-rental-sql-capstone/
│
├── scenario_1/
│   ├── create_new_customer.sql
│   ├── insert_customer.sql
│   ├── create_new_film.sql
│   ├── insert_film.sql
│   └── rental_payment_transaction.sql
│
├── scenario_2/
│   ├── create_new_film_staging.sql
│   ├── insert_new_film_staging.sql
│   ├── promote_film_to_production.sql
│   └── add_inventory_copies.sql
│
├── dql_analysis/
│   ├── top10_longest_movies.sql
│   ├── customers_rented_more_than_10.sql
│   ├── avg_rental_rate_by_rating.sql
│   ├── top5_cities_by_customers.sql
│   ├── revenue_by_staff.sql
│   ├── top10_most_rented_films.sql
│   ├── highest_spending_customer.sql
│   └── never_rented_films.sql
│
├── case_studies/
│   ├── case_study_1_customer_behavior.sql
│   └── case_study_2_film_performance.sql
│
├── results/
├── dashboards/
│   ├── movies_and_rentals.png
│   ├── staff_and_revenue.png
│   └── case_study.png
│
└── README.md
```

---

## Scenario 1 — Customer & Rental Pipeline (DDL/DML)

Simulates onboarding a new customer and processing their first rental end-to-end.

**Key techniques:**
- Temporary staging tables with `NOT NULL`, `CHECK`, and `DEFAULT` constraints
- Foreign key resolution via subqueries — no hardcoded IDs
- `RETURNING` clause for immediate ID capture post-insert
- Atomic `BEGIN / COMMIT` transaction block linking rental and payment
- `NOT EXISTS` availability check — NULL-safe alternative to `NOT IN`

**Verified records created:**

| Item | Value |
|---|---|
| Customer | Marcus Reyes — `customer_id = 601` |
| Film | The Quantum Paradox — `film_id = 1001` |
| Inventory | Store 1 — `inventory_id = 4584` |
| Rental | `rental_id = 16052` |
| Payment | `payment_id = 32101` — $4.99 |

---

## Scenario 2 — New Film Pipeline (DDL/DML)

Simulates adding a new film to the catalog through a staging-to-production workflow.

**Key techniques:**
- Staging table as a validation layer before production insert
- Language FK resolved dynamically via subquery
- Inventory distributed across multiple store locations

**Inventory added:**

| inventory_id | Store |
|---|---|
| 4598 | Store 1 |
| 4599 | Store 2 |
| 4600 | Store 2 |

---

## Section 2 — DQL Analysis

- CTEs over nested subqueries for readability and planner efficiency
- `LEFT JOIN` where zero-value records must be preserved
- `NOT EXISTS` over `NOT IN` for NULL safety
- `COUNT(DISTINCT ...)` to prevent fan-out inflation
- Explicit `ORDER BY` and `NULL` guards on every query

### Query Summary

| Business Question | Key Finding |
|---|---|
| Top 10 longest films | 10 films tied at 185 minutes |
| Customers with 10+ rentals | 599 active customers qualify |
| Avg rental rate by rating | PG-13 highest at $3.17 |
| Top 5 cities by customers | Lethbridge, Canada leads with 21 |
| Revenue per staff member | Jon Stephens $31,059 vs Mike Hillyer $30,257 |
| Top 10 most rented films | Bucket Brotherhood leads at 34 rentals |
| Highest spending customer | Eleanor Hunt — 46 rentals |
| Never rented films | 20 dead stock candidates identified |

---

## Case Studies

### Case Study 1 — Customer Behavior Analysis
Identified **543 high-value customers** who rented more than 20 films AND spent over $100.
Sorted by total spend to give the marketing team a precision discount targeting list.

**Top customer:** Eleanor Hunt — 46 rentals

**Technique:** Tightened payment JOIN to `p.rental_id = r.rental_id` to prevent
fan-out inflation on aggregated spend figures.

### Case Study 2 — Film Performance Review
Identified **20 underperforming films** with zero rentals — dead stock candidates
for removal or promotional intervention.

**Technique:** Used `LEFT JOIN` deliberately to preserve films with no rental
history — an `INNER JOIN` would have silently excluded them, making the query wrong.

---

## Dashboards (Metabase)

Three business dashboards built in Metabase connected directly to a live PostgreSQL instance.

### Why Metabase?
Metabase was chosen for three reasons:
- **PostgreSQL-native** — connects directly to the live database, no data exports or ETL needed
- **SQL-first** — every chart is backed by raw SQL, meaning the same optimized CTEs 
  from this project power the dashboards directly

### Dashboards Built

| Movies & Rentals [view](Dashboards/DVD Rental Dashboard 1.pdf)
| Staff & Revenue [view](Dashboards/DVD Rental Dashboard 2.pdf)
---

## How to Run

1. Install PostgreSQL and restore the DVD Rental database:
2. Open pgAdmin or any PostgreSQL client

3. Run scripts in order:
   - `scenario_1/` → `scenario_2/` → `dql_analysis/` → `case_studies/`

4. Connect Metabase to your PostgreSQL instance to replicate the dashboards

---

## Author

**Zakarias Musa**  
https://www.linkedin.com/in/zakariasmusa2193/
