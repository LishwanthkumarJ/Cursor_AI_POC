# Hive Deadlock Simulation Scenarios

This directory contains 5 complex deadlock simulation scenarios for Apache Hive. These scenarios are designed to test and understand deadlock detection and resolution mechanisms in Hive's ACID transaction system.

## Overview

Each scenario focuses on different types of deadlock patterns commonly encountered in real-world Hive applications:

1. **Scenario 1**: Multi-Table Circular Dependencies
2. **Scenario 2**: Bucket-Level Conflicts and Dynamic Partition Operations
3. **Scenario 3**: ACID Operations and Materialized View Conflicts
4. **Scenario 4**: Streaming Data and Real-Time Processing Conflicts
5. **Scenario 5**: ETL Pipeline Conflicts and Data Warehouse Operations

## Prerequisites

- Apache Hive with ACID support enabled
- Multiple Hive sessions (beeline connections)
- Proper permissions to create and modify tables
- Transactional tables support

## How to Run the Simulations

### Step 1: Setup
1. Open multiple terminal sessions or beeline connections
2. Ensure you have the necessary permissions
3. Set the appropriate Hive configuration for ACID transactions

### Step 2: Execute Table Creation
For each scenario, first run the table creation and data insertion statements in a single session.

### Step 3: Run Deadlock Scenarios
1. Open separate Hive sessions (at least 2-4 sessions per scenario)
2. Copy and execute the transaction blocks from the scenario files
3. Run them simultaneously to create deadlock conditions
4. Monitor Hive logs for deadlock detection and resolution

## Scenario Details

### Scenario 1: Multi-Table Circular Dependencies
**File**: `complex_deadlock_scenario_1.hql`

**Focus**: Circular table dependencies and partition-level conflicts

**Tables**:
- `orders` - Order information
- `customers` - Customer data
- `products` - Product catalog

**Deadlock Patterns**:
- Circular table updates (orders → customers → orders)
- Partition-level conflicts
- Insert-Update conflicts

**Use Cases**: E-commerce order processing, inventory management

### Scenario 2: Bucket-Level Conflicts and Dynamic Partition Operations
**File**: `complex_deadlock_scenario_2.hql`

**Focus**: Bucket-level locking and dynamic partition management

**Tables**:
- `inventory` - Inventory management
- `warehouse` - Warehouse information
- `shipments` - Shipment tracking

**Deadlock Patterns**:
- Bucket-level lock conflicts
- Cross-table bucket conflicts
- Dynamic partition operations
- Priority-based shipment conflicts

**Use Cases**: Supply chain management, warehouse operations

### Scenario 3: ACID Operations and Materialized View Conflicts
**File**: `complex_deadlock_scenario_3.hql`

**Focus**: ACID operations with materialized view dependencies

**Tables**:
- `transactions` - Financial transactions
- `accounts` - Account information
- `customers` - Customer data
- `account_summary` - Materialized view

**Deadlock Patterns**:
- Account balance updates with materialized view
- Customer balance aggregation conflicts
- Transaction status updates with account locks
- Materialized view refresh conflicts

**Use Cases**: Banking systems, financial applications

### Scenario 4: Streaming Data and Real-Time Processing Conflicts
**File**: `complex_deadlock_scenario_4.hql`

**Focus**: Streaming data operations and real-time analytics

**Tables**:
- `sensor_data` - IoT sensor readings
- `alerts` - System alerts
- `sensor_status` - Sensor health information
- `analytics_summary` - Real-time analytics

**Deadlock Patterns**:
- Real-time data ingestion with alert processing
- Sensor status updates with analytics calculation
- Multi-sensor data processing
- Alert escalation with sensor deactivation

**Use Cases**: IoT applications, real-time monitoring systems

### Scenario 5: ETL Pipeline Conflicts and Data Warehouse Operations
**File**: `complex_deadlock_scenario_5.hql`

**Focus**: ETL operations and data warehouse maintenance

**Tables**:
- `source_data` - Raw source data
- `staging_data` - Processed staging data
- `fact_table` - Data warehouse facts
- `dimension_table` - Data warehouse dimensions
- `etl_jobs` - ETL job tracking

**Deadlock Patterns**:
- Source data processing with staging updates
- Dimension table updates with fact table inserts
- ETL job status updates with data processing
- Data quality validation with error handling

**Use Cases**: Data warehousing, ETL pipelines

## Monitoring Deadlocks

### Hive Logs
Monitor the Hive logs for deadlock detection messages:
```
INFO: Deadlock detected between transactions T1 and T2
INFO: Transaction T1 aborted due to deadlock
```

### Transaction Status
Check transaction status using:
```sql
SHOW TRANSACTIONS;
```

### Lock Information
Monitor locks using:
```sql
SHOW LOCKS;
```

## Best Practices for Deadlock Prevention

1. **Consistent Lock Ordering**: Always acquire locks in the same order across transactions
2. **Minimize Transaction Duration**: Keep transactions as short as possible
3. **Use Appropriate Isolation Levels**: Choose the right isolation level for your use case
4. **Monitor and Tune**: Regularly monitor deadlock frequency and tune accordingly
5. **Partition Strategy**: Use appropriate partitioning to reduce lock contention

## Configuration Recommendations

### Hive Configuration
```properties
# Enable ACID transactions
hive.support.concurrency=true
hive.enforce.bucketing=true
hive.exec.dynamic.partition.mode=nonstrict
hive.txn.manager=org.apache.hadoop.hive.ql.lockmgr.DbTxnManager

# Deadlock detection settings
hive.txn.timeout=300
hive.lock.timeout=60
```

### Performance Tuning
```properties
# Optimize for concurrent operations
hive.optimize.skewjoin=true
hive.optimize.bucketmapjoin=true
hive.optimize.bucketmapjoin.sortedmerge=true
```

## Troubleshooting

### Common Issues

1. **Transaction Timeout**: Increase `hive.txn.timeout`
2. **Lock Timeout**: Increase `hive.lock.timeout`
3. **Memory Issues**: Adjust heap size for concurrent operations
4. **Partition Issues**: Ensure proper partition strategy

### Debugging Commands

```sql
-- Check current transactions
SHOW TRANSACTIONS;

-- Check locks
SHOW LOCKS;

-- Check table properties
DESCRIBE FORMATTED table_name;

-- Check partition information
SHOW PARTITIONS table_name;
```

## Expected Outcomes

When running these simulations, you should observe:

1. **Deadlock Detection**: Hive should detect deadlocks and abort one transaction
2. **Transaction Rollback**: Aborted transactions should be rolled back
3. **Log Messages**: Clear deadlock detection messages in logs
4. **Performance Impact**: Temporary performance degradation during deadlock resolution

## Safety Notes

⚠️ **Important**: These simulations are designed for testing and learning purposes. Do not run them in production environments without proper testing.

- Always backup data before running simulations
- Monitor system resources during execution
- Have a rollback plan ready
- Test in isolated environments first

## Contributing

To add new deadlock scenarios:

1. Create a new `.hql` file with descriptive name
2. Include comprehensive comments explaining the scenario
3. Provide clear instructions for execution
4. Add the scenario to this README

## Support

For issues or questions:
1. Check Hive documentation for ACID transactions
2. Review Hive JIRA for known issues
3. Consult Hive community forums
4. Test with smaller datasets first

---

**Note**: These scenarios are educational tools for understanding Hive deadlock behavior. Use them responsibly and always test in non-production environments.
