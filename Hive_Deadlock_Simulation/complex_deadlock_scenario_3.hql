-- Complex Deadlock Simulation 3: ACID Operations and Materialized View Conflicts
-- This scenario creates deadlocks through ACID operations and materialized view dependencies

-- Create tables for ACID deadlock simulation
CREATE TABLE IF NOT EXISTS transactions (
    transaction_id INT,
    account_id INT,
    amount DECIMAL(10,2),
    transaction_type STRING,
    timestamp STRING,
    status STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (transaction_id) INTO 10 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS accounts (
    account_id INT,
    customer_id INT,
    balance DECIMAL(10,2),
    account_type STRING,
    last_updated STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (account_id) INTO 5 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS customers (
    customer_id INT,
    name STRING,
    email STRING,
    total_balance DECIMAL(10,2),
    risk_level STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (customer_id) INTO 3 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

-- Create materialized view for account summaries
CREATE MATERIALIZED VIEW account_summary AS
SELECT 
    a.account_id,
    a.customer_id,
    a.balance,
    COUNT(t.transaction_id) as transaction_count,
    SUM(CASE WHEN t.transaction_type = 'DEBIT' THEN t.amount ELSE 0 END) as total_debits,
    SUM(CASE WHEN t.transaction_type = 'CREDIT' THEN t.amount ELSE 0 END) as total_credits
FROM accounts a
LEFT JOIN transactions t ON a.account_id = t.account_id AND a.dt = t.dt
GROUP BY a.account_id, a.customer_id, a.balance, a.dt
TBLPROPERTIES('transactional'='true');

-- Insert sample data
INSERT INTO accounts VALUES 
(1001, 1, 5000.00, 'SAVINGS', '2024-01-15'),
(1002, 1, 2500.00, 'CHECKING', '2024-01-15'),
(1003, 2, 7500.00, 'SAVINGS', '2024-01-15'),
(1004, 2, 1000.00, 'CHECKING', '2024-01-15'),
(1005, 3, 3000.00, 'SAVINGS', '2024-01-15')
PARTITION (dt='2024-01-01');

INSERT INTO customers VALUES 
(1, 'Alice Johnson', 'alice@example.com', 7500.00, 'LOW'),
(2, 'Bob Smith', 'bob@example.com', 8500.00, 'MEDIUM'),
(3, 'Carol Davis', 'carol@example.com', 3000.00, 'HIGH')
PARTITION (dt='2024-01-01');

INSERT INTO transactions VALUES 
(2001, 1001, 500.00, 'DEBIT', '2024-01-15 10:30:00', 'COMPLETED'),
(2002, 1001, 1000.00, 'CREDIT', '2024-01-15 11:15:00', 'COMPLETED'),
(2003, 1002, 250.00, 'DEBIT', '2024-01-15 12:00:00', 'COMPLETED'),
(2004, 1003, 750.00, 'CREDIT', '2024-01-15 13:45:00', 'COMPLETED'),
(2005, 1004, 100.00, 'DEBIT', '2024-01-15 14:20:00', 'COMPLETED')
PARTITION (dt='2024-01-01');

-- ===== DEADLOCK SCENARIO 1: Account Balance Updates with Materialized View =====
-- Sessions updating account balances while materialized view is being refreshed

-- SESSION 1 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE accounts SET balance = balance - 200.00 WHERE account_id = 1001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
INSERT INTO transactions VALUES (2006, 1001, 200.00, 'DEBIT', '2024-01-15 15:00:00', 'PENDING', '2024-01-01');
COMMIT;
*/

-- SESSION 2 (Run in separate Hive session)
/*
START TRANSACTION;
INSERT INTO transactions VALUES (2007, 1002, 150.00, 'CREDIT', '2024-01-15 15:05:00', 'PENDING', '2024-01-01');
-- Wait for other session
SELECT SLEEP(3);
UPDATE accounts SET balance = balance + 150.00 WHERE account_id = 1002 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 2: Customer Balance Aggregation Conflicts =====
-- Sessions updating customer total balances while transactions are being processed

-- SESSION 3 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE customers SET total_balance = total_balance + 500.00 WHERE customer_id = 1 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(4);
UPDATE accounts SET balance = balance + 500.00 WHERE account_id = 1001 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 4 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE accounts SET balance = balance + 500.00 WHERE account_id = 1001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(4);
UPDATE customers SET total_balance = total_balance + 500.00 WHERE customer_id = 1 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 3: Transaction Status Updates with Account Locks =====
-- Sessions updating transaction status while accounts are locked

-- SESSION 5 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE transactions SET status = 'PROCESSING' WHERE transaction_id = 2001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE accounts SET balance = balance - 100.00 WHERE account_id = 1001 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 6 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE accounts SET balance = balance - 100.00 WHERE account_id = 1001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE transactions SET status = 'PROCESSING' WHERE transaction_id = 2002 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 4: Risk Level Updates with Balance Changes =====
-- Sessions updating customer risk levels while balances are changing

-- SESSION 7 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE customers SET risk_level = 'HIGH' WHERE customer_id = 2 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE accounts SET balance = balance - 1000.00 WHERE account_id = 1003 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 8 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE accounts SET balance = balance - 1000.00 WHERE account_id = 1003 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE customers SET risk_level = 'HIGH' WHERE customer_id = 2 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 5: Materialized View Refresh Conflicts =====
-- Sessions triggering materialized view refreshes while data is being updated

-- SESSION 9 (Run in separate Hive session)
/*
START TRANSACTION;
-- Trigger materialized view refresh
REFRESH MATERIALIZED VIEW account_summary;
-- Wait for other session
SELECT SLEEP(4);
UPDATE accounts SET balance = balance + 200.00 WHERE account_id = 1005 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 10 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE accounts SET balance = balance + 200.00 WHERE account_id = 1005 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(4);
-- Trigger materialized view refresh
REFRESH MATERIALIZED VIEW account_summary;
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 6: Multi-Account Transfer Operations =====
-- Sessions performing transfers between multiple accounts simultaneously

-- SESSION 11 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE accounts SET balance = balance - 300.00 WHERE account_id = 1001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE accounts SET balance = balance + 300.00 WHERE account_id = 1002 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 12 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE accounts SET balance = balance - 200.00 WHERE account_id = 1002 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE accounts SET balance = balance + 200.00 WHERE account_id = 1001 AND dt = '2024-01-01';
COMMIT;
*/

-- Instructions for running this deadlock simulation:
-- 1. Open multiple Hive sessions (beeline connections)
-- 2. Run the table creation and data insertion first
-- 3. In separate sessions, run the commented transaction blocks
-- 4. Execute them simultaneously to create deadlock conditions
-- 5. Monitor the Hive logs for deadlock detection and resolution
-- 6. This scenario focuses on ACID operations and materialized view conflicts
-- 7. The materialized view adds complexity to the locking mechanism
