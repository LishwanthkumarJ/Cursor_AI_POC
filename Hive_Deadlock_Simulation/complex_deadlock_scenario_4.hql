-- Complex Deadlock Simulation 4: Streaming Data and Real-Time Processing Conflicts
-- This scenario creates deadlocks through streaming data operations and real-time analytics

-- Create tables for streaming deadlock simulation
CREATE TABLE IF NOT EXISTS sensor_data (
    sensor_id INT,
    timestamp STRING,
    temperature DECIMAL(5,2),
    humidity DECIMAL(5,2),
    pressure DECIMAL(8,2),
    status STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (sensor_id) INTO 12 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS alerts (
    alert_id INT,
    sensor_id INT,
    alert_type STRING,
    severity STRING,
    message STRING,
    created_at STRING,
    status STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (alert_id) INTO 6 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS sensor_status (
    sensor_id INT,
    location STRING,
    last_maintenance STRING,
    health_score DECIMAL(3,2),
    is_active BOOLEAN,
    alert_count INT
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (sensor_id) INTO 4 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

CREATE TABLE IF NOT EXISTS analytics_summary (
    sensor_id INT,
    avg_temperature DECIMAL(5,2),
    avg_humidity DECIMAL(5,2),
    max_temperature DECIMAL(5,2),
    min_temperature DECIMAL(5,2),
    data_points INT,
    last_updated STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (sensor_id) INTO 3 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

-- Insert sample data
INSERT INTO sensor_data VALUES 
(1001, '2024-01-15 10:00:00', 25.5, 60.2, 1013.25, 'normal'),
(1001, '2024-01-15 10:01:00', 25.7, 60.5, 1013.30, 'normal'),
(1002, '2024-01-15 10:00:00', 28.3, 55.8, 1012.80, 'normal'),
(1002, '2024-01-15 10:01:00', 28.5, 56.1, 1012.85, 'normal'),
(1003, '2024-01-15 10:00:00', 22.1, 65.4, 1014.20, 'normal')
PARTITION (dt='2024-01-01');

INSERT INTO alerts VALUES 
(3001, 1001, 'TEMPERATURE_HIGH', 'MEDIUM', 'Temperature above threshold', '2024-01-15 10:30:00', 'ACTIVE'),
(3002, 1002, 'HUMIDITY_LOW', 'LOW', 'Humidity below normal range', '2024-01-15 10:35:00', 'ACTIVE'),
(3003, 1003, 'PRESSURE_ANOMALY', 'HIGH', 'Pressure reading anomaly detected', '2024-01-15 10:40:00', 'ACTIVE')
PARTITION (dt='2024-01-01');

INSERT INTO sensor_status VALUES 
(1001, 'Building A - Floor 1', '2024-01-10', 0.85, true, 2),
(1002, 'Building A - Floor 2', '2024-01-12', 0.92, true, 1),
(1003, 'Building B - Floor 1', '2024-01-08', 0.78, true, 3),
(1004, 'Building B - Floor 2', '2024-01-14', 0.95, true, 0)
PARTITION (dt='2024-01-01');

INSERT INTO analytics_summary VALUES 
(1001, 25.6, 60.3, 26.2, 24.8, 1440, '2024-01-15 10:00:00'),
(1002, 28.4, 56.0, 29.1, 27.5, 1440, '2024-01-15 10:00:00'),
(1003, 22.3, 65.8, 23.5, 21.2, 1440, '2024-01-15 10:00:00')
PARTITION (dt='2024-01-01');

-- ===== DEADLOCK SCENARIO 1: Real-Time Data Ingestion with Alert Processing =====
-- Sessions ingesting sensor data while processing alerts simultaneously

-- SESSION 1 (Run in separate Hive session)
/*
START TRANSACTION;
INSERT INTO sensor_data VALUES (1001, '2024-01-15 10:02:00', 26.8, 61.2, 1013.40, 'normal', '2024-01-01');
-- Wait for other session
SELECT SLEEP(3);
UPDATE alerts SET status = 'RESOLVED' WHERE sensor_id = 1001 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 2 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE alerts SET status = 'RESOLVED' WHERE sensor_id = 1001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
INSERT INTO sensor_data VALUES (1002, '2024-01-15 10:02:00', 29.1, 57.5, 1012.90, 'normal', '2024-01-01');
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 2: Sensor Status Updates with Analytics Calculation =====
-- Sessions updating sensor status while calculating analytics

-- SESSION 3 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE sensor_status SET health_score = 0.88, alert_count = alert_count + 1 WHERE sensor_id = 1001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(4);
UPDATE analytics_summary SET avg_temperature = 25.8, last_updated = '2024-01-15 10:02:00' WHERE sensor_id = 1001 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 4 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE analytics_summary SET avg_temperature = 25.8, last_updated = '2024-01-15 10:02:00' WHERE sensor_id = 1001 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(4);
UPDATE sensor_status SET health_score = 0.88, alert_count = alert_count + 1 WHERE sensor_id = 1001 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 3: Multi-Sensor Data Processing =====
-- Sessions processing multiple sensors simultaneously

-- SESSION 5 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE sensor_data SET status = 'processed' WHERE sensor_id IN (1001, 1002) AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE sensor_status SET last_maintenance = '2024-01-15' WHERE sensor_id IN (1001, 1002) AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 6 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE sensor_status SET last_maintenance = '2024-01-15' WHERE sensor_id IN (1001, 1002) AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE sensor_data SET status = 'processed' WHERE sensor_id IN (1001, 1002) AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 4: Alert Escalation with Sensor Deactivation =====
-- Sessions escalating alerts while deactivating sensors

-- SESSION 7 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE alerts SET severity = 'HIGH' WHERE alert_id = 3003 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE sensor_status SET is_active = false WHERE sensor_id = 1003 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 8 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE sensor_status SET is_active = false WHERE sensor_id = 1003 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE alerts SET severity = 'HIGH' WHERE alert_id = 3003 AND dt = '2024-01-01';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 5: Batch Processing with Real-Time Updates =====
-- Sessions performing batch operations while real-time updates are happening

-- SESSION 9 (Run in separate Hive session)
/*
START TRANSACTION;
-- Batch update multiple sensors
UPDATE sensor_data SET status = 'archived' WHERE dt = '2024-01-01' AND timestamp < '2024-01-15 10:00:00';
-- Wait for other session
SELECT SLEEP(4);
UPDATE analytics_summary SET data_points = data_points - 100 WHERE dt = '2024-01-01';
COMMIT;
*/

-- SESSION 10 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE analytics_summary SET data_points = data_points - 100 WHERE dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(4);
-- Batch update multiple sensors
UPDATE sensor_data SET status = 'archived' WHERE dt = '2024-01-01' AND timestamp < '2024-01-15 10:00:00';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 6: Data Retention Policy Conflicts =====
-- Sessions implementing data retention policies while data is being processed

-- SESSION 11 (Run in separate Hive session)
/*
START TRANSACTION;
DELETE FROM sensor_data WHERE dt = '2024-01-01' AND timestamp < '2024-01-15 09:00:00';
-- Wait for other session
SELECT SLEEP(3);
UPDATE analytics_summary SET data_points = 0 WHERE dt = '2024-01-01';
COMMIT;
*/

-- SESSION 12 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE analytics_summary SET data_points = 0 WHERE dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
DELETE FROM sensor_data WHERE dt = '2024-01-01' AND timestamp < '2024-01-15 09:00:00';
COMMIT;
*/

-- ===== DEADLOCK SCENARIO 7: Sensor Calibration with Data Validation =====
-- Sessions calibrating sensors while validating data integrity

-- SESSION 13 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE sensor_status SET health_score = 1.0 WHERE sensor_id = 1004 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE sensor_data SET temperature = temperature + 0.5 WHERE sensor_id = 1004 AND dt = '2024-01-01';
COMMIT;
*/

-- SESSION 14 (Run in separate Hive session)
/*
START TRANSACTION;
UPDATE sensor_data SET temperature = temperature + 0.5 WHERE sensor_id = 1004 AND dt = '2024-01-01';
-- Wait for other session
SELECT SLEEP(3);
UPDATE sensor_status SET health_score = 1.0 WHERE sensor_id = 1004 AND dt = '2024-01-01';
COMMIT;
*/

-- Instructions for running this deadlock simulation:
-- 1. Open multiple Hive sessions (beeline connections)
-- 2. Run the table creation and data insertion first
-- 3. In separate sessions, run the commented transaction blocks
-- 4. Execute them simultaneously to create deadlock conditions
-- 5. Monitor the Hive logs for deadlock detection and resolution
-- 6. This scenario focuses on streaming data and real-time processing conflicts
-- 7. Simulates IoT sensor data processing scenarios
