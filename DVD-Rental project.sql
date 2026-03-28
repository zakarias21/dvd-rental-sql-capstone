----------------- Capstone Project: DVD Rental Database -------------------
--- DDL/DML — New Customer & New Film Setup

--- Create the new_customer Staging Table
DROP TABLE IF EXISTS new_customer;

CREATE TEMP TABLE new_customer (
    customer_id   SERIAL        PRIMARY KEY,
    store_id      SMALLINT      NOT NULL CHECK (store_id IN (1, 2)),
    first_name    VARCHAR(45)   NOT NULL,
    last_name     VARCHAR(45)   NOT NULL,
    email         VARCHAR(50)   NOT NULL UNIQUE,
    address_id    SMALLINT      NOT NULL,
    activebool    BOOLEAN       NOT NULL DEFAULT TRUE,
    create_date   DATE          NOT NULL DEFAULT CURRENT_DATE,
    last_update   TIMESTAMP     NOT NULL DEFAULT NOW(),
    active        INTEGER       NOT NULL DEFAULT 1 CHECK (active IN (0, 1))
);

-- Confirm the table is created succussfully
SELECT column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_name = 'new_customer'
ORDER BY ordinal_position;
--------------------------------


-- 	Inserted new customer to the database


--- Pulling address_id via subquery ensures the foreign key always resolves to a real address
INSERT INTO customer (
    store_id,
    first_name,
    last_name,
    email,
    address_id,
    activebool,
    create_date,
    last_update,
    active
)
VALUES (
    1,
    'Marcus',
    'Reyes',
    'marcus.reyes@email.com',
    (
        SELECT address_id
        FROM address
        WHERE district = 'Alberta'
        LIMIT 1
    ),
    TRUE,
    CURRENT_DATE,
    NOW(),
    1
)
RETURNING customer_id, first_name, last_name, email, address_id, create_date, active;
----------------------------


--- Create the new_film Staging Table


DROP TABLE IF EXISTS new_film;

CREATE TEMP TABLE new_film (
    film_id             SERIAL          PRIMARY KEY,
    title               VARCHAR(255)    NOT NULL,
    description         TEXT,
    release_year        INTEGER         CHECK (release_year BETWEEN 1900 AND 2100),
    language_id         SMALLINT        NOT NULL DEFAULT 1,
    rental_duration     SMALLINT        NOT NULL DEFAULT 3   CHECK (rental_duration BETWEEN 1 AND 7),
    rental_rate         NUMERIC(4,2)    NOT NULL DEFAULT 4.99 CHECK (rental_rate >= 0),
    length              SMALLINT                 CHECK (length > 0),
    replacement_cost    NUMERIC(5,2)    NOT NULL DEFAULT 19.99 CHECK (replacement_cost >= 0),
    rating              VARCHAR(10)              DEFAULT 'G'
                                        CHECK (rating IN ('G','PG','PG-13','R','NC-17')),
    special_features    TEXT[],
    fulltext            TSVECTOR,
    last_update         TIMESTAMP       NOT NULL DEFAULT NOW()
);


---  Insert a New Film with Language FK Safety

INSERT INTO film (
    title,
    description,
    release_year,
    language_id,
    rental_duration,
    rental_rate,
    length,
    replacement_cost,
    rating,
    special_features,
    last_update
)
VALUES (
    'The Quantum Paradox',
    'A physicist unravels a conspiracy hidden inside particle collider data.',
    2024,

    -- Resolve language_id dynamically
    (SELECT language_id FROM language WHERE name = 'English' LIMIT 1),

    5,           -- rental_duration: 5 days, within valid 1-7 range
    4.99,        -- rental_rate: explicit entry
    112,         -- length in minutes
    24.99,       -- replacement_cost
    'PG-13',

    -- special_features as a PostgreSQL array literal
    ARRAY['Trailers', 'Behind the Scenes'],

    NOW()        -- last_update: capture exact insertion timestamp
)
RETURNING
    film_id,
    title,
    rating,
    rental_rate,
    language_id;
-----------------------------------

-- Add a physical copy of The Quantum Paradox to Store 1
INSERT INTO inventory (
    film_id,
    store_id,
    last_update
)
VALUES (
    1001,    -- The Quantum Paradox
    1,       -- Store 1
    NOW()    -- last_update timestamp
)
RETURNING inventory_id, film_id, store_id;
-----------------------------
-- Show all rentals for customer 601 with payment status
SELECT 
    r.rental_id,
    r.inventory_id,
    r.rental_date,
    p.payment_id,
    p.amount
FROM rental r
LEFT JOIN payment p ON p.rental_id = r.rental_id
WHERE r.customer_id = 601
ORDER BY r.rental_date ASC;
BEGIN;


--- Insert Payment Record
-- Recording the payment amount directly from film.rental_rate ensures pricing is always source-driven

INSERT INTO payment (
    customer_id,
    staff_id,
    rental_id,
    amount,
    payment_date
)
SELECT
    r.customer_id,               
    r.staff_id,                  
    r.rental_id,                 
    f.rental_rate,               
    NOW()                        -- payment_date: exact timestamp
