-- Complex Deadlock Simulation 1: Multi-Table Circular Dependencies
-- This scenario creates deadlocks through circular table dependencies and partition-level conflicts

-- Create tables for complex deadlock simulation
CREATE TABLE IF NOT EXISTS orders (
    order_id INT,
    customer_id INT,
    product_id INT,
    quantity INT,
    order_date STRING,
    status STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (order_id) INTO 4 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS customers (
    customer_id INT,
    name STRING,
    email STRING,
    total_orders INT,
    last_order_date STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (customer_id) INTO 3 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS products (
    product_id INT,
    name STRING,
    price DECIMAL(10,2),
    stock_quantity INT,
    category STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (product_id) INTO 2 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

-- Insert sample data
INSERT INTO orders VALUES 
(1, 101, 201, 2, '2024-01-15', 'pending'),
(2, 102, 202, 1, '2024-01-16', 'shipped'),
(3, 103, 203, 3, '2024-01-17', 'delivered')
PARTITION (dt='2024-01-01');

INSERT INTO customers VALUES 
(101, 'John Doe', 'john@example.com', 5, '2024-01-15'),
(102, 'Jane Smith', 'jane@example.com', 3, '2024-01-16'),
(103, 'Bob Johnson', 'bob@example.com', 7, '2024-01-17')
PARTITION (dt='2024-01-01');

INSERT INTO products VALUES 
(201, 'Laptop', 999.99, 50, 'Electronics'),
(202, 'Phone', 599.99, 100, 'Electronics'),
(203, 'Tablet', 299.99, 75, 'Electronics')
PARTITION (dt='2024-01-01');

-- ===== DEADLOCK SCENARIO 1: Circular Table Updates =====
-- Session 1: Updates orders, then tries to update customers
-- Session 2: Updates customers, then tries to update orders
-- Session 3: Updates products, then tries to update orders

-- SESSION 1 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE orders SET status = 'processing' WHERE order_id = 1 AND dt = '2024-01-01';
-- Wait a few seconds
SELECT SLEEP(3);
UPDATE customers SET total_orders = total_orders + 1 WHERE customer_id = 101 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 2 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE customers SET total_orders = total_orders + 1 WHERE customer_id = 102 AND dt = '2024-01-01';
-- Wait a few seconds
SELECT SLEEP(3);
UPDATE orders SET status = 'shipped' WHERE order_id = 2 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 3 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE products SET stock_quantity = stock_quantity - 1 WHERE product_id = 201 AND dt = '2024-01-01';
-- Wait a few seconds
SELECT SLEEP(3);
UPDATE orders SET status = 'confirmed' WHERE order_id = 3 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 2: Partition-Level Conflicts =====
-- Multiple sessions trying to update the same partition simultaneously

-- SESSION 4 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE orders SET quantity = quantity + 1 WHERE order_id = 1 AND dt = '2024-01-01';
-- Wait a few seconds
SELECT SLEEP(2);
UPDATE orders SET status = 'updated' WHERE order_id = 2 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 5 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE orders SET status = 'updated' WHERE order_id = 2 AND dt = '2024-01-01';
-- Wait a few seconds
SELECT SLEEP(2);
UPDATE orders SET quantity = quantity + 1 WHERE order_id = 1 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 3: Insert-Update Conflicts =====
-- One session inserting, another updating the same partition

-- SESSION 6 (Run in separate Hive session)
/*
START TRANSACTION;
INSERT INTO orders VALUES (4, 104, 204, 1, '2024-01-18', 'new', '2024-01-01');
-- Wait a few seconds
SELECT SLEEP(3);
UPDATE customers SET last_order_date = '2024-01-18' WHERE customer_id = 104 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 7 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE customers SET last_order_date = '2024-01-18' WHERE customer_id = 104 AND dt = '2024-01-01';
-- Wait a few seconds
SELECT SLEEP(3);
INSERT INTO orders VALUES (5, 105, 205, 2, '2024-01-19', 'new', '2024-01-01');
COMMIT;
*/

-- Instructions for running this deadlock simulation:
-- 1. Open multiple Hive sessions (beeline connections)
-- 2. Run the table creation and data insertion first
-- 3. In separate sessions, run the commented transaction blocks
-- 4. Execute them simultaneously to create deadlock conditions
-- 5. Monitor the Hive logs for deadlock detection and resolution
