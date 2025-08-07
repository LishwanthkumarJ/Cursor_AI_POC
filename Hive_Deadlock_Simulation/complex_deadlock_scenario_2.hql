-- Complex Deadlock Simulation 2: Bucket-Level Conflicts and Dynamic Partition Operations
-- This scenario creates deadlocks through bucket-level locking and dynamic partition management

-- Create tables for bucket-level deadlock simulation
CREATE TABLE IF NOT EXISTS inventory (
    item_id INT,
    warehouse_id INT,
    quantity INT,
    last_updated STRING,
    status STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (item_id) INTO 8 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS warehouse (
    warehouse_id INT,
    location STRING,
    capacity INT,
    current_utilization INT,
    manager_id INT
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (warehouse_id) INTO 4 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS shipments (
    shipment_id INT,
    item_id INT,
    warehouse_id INT,
    destination STRING,
    status STRING,
    priority INT
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (shipment_id) INTO 6 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

-- Insert sample data
INSERT INTO inventory VALUES 
(1001, 1, 50, '2024-01-15', 'available'),
(1002, 1, 30, '2024-01-15', 'low_stock'),
(1003, 2, 75, '2024-01-15', 'available'),
(1004, 2, 20, '2024-01-15', 'critical'),
(1005, 3, 100, '2024-01-15', 'available')
PARTITION (dt='2024-01-01');

INSERT INTO warehouse VALUES 
(1, 'North Region', 1000, 650, 101),
(2, 'South Region', 800, 450, 102),
(3, 'East Region', 1200, 900, 103),
(4, 'West Region', 600, 300, 104)
PARTITION (dt='2024-01-01');

INSERT INTO shipments VALUES 
(2001, 1001, 1, 'Customer A', 'pending', 1),
(2002, 1002, 1, 'Customer B', 'in_transit', 2),
(2003, 1003, 2, 'Customer C', 'pending', 1),
(2004, 1004, 2, 'Customer D', 'delivered', 3)
PARTITION (dt='2024-01-01');

-- ===== DEADLOCK SCENARIO 1: Bucket-Level Lock Conflicts =====
-- Multiple sessions trying to update items in the same bucket

-- SESSION 1 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE inventory SET quantity = quantity - 5 WHERE item_id = 1001 AND dt = '2024-01-01';
-- Wait for other session to acquire lock
SELECT SLEEP(4);
UPDATE inventory SET quantity = quantity - 3 WHERE item_id = 1002 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 2 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE inventory SET quantity = quantity - 3 WHERE item_id = 1002 AND dt = '2024-01-01';
-- Wait for other session to acquire lock
SELECT SLEEP(4);
UPDATE inventory SET quantity = quantity - 5 WHERE item_id = 1001 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 2: Cross-Table Bucket Conflicts =====
-- Sessions updating different tables but same bucket numbers

-- SESSION 3 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE inventory SET status = 'reserved' WHERE item_id = 1003 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE warehouse SET current_utilization = current_utilization + 10 WHERE warehouse_id = 2 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 4 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE warehouse SET current_utilization = current_utilization + 10 WHERE warehouse_id = 2 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE inventory SET status = 'reserved' WHERE item_id = 1003 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 3: Dynamic Partition Operations =====
-- Sessions creating and updating partitions simultaneously

-- SESSION 5 (Run in separate Hive session)
/*
START TRANSACTION;
INSERT INTO inventory VALUES (1006, 3, 25, '2024-01-16', 'new', '2024-01-02');
-- Wait for other session
SELECT SLEEP(3);
UPDATE inventory SET quantity = quantity + 10 WHERE item_id = 1005 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 6 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE inventory SET quantity = quantity + 10 WHERE item_id = 1005 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
INSERT INTO inventory VALUES (1007, 4, 15, '2024-01-16', 'new', '2024-01-02');
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 4: Priority-Based Shipment Conflicts =====
-- Sessions updating shipment priorities and inventory simultaneously

-- SESSION 7 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE shipments SET priority = 1 WHERE shipment_id = 2001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(2);
UPDATE inventory SET quantity = quantity - 2 WHERE item_id = 1001 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 8 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE inventory SET quantity = quantity - 2 WHERE item_id = 1001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(2);
UPDATE shipments SET priority = 1 WHERE shipment_id = 2001 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 5: Multi-Partition Operations =====
-- Sessions operating on multiple partitions simultaneously

-- SESSION 9 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE inventory SET status = 'processing' WHERE dt = '2024-01-01' AND item_id IN (1001, 1002);
-- Wait for other session
SELECT SLEEP(3);
UPDATE warehouse SET current_utilization = current_utilization + 20 WHERE dt = '2024-01-01' AND warehouse_id IN (1, 2);
COMMIT;
*/

-- SESSION 10 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE warehouse SET current_utilization = current_utilization + 20 WHERE dt = '2024-01-01' AND warehouse_id IN (1, 2);
-- Wait for other session
SELECT SLEEP(3);
UPDATE inventory SET status = 'processing' WHERE dt = '2024-01-01' AND item_id IN (1001, 1002);
COMMIT;
*/

-- Instructions for running this deadlock simulation:
-- 1. Open multiple Hive sessions (beeline connections)
-- 2. Run the table creation and data insertion first
-- 3. In separate sessions, run the commented transaction blocks
-- 4. Execute them simultaneously to create deadlock conditions
-- 5. Monitor the Hive logs for deadlock detection and resolution
-- 6. This scenario focuses on bucket-level conflicts and dynamic partition operations