FROM rental r
JOIN inventory i ON i.inventory_id = r.inventory_id
JOIN film f      ON f.film_id      = i.film_id
WHERE r.rental_id = 16052      
RETURNING
    payment_id,
    customer_id,
    rental_id,
    amount,
    payment_date;
	
-- Confirm the insertion of Payment Record
SELECT r.rental_id, r.inventory_id, r.rental_date,
       p.payment_id, p.amount
FROM rental r
LEFT JOIN payment p ON p.rental_id = r.rental_id
WHERE r.customer_id = 601;


-- Add 3 Inventory Copies to Different Stores


INSERT INTO inventory (
    film_id,
    store_id,
    last_update
)
VALUES
    (1001, 1, NOW()),    -- Copy 1: Store 1
    (1001, 2, NOW()),    -- Copy 2: Store 2
    (1001, 2, NOW())     -- Copy 3: Store 2 (second copy for higher demand)
RETURNING
    inventory_id,
    film_id,
    store_id,
    last_update;

--------------------Section 2: DQL Analysis---------------

--- Top 10 Longest Movies

SELECT
    title,                           -- film title
    length                           -- length in minutes
FROM film
WHERE length IS NOT NULL             -- exclude any films with missing length data
ORDER BY length DESC                 -- longest first
LIMIT 10;                            -- top 10 only
-- All 10 films share the maximum length of 185 minutes, meaning there's a tie at the top.


--- Customers Who Have Rented More Than 10 Movies


WITH customer_rentals AS (
    SELECT
        c.customer_id,
        c.first_name,
        c.last_name,
        COUNT(r.rental_id)        AS total_rentals    -- count all rentals per customer
    FROM customer c
    JOIN rental r ON r.customer_id = c.customer_id    -- INNER JOIN: only customers with rentals
    GROUP BY c.customer_id, c.first_name, c.last_name
)

SELECT
    customer_id,
    first_name,
    last_name,
    total_rentals
FROM customer_rentals
WHERE total_rentals > 10                              -- filter after aggregation
ORDER BY total_rentals DESC;                          -- highest renters first
-- 599 customers qualified. The top renter is Eleanor Hunt with 46 rentals, followed
-- closely by Karl Seal at 45. The lowest qualifier is Brian Wyman at 12 rentals. 


--- Average Rental Rate Per Rating

WITH rating_avg AS (
    SELECT
        rating,                                       --rating group
        ROUND(AVG(rental_rate), 2)  AS avg_rental_rate,   -- rounded to 2 decimal places
        COUNT(*)                    AS total_films    -- how many films per rating
    FROM film
    WHERE rating IS NOT NULL                          -- exclude unrated films
    GROUP BY rating
)

SELECT
    rating,
    avg_rental_rate,
    total_films
FROM rating_avg
ORDER BY avg_rental_rate DESC;                        -- highest avg rate first
-- PG-13 commands the highest average rate and has the largest catalog.
-- G-rated films are the cheapest and least stocked

--- Top 5 Cities With the Most Customers

WITH city_customers AS (
    SELECT
        ci.city,                                      -- city name
        co.country,                                   -- country for disambiguation
        COUNT(c.customer_id)        AS total_customers
    FROM customer c
    JOIN address a  ON a.address_id = c.address_id   -- customer → address
    JOIN city ci    ON ci.city_id   = a.city_id       -- address → city
    JOIN country co ON co.country_id = ci.country_id  -- city → country
    GROUP BY ci.city, co.country
)

SELECT
    city,
    country,
    total_customers
FROM city_customers
ORDER BY total_customers DESC
LIMIT 5;                                              -- top 5 only
--Lethbridge, Canada dominates massively with 21 customers — dwarfing every other city.
-- Aurora and London follow with just 2 each, and the remaining cities have only 1. 


--- Total Revenue Collected by Each Staff Member

WITH staff_revenue AS (
    SELECT
        s.staff_id,
        s.first_name,
        s.last_name,
        COUNT(p.payment_id)         AS total_transactions,
        SUM(p.amount)               AS total_revenue        -- sum all payments per staff
    FROM staff s
    JOIN payment p ON p.staff_id = s.staff_id              -- INNER JOIN: only staff with payments
    GROUP BY s.staff_id, s.first_name, s.last_name
)

SELECT
    staff_id,
    first_name,
    last_name,
    total_transactions,
    ROUND(total_revenue, 2)         AS total_revenue        -- clean 2 decimal display
FROM staff_revenue
ORDER BY total_revenue DESC;                               -- highest earner first
-- Both staff members are performing nearly identically
-- Jon Stephens edges out Mike Hillyer by just $802 across 14,597 combined transactions. 

--- Top 10 Most Rented Films

