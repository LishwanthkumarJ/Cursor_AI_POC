-- Complex Deadlock Simulation 5: ETL Pipeline Conflicts and Data Warehouse Operations
-- This scenario creates deadlocks through ETL operations and data warehouse maintenance tasks

-- Create tables for ETL deadlock simulation
CREATE TABLE IF NOT EXISTS source_data (
    record_id INT,
    source_system STRING,
    data_type STRING,
    raw_data STRING,
    ingestion_time STRING,
    status STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (record_id) INTO 16 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS staging_data (
    staging_id INT,
    source_record_id INT,
    processed_data STRING,
    validation_status STRING,
    error_count INT,
    processing_time STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (staging_id) INTO 8 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS fact_table (
    fact_id INT,
    dimension_key INT,
    measure_value DECIMAL(10,2),
    business_date STRING,
    created_at STRING,
    updated_at STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (fact_id) INTO 12 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS dimension_table (
    dimension_key INT,
    dimension_name STRING,
    dimension_value STRING,
    is_active BOOLEAN,
    effective_date STRING,
    expiry_date STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (dimension_key) INTO 4 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS etl_jobs (
    job_id INT,
    job_name STRING,
    status STRING,
    start_time STRING,
    end_time STRING,
    records_processed INT,
    error_count INT
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (job_id) INTO 2 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

-- Insert sample data
INSERT INTO source_data VALUES 
(10001, 'CRM_SYSTEM', 'CUSTOMER', '{"id": 1, "name": "John Doe", "email": "john@example.com"}', '2024-01-15 10:00:00', 'PENDING'),
(10002, 'ERP_SYSTEM', 'ORDER', '{"id": 101, "customer_id": 1, "amount": 1500.00}', '2024-01-15 10:01:00', 'PENDING'),
(10003, 'WEB_SYSTEM', 'VISIT', '{"id": 201, "customer_id": 1, "duration": 300}', '2024-01-15 10:02:00', 'PENDING'),
(10004, 'CRM_SYSTEM', 'CUSTOMER', '{"id": 2, "name": "Jane Smith", "email": "jane@example.com"}', '2024-01-15 10:03:00', 'PENDING'),
(10005, 'ERP_SYSTEM', 'ORDER', '{"id": 102, "customer_id": 2, "amount": 2500.00}', '2024-01-15 10:04:00', 'PENDING')
PARTITION (dt='2024-01-01');

INSERT INTO staging_data VALUES 
(20001, 10001, '{"customer_id": 1, "name": "John Doe", "email": "john@example.com", "validated": true}', 'VALID', 0, '2024-01-15 10:05:00'),
(20002, 10002, '{"order_id": 101, "customer_id": 1, "amount": 1500.00, "validated": true}', 'VALID', 0, '2024-01-15 10:06:00'),
(20003, 10003, '{"visit_id": 201, "customer_id": 1, "duration": 300, "validated": true}', 'VALID', 0, '2024-01-15 10:07:00'),
(20004, 10004, '{"customer_id": 2, "name": "Jane Smith", "email": "jane@example.com", "validated": true}', 'VALID', 0, '2024-01-15 10:08:00'),
(20005, 10005, '{"order_id": 102, "customer_id": 2, "amount": 2500.00, "validated": true}', 'VALID', 0, '2024-01-15 10:09:00')
PARTITION (dt='2024-01-01');

INSERT INTO dimension_table VALUES 
(1, 'CUSTOMER', 'John Doe', true, '2024-01-01', '9999-12-31'),
(2, 'CUSTOMER', 'Jane Smith', true, '2024-01-01', '9999-12-31'),
(101, 'ORDER_TYPE', 'Standard', true, '2024-01-01', '9999-12-31'),
(201, 'VISIT_TYPE', 'Web', true, '2024-01-01', '9999-12-31')
PARTITION (dt='2024-01-01');

INSERT INTO fact_table VALUES 
(30001, 1, 1500.00, '2024-01-15', '2024-01-15 10:10:00', '2024-01-15 10:10:00'),
(30002, 2, 2500.00, '2024-01-15', '2024-01-15 10:11:00', '2024-01-15 10:11:00'),
(30003, 1, 300.00, '2024-01-15', '2024-01-15 10:12:00', '2024-01-15 10:12:00')
PARTITION (dt='2024-01-01');

INSERT INTO etl_jobs VALUES 
(40001, 'CUSTOMER_ETL', 'RUNNING', '2024-01-15 10:00:00', NULL, 100, 0),
(40002, 'ORDER_ETL', 'RUNNING', '2024-01-15 10:01:00', NULL, 50, 0),
(40003, 'VISIT_ETL', 'RUNNING', '2024-01-15 10:02:00', NULL, 200, 0)
PARTITION (dt='2024-01-01');

-- ===== DEADLOCK SCENARIO 1: Source Data Processing with Staging Updates =====
-- Sessions processing source data while updating staging tables

-- SESSION 1 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE source_data SET status = 'PROCESSING' WHERE record_id = 10001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
INSERT INTO staging_data VALUES (20006, 10001, '{"customer_id": 1, "name": "John Doe", "email": "john@example.com", "validated": true}', 'VALID', 0, '2024-01-15 10:15:00', '2024-01-01');
COMMIT;
*/

-- SESSION 2 (Run in separate Hive session)
/*
START TRANSACTION;
INSERT INTO staging_data VALUES (20007, 10002, '{"order_id": 101, "customer_id": 1, "amount": 1500.00, "validated": true}', 'VALID', 0, '2024-01-15 10:16:00', '2024-01-01');
-- Wait for other session
SELECT SLEEP(3);
UPDATE source_data SET status = 'PROCESSING' WHERE record_id = 10002 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 2: Dimension Table Updates with Fact Table Inserts =====
-- Sessions updating dimensions while inserting facts

-- SESSION 3 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE dimension_table SET is_active = false, expiry_date = '2024-01-15' WHERE dimension_key = 1 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(4);
INSERT INTO fact_table VALUES (30004, 1, 500.00, '2024-01-15', '2024-01-15 10:20:00', '2024-01-15 10:20:00', '2024-01-01');
COMMIT;
*/

-- SESSION 4 (Run in separate Hive session)
/*
START TRANSACTION;
INSERT INTO fact_table VALUES (30005, 2, 750.00, '2024-01-15', '2024-01-15 10:21:00', '2024-01-15 10:21:00', '2024-01-01');
-- Wait for other session
SELECT SLEEP(4);
UPDATE dimension_table SET is_active = false, expiry_date = '2024-01-15' WHERE dimension_key = 2 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 3: ETL Job Status Updates with Data Processing =====
-- Sessions updating ETL job status while processing data

-- SESSION 5 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE etl_jobs SET status = 'COMPLETED', end_time = '2024-01-15 10:25:00' WHERE job_id = 40001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE staging_data SET validation_status = 'COMPLETED' WHERE staging_id = 20001 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 6 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE staging_data SET validation_status = 'COMPLETED' WHERE staging_id = 20001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE etl_jobs SET status = 'COMPLETED', end_time = '2024-01-15 10:25:00' WHERE job_id = 40001 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 4: Data Quality Validation with Error Handling =====
-- Sessions validating data quality while handling errors

-- SESSION 7 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE staging_data SET validation_status = 'ERROR', error_count = error_count + 1 WHERE staging_id = 20002 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE etl_jobs SET error_count = error_count + 1 WHERE job_id = 40002 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 8 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE etl_jobs SET error_count = error_count + 1 WHERE job_id = 40002 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE staging_data SET validation_status = 'ERROR', error_count = error_count + 1 WHERE staging_id = 20002 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 5: Data Archival with Active Processing =====
-- Sessions archiving old data while new data is being processed

-- SESSION 9 (Run in separate Hive session)
/*
START TRANSACTION;
-- Archive old staging data
DELETE FROM staging_data WHERE dt = '2024-01-01' AND processing_time < '2024-01-15 10:00:00';
-- Wait for other session
SELECT SLEEP(4);
UPDATE source_data SET status = 'ARCHIVED' WHERE dt = '2024-01-01' AND ingestion_time < '2024-01-15 10:00:00';
COMMIT;
*/

-- SESSION 10 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE source_data SET status = 'ARCHIVED' WHERE dt = '2024-01-01' AND ingestion_time < '2024-01-15 10:00:00';
-- Wait for other session
SELECT SLEEP(4);
-- Archive old staging data
DELETE FROM staging_data WHERE dt = '2024-01-01' AND processing_time < '2024-01-15 10:00:00';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 6: Dimension SCD (Slowly Changing Dimension) Operations =====
-- Sessions handling slowly changing dimensions while fact tables are being updated

-- SESSION 11 (Run in separate Hive session)
/*
START TRANSACTION;
-- Insert new version of dimension
INSERT INTO dimension_table VALUES (3, 'CUSTOMER', 'Bob Johnson', true, '2024-01-15', '9999-12-31', '2024-01-01');
-- Wait for other session
SELECT SLEEP(3);
UPDATE fact_table SET dimension_key = 3 WHERE fact_id = 30001 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 12 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE fact_table SET dimension_key = 3 WHERE fact_id = 30001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
-- Insert new version of dimension
INSERT INTO dimension_table VALUES (4, 'CUSTOMER', 'Alice Brown', true, '2024-01-15', '9999-12-31', '2024-01-01');
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 7: Batch Processing with Real-Time Updates =====
-- Sessions performing batch operations while real-time updates are happening

-- SESSION 13 (Run in separate Hive session)
/*
START TRANSACTION;
-- Batch update multiple fact records
UPDATE fact_table SET measure_value = measure_value * 1.1 WHERE dt = '2024-01-01' AND business_date = '2024-01-15';
-- Wait for other session
SELECT SLEEP(4);
UPDATE dimension_table SET is_active = false WHERE dt = '2024-01-01' AND effective_date < '2024-01-15';
COMMIT;
*/

-- SESSION 14 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE dimension_table SET is_active = false WHERE dt = '2024-01-01' AND effective_date < '2024-01-15';
-- Wait for other session
SELECT SLEEP(4);
-- Batch update multiple fact records
UPDATE fact_table SET measure_value = measure_value * 1.1 WHERE dt = '2024-01-01' AND business_date = '2024-01-15';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 8: Data Lineage Tracking with Processing =====
-- Sessions tracking data lineage while processing data

-- SESSION 15 (Run in separate Hive session)
/*
START TRANSACTION;
-- Create data lineage record
INSERT INTO etl_jobs VALUES (40004, 'LINEAGE_TRACKING', 'RUNNING', '2024-01-15 10:30:00', NULL, 0, 0, '2024-01-01');
-- Wait for other session
SELECT SLEEP(3);
UPDATE staging_data SET validation_status = 'LINEAGE_TRACKED' WHERE staging_id IN (20001, 20002) AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 16 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE staging_data SET validation_status = 'LINEAGE_TRACKED' WHERE staging_id IN (20001, 20002) AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
-- Create data lineage record
INSERT INTO etl_jobs VALUES (40005, 'LINEAGE_TRACKING', 'RUNNING', '2024-01-15 10:31:00', NULL, 0, 0, '2024-01-01');
COMMIT;
*/

-- Instructions for running this deadlock simulation:
-- 1. Open multiple Hive sessions (beeline connections)
-- 2. Run the table creation and data insertion first
-- 3. In separate sessions, run the commented transaction blocks
-- 4. Execute them simultaneously to create deadlock conditions
-- 5. Monitor the Hive logs for deadlock detection and resolution
-- 6. This scenario focuses on ETL pipeline conflicts and data warehouse operations
-- 7. Simulates complex data warehouse ETL scenarios with multiple dependencies
