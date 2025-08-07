-- Simultaneous Updates and Inserts on the Same Partition

CREATE TABLE employee (
    id INT,
    name STRING,
    department STRING
)
PARTITIONED BY (dt STRING)
CLUSTERED BY (id) INTO 2 BUCKETS
STORED AS ORC
TBLPROPERTIES('transactional'='true');

-- Session 1

START TRANSACTION;
UPDATE employee SET name = 'AliceX' WHERE id = 1 and dt = '20250808';

-- Session 2

START TRANSACTION;
INSERT INTO employee VALUES(1, 'AliceUpdated', 'IT', '20250808');