WITH film_rentals AS (
    SELECT
        f.film_id,
        f.title,
        COUNT(r.rental_id)          AS total_rentals    -- count rentals per film
    FROM film f
    JOIN inventory i ON i.film_id   = f.film_id         -- film → inventory
    JOIN rental r    ON r.inventory_id = i.inventory_id  -- inventory → rental
    GROUP BY f.film_id, f.title
)

SELECT
    title,
    total_rentals
FROM film_rentals
ORDER BY total_rentals DESC                             -- most rented first
LIMIT 10;                                               -- top 10 only
-- Bucket Brotherhood is the clear #1 with 34 rentals, followed by Rocketeer Mother at 33.
-- five films are tied at 32 rentals and three others with 31 rentals. 

--- Customer Who Has Spent the Most

WITH customer_spending AS (
    SELECT
        c.customer_id,
        c.first_name,
        c.last_name,
        c.email,
        SUM(p.amount)               AS total_spent      -- sum all payments per customer
    FROM customer c
    JOIN payment p ON p.customer_id = c.customer_id     -- INNER JOIN: only paying customers
    GROUP BY c.customer_id, c.first_name, c.last_name, c.email
)

SELECT
    customer_id,
    first_name,
    last_name,
    email,
    ROUND(total_spent, 2)           AS total_spent      -- clean 2 decimal display
FROM customer_spending
ORDER BY total_spent DESC                               -- highest spender first
LIMIT 1;                                                -- only the top customer
-- This record isolates the single highest-value customer by lifetime expenditure "Eleanor Hunt" who leads
-- the portfolio with a total spend of $211.55.


--- Films That Have Never Been Rented

WITH never_rented AS (
    SELECT
        f.film_id,
        f.title,
        f.rental_rate,
        f.rating
    FROM film f
    WHERE NOT EXISTS (
        SELECT 1
        FROM inventory i
        JOIN rental r ON r.inventory_id = i.inventory_id
        WHERE i.film_id = f.film_id
    )
),
occurrence_counts AS (
    SELECT 
        *,
        COUNT(*) OVER(PARTITION BY title) as title_occurrence
    FROM never_rented
)

SELECT
    film_id,
    title,
    rental_rate,
    rating,
    title_occurrence,
    DENSE_RANK() OVER(ORDER BY title_occurrence DESC) as frequency_rank
FROM occurrence_counts
ORDER BY frequency_rank ASC, title ASC;
-- A curated segment of the film inventory (58 records) highlighting the distribution between
-- three core rental price points ($0.99, $2.99, and $4.99). Notably, 'The Quantum Paradox' shows high
-- inventory density (16 occurrences), suggesting a focus on high-demand, premium-rate titles.


---------------------Case Study 1 — Customer Behavior Analysis-------------------------------


WITH customer_activity AS (
    SELECT
        c.customer_id,
        c.first_name,
        c.last_name,
        c.email,

        -- Aggregate rentals and payments in one pass
        COUNT(DISTINCT r.rental_id)     AS total_rentals,
        SUM(p.amount)                   AS total_spent
    FROM customer c

    -- INNER JOIN: eliminates customers with zero rentals automatically
    JOIN rental r   ON r.customer_id  = c.customer_id
    JOIN payment p  ON p.customer_id  = c.customer_id

    GROUP BY c.customer_id, c.first_name, c.last_name, c.email
)

SELECT
    customer_id,
    first_name || ' ' || last_name      AS full_name,   -- concatenated full name
    email,
    total_rentals,
    ROUND(total_spent, 2)               AS total_spent
FROM customer_activity

-- Apply both filters AFTER aggregation
WHERE total_rentals > 20
  AND total_spent   > 100.00

ORDER BY total_spent DESC;                              -- highest spender first

-- RESULT: 543 qualifying customers
-- Top spender: Eleanor Hunt | 46 rentals | $9,731.30
-- #2 spender: Karl Seal | 45 rentals | $9,386.10
-- Lowest qualifier: Jill Hawkins | 21 rentals | $1,235.43


----------------------Case Study 2 — Film Performance Review-------------------------------


-- Films rented fewer than 5 times are dead stock candidates
-- replacing them with high-demand titles directly improves revenue per inventory slot.

WITH film_performance AS (
    SELECT
        f.film_id,
        f.title,
        f.rental_rate,

        -- Count rentals per film across all inventory copies
        COUNT(DISTINCT r.rental_id)     AS total_rentals
    FROM film f

    -- LEFT JOIN: keeps films with zero rentals in the result
    LEFT JOIN inventory i ON i.film_id          = f.film_id
    LEFT JOIN rental r    ON r.inventory_id     = i.inventory_id

    GROUP BY f.film_id, f.title, f.rental_rate
)

SELECT
    title,
    total_rentals,
    ROUND(rental_rate, 2)               AS avg_rental_rate  -- clean 2 decimal display
FROM film_performance

-- Filter underperforming films after aggregation
WHERE total_rentals < 5

ORDER BY total_rentals ASC                                  -- lowest performers first
LIMIT 20;                                                   -- focus on worst 20

-- RESULT: 20 films with zero rentals identified for review
-- Rental rates range: $0.99 — $4.99
