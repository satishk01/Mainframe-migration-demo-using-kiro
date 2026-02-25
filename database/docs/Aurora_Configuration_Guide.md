# Aurora PostgreSQL Configuration Guide for CardDemo
## Optimized Settings for Financial Workloads

**Document Version:** 1.0  
**Date:** February 25, 2026  
**Target:** Aurora PostgreSQL 15.x Serverless v2

---

## 1. Aurora Configuration Options

### 1.1 Deployment Options Comparison

Based on the CardDemo workload analysis:
- **Estimated concurrent users:** 500
- **Transaction volume:** 5M/month (peak: 10K/hour)
- **Database size:** 22 GB (current), 54 GB (5-year projection)
- **Query patterns:** OLTP with batch processing windows

| Feature | Aurora Serverless v2 | Aurora Provisioned |
|---------|---------------------|-------------------|
| **Scaling** | Automatic (seconds) | Manual or auto-scaling (minutes) |
| **Cost Model** | Pay per ACU-hour | Pay per instance-hour |
| **Best For** | Variable workloads | Predictable workloads |
| **Min Cost** | $0.12/ACU-hour (0.5 ACU min) | $0.073/hour (db.t4g.medium) |
| **Connection Handling** | Scales with capacity | Fixed per instance |
| **Maintenance** | Automatic | Scheduled windows |

**Recommendation:**
- **Serverless v2:** Variable workloads, dev/test, unpredictable traffic
- **Provisioned:** Steady workloads, cost predictability, maximum performance

---

## 2. Option A: Aurora Serverless v2 Configuration

### 2.1 Capacity Settings

**Recommended ACU Settings:**

```yaml
Environment: Development/Test
  Min ACU: 0.5
  Max ACU: 4
  Rationale: Cost optimization for non-production environments

Environment: Production
  Min ACU: 2
  Max ACU: 16
  Rationale: 
    - Min 2 ACU ensures consistent performance for baseline load
    - Max 16 ACU handles peak loads (500 concurrent users)
    - Auto-scaling handles batch processing spikes
```

**ACU Capacity Planning:**
- 1 ACU = 2 GB RAM + proportional CPU
- 2 ACU baseline = 4 GB RAM (sufficient for working set)
- 16 ACU max = 32 GB RAM (handles batch jobs + peak online load)

### 2.2 Auto-Pause Configuration

```yaml
Auto-Pause: Disabled
Rationale: Financial applications require 24/7 availability
```

**Important:** Never enable auto-pause for production financial systems. The cold-start latency (30-60 seconds) is unacceptable for credit card transactions.

### 2.3 Create Serverless v2 Cluster

```bash
aws rds create-db-cluster \
  --db-cluster-identifier carddemo-aurora-serverless-cluster \
  --engine aurora-postgresql \
  --engine-version 15.4 \
  --master-username postgres \
  --master-user-password <secure-password> \
  --db-subnet-group-name carddemo-db-subnet-group \
  --vpc-security-group-ids sg-xxxxx \
  --serverless-v2-scaling-configuration MinCapacity=2,MaxCapacity=16 \
  --enable-http-endpoint \
  --storage-encrypted \
  --kms-key-id arn:aws:kms:us-east-1:123456789012:key/carddemo-db-key \
  --backup-retention-period 30 \
  --preferred-backup-window "03:00-04:00" \
  --preferred-maintenance-window "sun:04:00-sun:05:00" \
  --enable-cloudwatch-logs-exports '["postgresql"]' \
  --db-cluster-parameter-group-name carddemo-aurora-pg15

# Create writer instance
aws rds create-db-instance \
  --db-instance-identifier carddemo-aurora-serverless-writer \
  --db-instance-class db.serverless \
  --engine aurora-postgresql \
  --db-cluster-identifier carddemo-aurora-serverless-cluster

# Create reader instance (optional, for read scaling)
aws rds create-db-instance \
  --db-instance-identifier carddemo-aurora-serverless-reader-1 \
  --db-instance-class db.serverless \
  --engine aurora-postgresql \
  --db-cluster-identifier carddemo-aurora-serverless-cluster
```

---

## 3. Option B: Aurora Provisioned Configuration

### 3.1 Instance Class Selection

**Workload Analysis:**
- 500 concurrent users
- 10K transactions/hour peak
- 22 GB database size
- OLTP + batch processing

**Recommended Instance Classes:**

```yaml
Environment: Development/Test
  Instance Class: db.t4g.medium
  vCPU: 2
  RAM: 4 GB
  Network: Up to 5 Gbps
  Cost: ~$53/month
  Rationale: Cost-effective for non-production

Environment: Production (Primary)
  Instance Class: db.r6g.xlarge
  vCPU: 4
  RAM: 32 GB
  Network: Up to 10 Gbps
  Cost: ~$292/month
  Rationale: Memory-optimized for OLTP workload

Environment: Production (Alternative)
  Instance Class: db.r6g.large
  Instance Count: 2 (1 writer + 1 reader)
  vCPU: 2 per instance
  RAM: 16 GB per instance
  Cost: ~$292/month (2 instances)
  Rationale: Horizontal scaling for read-heavy workloads
```

**Instance Class Comparison:**

| Instance Class | vCPU | RAM | Storage | Network | Cost/Month | Use Case |
|---------------|------|-----|---------|---------|------------|----------|
| db.t4g.medium | 2 | 4 GB | EBS | 5 Gbps | $53 | Dev/Test |
| db.t4g.large | 2 | 8 GB | EBS | 5 Gbps | $106 | Small prod |
| db.r6g.large | 2 | 16 GB | EBS | 10 Gbps | $146 | Production |
| db.r6g.xlarge | 4 | 32 GB | EBS | 10 Gbps | $292 | Production |
| db.r6g.2xlarge | 8 | 64 GB | EBS | 10 Gbps | $584 | High load |

**Recommendation for CardDemo:**
- **Production:** db.r6g.xlarge (1 writer) + db.r6g.large (1 reader)
- **Total Cost:** ~$438/month
- **Rationale:** Writer handles all writes + some reads, reader handles reporting queries

### 3.2 Storage Configuration

```yaml
Storage Type: Aurora Storage (auto-scaling)
Initial Allocation: 10 GB (minimum)
Max Allocation: 128 TB (automatic)
IOPS: Automatic (scales with storage)
Throughput: Automatic

Storage Auto-Scaling:
  Enabled: Yes
  Threshold: 90% utilization
  Increment: 10 GB
```

**Storage Pricing:**
- $0.10 per GB-month
- $0.20 per 1M I/O requests
- No need to pre-provision IOPS (unlike RDS)

### 3.3 Create Provisioned Cluster

```bash
# Create Aurora cluster
aws rds create-db-cluster \
  --db-cluster-identifier carddemo-aurora-provisioned-cluster \
  --engine aurora-postgresql \
  --engine-version 15.4 \
  --master-username postgres \
  --master-user-password <secure-password> \
  --db-subnet-group-name carddemo-db-subnet-group \
  --vpc-security-group-ids sg-xxxxx \
  --storage-encrypted \
  --kms-key-id arn:aws:kms:us-east-1:123456789012:key/carddemo-db-key \
  --backup-retention-period 30 \
  --preferred-backup-window "03:00-04:00" \
  --preferred-maintenance-window "sun:04:00-sun:05:00" \
  --enable-cloudwatch-logs-exports '["postgresql"]' \
  --db-cluster-parameter-group-name carddemo-aurora-pg15 \
  --enable-iam-database-authentication

# Create writer instance (primary)
aws rds create-db-instance \
  --db-instance-identifier carddemo-aurora-writer \
  --db-instance-class db.r6g.xlarge \
  --engine aurora-postgresql \
  --db-cluster-identifier carddemo-aurora-provisioned-cluster \
  --publicly-accessible false \
  --auto-minor-version-upgrade true \
  --db-parameter-group-name carddemo-aurora-pg15-instance \
  --monitoring-interval 60 \
  --monitoring-role-arn arn:aws:iam::123456789012:role/rds-monitoring-role \
  --enable-performance-insights \
  --performance-insights-retention-period 7 \
  --performance-insights-kms-key-id arn:aws:kms:us-east-1:123456789012:key/carddemo-db-key

# Create reader instance (replica) - optional but recommended
aws rds create-db-instance \
  --db-instance-identifier carddemo-aurora-reader-1 \
  --db-instance-class db.r6g.large \
  --engine aurora-postgresql \
  --db-cluster-identifier carddemo-aurora-provisioned-cluster \
  --publicly-accessible false \
  --auto-minor-version-upgrade true \
  --db-parameter-group-name carddemo-aurora-pg15-instance \
  --monitoring-interval 60 \
  --monitoring-role-arn arn:aws:iam::123456789012:role/rds-monitoring-role \
  --enable-performance-insights \
  --performance-insights-retention-period 7 \
  --promotion-tier 1
```

### 3.4 Auto-Scaling for Provisioned Instances

**Configure Read Replica Auto-Scaling:**

```bash
# Register scalable target
aws application-autoscaling register-scalable-target \
  --service-namespace rds \
  --resource-id cluster:carddemo-aurora-provisioned-cluster \
  --scalable-dimension rds:cluster:ReadReplicaCount \
  --min-capacity 1 \
  --max-capacity 5

# Create scaling policy (CPU-based)
aws application-autoscaling put-scaling-policy \
  --service-namespace rds \
  --resource-id cluster:carddemo-aurora-provisioned-cluster \
  --scalable-dimension rds:cluster:ReadReplicaCount \
  --policy-name carddemo-aurora-cpu-scaling \
  --policy-type TargetTrackingScaling \
  --target-tracking-scaling-policy-configuration '{
    "TargetValue": 70.0,
    "PredefinedMetricSpecification": {
      "PredefinedMetricType": "RDSReaderAverageCPUUtilization"
    },
    "ScaleInCooldown": 300,
    "ScaleOutCooldown": 60
  }'

# Create scaling policy (Connection-based)
aws application-autoscaling put-scaling-policy \
  --service-namespace rds \
  --resource-id cluster:carddemo-aurora-provisioned-cluster \
  --scalable-dimension rds:cluster:ReadReplicaCount \
  --policy-name carddemo-aurora-connection-scaling \
  --policy-type TargetTrackingScaling \
  --target-tracking-scaling-policy-configuration '{
    "TargetValue": 700.0,
    "PredefinedMetricSpecification": {
      "PredefinedMetricType": "RDSReaderAverageDatabaseConnections"
    },
    "ScaleInCooldown": 300,
    "ScaleOutCooldown": 60
  }'
```

**Auto-Scaling Behavior:**
- **Scale Out:** When CPU > 70% or connections > 700 for 60 seconds
- **Scale In:** When CPU < 70% and connections < 700 for 300 seconds
- **Min Replicas:** 1 (always have 1 reader)
- **Max Replicas:** 5 (cost control)

### 3.5 Provisioned vs Serverless Cost Comparison

**Scenario: CardDemo Production Workload**

```
Serverless v2 (2-16 ACU):
  Average ACU: 4 (baseline + auto-scaling)
  ACU Cost: 4 ACU × 730 hours × $0.12 = $350.40/month
  Storage: 22 GB × $0.10 = $2.20/month
  I/O: 10M requests × $0.20 = $2.00/month
  Total: ~$355/month

Provisioned (db.r6g.xlarge + db.r6g.large):
  Writer: db.r6g.xlarge × 730 hours × $0.40 = $292/month
  Reader: db.r6g.large × 730 hours × $0.20 = $146/month
  Storage: 22 GB × $0.10 = $2.20/month
  I/O: 10M requests × $0.20 = $2.00/month
  Total: ~$442/month

Cost Difference: $87/month more for provisioned
Benefit: Predictable performance, no scaling delays
```

**When to Choose Provisioned:**
- Steady, predictable workload
- Need consistent performance (no scaling delays)
- Cost predictability required
- Workload runs 24/7 at similar load

**When to Choose Serverless v2:**
- Variable workload (spiky traffic)
- Dev/test environments
- Infrequent usage patterns
- Want automatic scaling without management

---

## 4. Connection Pooling with RDS Proxy

**Note:** RDS Proxy works with both Serverless v2 and Provisioned instances.

### 4.1 RDS Proxy Configuration

**Why RDS Proxy?**
- Reduces connection overhead (critical for serverless Lambda functions)
- Maintains connection pool during Aurora scaling events
- Provides connection multiplexing (1000s of app connections → 100s of DB connections)

**Recommended Settings:**

```yaml
Proxy Name: carddemo-proxy
Target Group: carddemo-aurora-cluster
Max Connections Per Proxy: 1000
Connection Borrow Timeout: 120 seconds
Max Idle Connections Percent: 50
Init Query: SET search_path TO carddemo, public;

Session Pinning Filters:
  - EXCLUDE_VARIABLE_SETS (allow connection reuse)
  
IAM Authentication: Enabled
Secrets Manager Integration: Enabled
  Secret ARN: arn:aws:secretsmanager:us-east-1:123456789012:secret:carddemo/db-credentials

Enhanced Logging: Enabled
  CloudWatch Log Group: /aws/rds/proxy/carddemo-proxy
```

### 4.2 Application Connection String

```
# Serverless v2 - Without RDS Proxy (direct connection)
postgresql://carddemo_app:password@carddemo-serverless-cluster.cluster-xxxxx.us-east-1.rds.amazonaws.com:5432/carddemo

# Provisioned - Without RDS Proxy (direct connection to writer)
postgresql://carddemo_app:password@carddemo-provisioned-cluster.cluster-xxxxx.us-east-1.rds.amazonaws.com:5432/carddemo

# Provisioned - Direct to reader endpoint (read-only queries)
postgresql://carddemo_app:password@carddemo-provisioned-cluster.cluster-ro-xxxxx.us-east-1.rds.amazonaws.com:5432/carddemo

# With RDS Proxy (recommended for both Serverless and Provisioned)
postgresql://carddemo_app:password@carddemo-proxy.proxy-xxxxx.us-east-1.rds.amazonaws.com:5432/carddemo
```

**Connection Strategy for Provisioned:**
```typescript
// Application connection configuration
const config = {
  // Write operations: Use writer endpoint or RDS Proxy
  writer: {
    host: 'carddemo-proxy.proxy-xxxxx.us-east-1.rds.amazonaws.com',
    port: 5432,
    database: 'carddemo',
    max: 100, // Connection pool size
  },
  
  // Read operations: Use reader endpoint (load balances across replicas)
  reader: {
    host: 'carddemo-provisioned-cluster.cluster-ro-xxxxx.us-east-1.rds.amazonaws.com',
    port: 5432,
    database: 'carddemo',
    max: 200, // Larger pool for read replicas
  }
};

// Prisma configuration for read replicas
// prisma/schema.prisma
datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")          // Writer
  directUrl = env("DIRECT_DATABASE_URL")  // Reader
}
```

---

## 5. Parameter Group Settings

**Note:** Parameter groups apply to both Serverless v2 and Provisioned instances.

### 5.1 Create Custom Parameter Groups

**For Cluster-Level Parameters:**
```bash
aws rds create-db-cluster-parameter-group \
  --db-cluster-parameter-group-name carddemo-aurora-pg15 \
  --db-parameter-group-family aurora-postgresql15 \
  --description "CardDemo optimized cluster parameter group for Aurora PostgreSQL 15"
```

**For Instance-Level Parameters (Provisioned only):**
```bash
aws rds create-db-parameter-group \
  --db-parameter-group-name carddemo-aurora-pg15-instance \
  --db-parameter-group-family aurora-postgresql15 \
  --description "CardDemo optimized instance parameter group for Aurora PostgreSQL 15"
```

**Note:** Serverless v2 uses cluster parameter group only. Provisioned instances use both cluster and instance parameter groups.

### 5.2 Memory Settings

**Cluster Parameter Group (applies to both Serverless and Provisioned):**

```sql
-- Shared buffers: 25% of RAM
-- Serverless v2: Automatically adjusted based on ACU
-- Provisioned: Set based on instance class
# For db.r6g.xlarge (32 GB RAM): 8 GB
# For db.r6g.large (16 GB RAM): 4 GB
shared_buffers = {DBInstanceClassMemory/4096}

-- Effective cache size: 50% of RAM (hint to query planner)
# For db.r6g.xlarge: 16 GB
# For db.r6g.large: 8 GB
effective_cache_size = {DBInstanceClassMemory/2048}

-- Work memory: Per-operation memory for sorts/joins
# 64 MB allows complex queries without temp files
work_mem = 64MB

-- Maintenance work memory: For VACUUM, CREATE INDEX
# 512 MB speeds up index creation and maintenance
maintenance_work_mem = 512MB

-- Temporary buffers: For temporary tables
temp_buffers = 32MB
```

**Instance Parameter Group (Provisioned only):**

```sql
-- Max connections: Based on instance class
# db.t4g.medium (4 GB): ~400 connections
# db.r6g.large (16 GB): ~1600 connections
# db.r6g.xlarge (32 GB): ~3200 connections
max_connections = LEAST({DBInstanceClassMemory/9531392}, 5000)

-- For Serverless v2, max_connections auto-scales with ACU
```

### 5.3 Query Planner Settings

```sql
-- Random page cost: Lower for SSD storage
-- Default is 4.0, SSD should be 1.1
random_page_cost = 1.1

-- Sequential page cost: Baseline for cost calculations
seq_page_cost = 1.0

-- Effective I/O concurrency: SSD can handle many concurrent I/O
effective_io_concurrency = 200

-- Default statistics target: Better query plans
-- Default is 100, increase for complex queries
default_statistics_target = 100

-- Enable partition pruning for transactions table
constraint_exclusion = partition

-- Enable JIT compilation for complex queries
jit = on
jit_above_cost = 100000
```

### 5.4 Write-Ahead Log (WAL) Settings

```sql
-- WAL buffers: Amount of shared memory for WAL data
wal_buffers = 16MB

-- Checkpoint settings: Balance between performance and recovery time
checkpoint_completion_target = 0.9
checkpoint_timeout = 15min
max_wal_size = 2GB
min_wal_size = 1GB

-- Synchronous commit: Balance between durability and performance
# For financial transactions: on (default)
# For non-critical operations: local (faster)
synchronous_commit = on
```

### 5.5 Connection Settings

```sql
-- Max connections: Handled by RDS Proxy
# Aurora Serverless v2 auto-scales connections
max_connections = LEAST({DBInstanceClassMemory/9531392}, 5000)

-- Connection timeout settings
tcp_keepalives_idle = 60
tcp_keepalives_interval = 10
tcp_keepalives_count = 6

-- Statement timeout: Prevent runaway queries
statement_timeout = 30s

-- Lock timeout: Prevent deadlocks
lock_timeout = 10s

-- Idle in transaction timeout: Clean up abandoned transactions
idle_in_transaction_session_timeout = 5min
```

### 5.6 Logging Settings

```sql
-- Log slow queries
log_min_duration_statement = 1000  # Log queries > 1 second

-- Log lock waits (detect contention)
log_lock_waits = on

-- Log temp file usage (detect queries needing more work_mem)
log_temp_files = 0  # Log all temp file usage

-- Log checkpoints (monitor I/O patterns)
log_checkpoints = on

-- Log connections and disconnections
log_connections = on
log_disconnections = on

-- Log statement type
log_statement = 'ddl'  # Log DDL statements only

-- Log duration of all statements
log_duration = off  # Use log_min_duration_statement instead
```

### 5.7 Auto-Explain Settings

```sql
-- Automatically log execution plans for slow queries
shared_preload_libraries = 'auto_explain'
auto_explain.log_min_duration = 1000  # Log plans for queries > 1 second
auto_explain.log_analyze = true
auto_explain.log_buffers = true
auto_explain.log_timing = true
auto_explain.log_triggers = true
auto_explain.log_verbose = false
auto_explain.log_nested_statements = true
```

### 5.8 Apply Parameter Groups

**For Cluster Parameter Group:**
```bash
aws rds modify-db-cluster-parameter-group \
  --db-cluster-parameter-group-name carddemo-aurora-pg15 \
  --parameters \
    "ParameterName=shared_buffers,ParameterValue={DBInstanceClassMemory/4096},ApplyMethod=pending-reboot" \
    "ParameterName=effective_cache_size,ParameterValue={DBInstanceClassMemory/2048},ApplyMethod=immediate" \
    "ParameterName=work_mem,ParameterValue=65536,ApplyMethod=immediate" \
    "ParameterName=maintenance_work_mem,ParameterValue=524288,ApplyMethod=immediate" \
    "ParameterName=random_page_cost,ParameterValue=1.1,ApplyMethod=immediate" \
    "ParameterName=effective_io_concurrency,ParameterValue=200,ApplyMethod=immediate" \
    "ParameterName=statement_timeout,ParameterValue=30000,ApplyMethod=immediate" \
    "ParameterName=lock_timeout,ParameterValue=10000,ApplyMethod=immediate" \
    "ParameterName=log_min_duration_statement,ParameterValue=1000,ApplyMethod=immediate"
```

**For Instance Parameter Group (Provisioned only):**
```bash
aws rds modify-db-parameter-group \
  --db-parameter-group-name carddemo-aurora-pg15-instance \
  --parameters \
    "ParameterName=max_connections,ParameterValue=LEAST({DBInstanceClassMemory/9531392},5000),ApplyMethod=pending-reboot"
```

**Apply to Cluster:**
```bash
# For Serverless v2
aws rds modify-db-cluster \
  --db-cluster-identifier carddemo-aurora-serverless-cluster \
  --db-cluster-parameter-group-name carddemo-aurora-pg15 \
  --apply-immediately

# For Provisioned
aws rds modify-db-cluster \
  --db-cluster-identifier carddemo-aurora-provisioned-cluster \
  --db-cluster-parameter-group-name carddemo-aurora-pg15 \
  --apply-immediately

# Apply instance parameter group to each provisioned instance
aws rds modify-db-instance \
  --db-instance-identifier carddemo-aurora-writer \
  --db-parameter-group-name carddemo-aurora-pg15-instance \
  --apply-immediately

aws rds modify-db-instance \
  --db-instance-identifier carddemo-aurora-reader-1 \
  --db-parameter-group-name carddemo-aurora-pg15-instance \
  --apply-immediately
```

---

## 6. Monitoring and Alerting

### 6.1 CloudWatch Metrics

**Key Metrics to Monitor (Both Serverless and Provisioned):**

```yaml
Database Connections:
  Metric: DatabaseConnections
  Threshold: > 80% of max
  Action: Scale up or investigate connection leaks
  Note: Serverless auto-scales, Provisioned may need instance upgrade

CPU Utilization:
  Metric: CPUUtilization
  Threshold: > 80% for 5 minutes
  Action: 
    - Serverless: Auto-scales to higher ACU
    - Provisioned: Add read replicas or upgrade instance class

Read/Write Latency:
  Metric: ReadLatency, WriteLatency
  Threshold: > 10ms (p99)
  Action: Investigate slow queries

Deadlocks:
  Metric: Deadlocks
  Threshold: > 0
  Action: Review transaction isolation levels
```

**Serverless v2 Specific Metrics:**

```yaml
ACU Utilization:
  Metric: ServerlessDatabaseCapacity
  Threshold: Sustained at max ACU
  Action: Increase max ACU setting
  
Scaling Events:
  Metric: ServerlessV2ScalingEvents
  Threshold: Frequent scaling (> 10/hour)
  Action: Adjust min/max ACU or consider provisioned
```

**Provisioned Specific Metrics:**

```yaml
Replication Lag (Read Replicas):
  Metric: AuroraReplicaLag
  Threshold: > 1000ms
  Action: Investigate read replica performance or add more replicas
  
Freeable Memory:
  Metric: FreeableMemory
  Threshold: < 20% of total
  Action: Upgrade to larger instance class
  
Swap Usage:
  Metric: SwapUsage
  Threshold: > 0 MB
  Action: Increase instance memory (upgrade instance class)
  
Read Replica Count:
  Metric: AuroraReplicaCount
  Threshold: Monitor auto-scaling behavior
  Action: Adjust auto-scaling policy if needed
```

### 6.2 Performance Insights

**Enable Performance Insights:**

```bash
# For Serverless v2
aws rds modify-db-cluster \
  --db-cluster-identifier carddemo-aurora-serverless-cluster \
  --enable-performance-insights \
  --performance-insights-retention-period 7

# For Provisioned (per instance)
aws rds modify-db-instance \
  --db-instance-identifier carddemo-aurora-writer \
  --enable-performance-insights \
  --performance-insights-retention-period 7 \
  --performance-insights-kms-key-id arn:aws:kms:us-east-1:123456789012:key/carddemo-db-key

aws rds modify-db-instance \
  --db-instance-identifier carddemo-aurora-reader-1 \
  --enable-performance-insights \
  --performance-insights-retention-period 7 \
  --performance-insights-kms-key-id arn:aws:kms:us-east-1:123456789012:key/carddemo-db-key
```

**Key Performance Insights Metrics:**
- Top SQL statements by execution time
- Wait events (lock waits, I/O waits)
- Database load (average active sessions)
- Per-instance performance (Provisioned only)

### 6.3 Enhanced Monitoring

**Enable Enhanced Monitoring (Provisioned only):**

```bash
# Create IAM role for enhanced monitoring
aws iam create-role \
  --role-name rds-monitoring-role \
  --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Principal": {"Service": "monitoring.rds.amazonaws.com"},
      "Action": "sts:AssumeRole"
    }]
  }'

aws iam attach-role-policy \
  --role-name rds-monitoring-role \
  --policy-arn arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole

# Enable on instances
aws rds modify-db-instance \
  --db-instance-identifier carddemo-aurora-writer \
  --monitoring-interval 60 \
  --monitoring-role-arn arn:aws:iam::123456789012:role/rds-monitoring-role

aws rds modify-db-instance \
  --db-instance-identifier carddemo-aurora-reader-1 \
  --monitoring-interval 60 \
  --monitoring-role-arn arn:aws:iam::123456789012:role/rds-monitoring-role
```

**Enhanced Monitoring Metrics (1-second granularity):**
- OS-level CPU utilization
- Memory usage (active, inactive, cached)
- Disk I/O (read/write IOPS, throughput)
- Network traffic
- Process list

**Note:** Enhanced Monitoring is only available for Provisioned instances, not Serverless v2.

---

## 7. Backup and Recovery

### 7.1 Automated Backups

**Configuration (Both Serverless and Provisioned):**

```yaml
Backup Retention Period: 30 days
Backup Window: 03:00-04:00 UTC (during low activity)
Copy Tags to Snapshots: Enabled
```

**Note:** Aurora backups are continuous and incremental, stored in S3. No performance impact during backup window.

### 7.2 Manual Snapshots

```bash
# Create manual snapshot before major changes (works for both deployment types)
# For Serverless v2
aws rds create-db-cluster-snapshot \
  --db-cluster-identifier carddemo-aurora-serverless-cluster \
  --db-cluster-snapshot-identifier carddemo-pre-migration-$(date +%Y%m%d)

# For Provisioned
aws rds create-db-cluster-snapshot \
  --db-cluster-identifier carddemo-aurora-provisioned-cluster \
  --db-cluster-snapshot-identifier carddemo-pre-migration-$(date +%Y%m%d)
```

### 7.3 Point-in-Time Recovery

**Configuration (Both Serverless and Provisioned):**

```yaml
Enabled: Yes (automatic with Aurora)
Recovery Window: 30 days (based on backup retention)
RPO: 5 minutes (continuous backup to S3)
RTO: 15 minutes (restore from snapshot + apply logs)
```

**Restore Process:**

```bash
# Restore to point in time (creates new cluster)
# For Serverless v2
aws rds restore-db-cluster-to-point-in-time \
  --source-db-cluster-identifier carddemo-aurora-serverless-cluster \
  --db-cluster-identifier carddemo-aurora-restored \
  --restore-to-time "2026-02-25T10:30:00Z" \
  --serverless-v2-scaling-configuration MinCapacity=2,MaxCapacity=16

# For Provisioned
aws rds restore-db-cluster-to-point-in-time \
  --source-db-cluster-identifier carddemo-aurora-provisioned-cluster \
  --db-cluster-identifier carddemo-aurora-restored \
  --restore-to-time "2026-02-25T10:30:00Z"

# Then create instances in the restored cluster
aws rds create-db-instance \
  --db-instance-identifier carddemo-aurora-restored-writer \
  --db-instance-class db.r6g.xlarge \
  --engine aurora-postgresql \
  --db-cluster-identifier carddemo-aurora-restored
```

---

## 8. Security Configuration

### 8.1 Encryption

**Configuration (Both Serverless and Provisioned):**

```yaml
Encryption at Rest:
  Enabled: Yes
  KMS Key: arn:aws:kms:us-east-1:123456789012:key/carddemo-db-key
  Note: Must be enabled at cluster creation, cannot be added later
  
Encryption in Transit:
  SSL/TLS: Required
  Minimum TLS Version: 1.2
  Certificate: rds-ca-2019
```

**Enforce SSL Connections:**

```sql
-- Require SSL for all connections
ALTER DATABASE carddemo SET ssl = on;

-- Require SSL for specific user
ALTER USER carddemo_app SET ssl = on;
```

### 8.2 Network Security

**Configuration (Both Serverless and Provisioned):**

```yaml
VPC: carddemo-vpc
Subnets: Private subnets only (no public access)
Security Group: carddemo-aurora-sg
  Inbound Rules:
    - Port 5432 from ECS security group
    - Port 5432 from Lambda security group
  Outbound Rules:
    - All traffic (for replication)

Publicly Accessible: No
```

**Note:** Provisioned instances can be in different AZs for high availability. Serverless v2 automatically spans multiple AZs.

### 8.3 IAM Database Authentication

**Configuration (Both Serverless and Provisioned):**

```sql
-- Create IAM-authenticated user
CREATE USER carddemo_iam_user;
GRANT rds_iam TO carddemo_iam_user;
GRANT carddemo_app TO carddemo_iam_user;
```

**Application Connection with IAM:**

```typescript
import { Signer } from '@aws-sdk/rds-signer';

const signer = new Signer({
  region: 'us-east-1',
  hostname: 'carddemo-aurora-cluster.cluster-xxxxx.us-east-1.rds.amazonaws.com',
  port: 5432,
  username: 'carddemo_iam_user'
});

const token = await signer.getAuthToken();

// Use token as password
const connection = await pg.connect({
  host: 'carddemo-aurora-cluster.cluster-xxxxx.us-east-1.rds.amazonaws.com',
  port: 5432,
  database: 'carddemo',
  user: 'carddemo_iam_user',
  password: token,
  ssl: true
});
```

---

## 9. Cost Optimization

### 9.1 Cost Estimation Comparison

**Serverless v2 Cost Estimation:**

```
ACU Pricing (us-east-1): $0.12 per ACU-hour

Development/Test (0.5-4 ACU):
  Average: 1 ACU
  Monthly cost: 1 ACU × 730 hours × $0.12 = $87.60

Production (2-16 ACU):
  Average: 4 ACU (baseline + auto-scaling)
  Monthly cost: 4 ACU × 730 hours × $0.12 = $350.40
```

**Provisioned Cost Estimation:**

```
Instance Pricing (us-east-1):
  db.t4g.medium: $0.073/hour
  db.r6g.large: $0.20/hour
  db.r6g.xlarge: $0.40/hour
  db.r6g.2xlarge: $0.80/hour

Development/Test (db.t4g.medium):
  Monthly cost: $0.073 × 730 hours = $53.29

Production (db.r6g.xlarge writer + db.r6g.large reader):
  Writer: $0.40 × 730 hours = $292.00
  Reader: $0.20 × 730 hours = $146.00
  Total: $438.00/month
```

### 9.2 Storage and I/O Cost (Both Deployment Types)

```
Storage Pricing: $0.10 per GB-month
I/O Pricing: $0.20 per 1M requests

Current (22 GB):
  Storage: 22 GB × $0.10 = $2.20/month
  I/O (estimated): 10M requests × $0.20 = $2.00/month

5-Year Projection (54 GB):
  Storage: 54 GB × $0.10 = $5.40/month
  I/O (estimated): 25M requests × $0.20 = $5.00/month
```

### 9.3 Total Monthly Cost Comparison

**Serverless v2 Production:**
```
ACU: $350.40
Storage: $2.20
I/O: $2.00
Backup Storage (30 days): $2.20
RDS Proxy: $0.015 per hour × 730 = $10.95
Total: ~$368/month
Annual: ~$4,416/year
```

**Provisioned Production:**
```
Writer Instance (db.r6g.xlarge): $292.00
Reader Instance (db.r6g.large): $146.00
Storage: $2.20
I/O: $2.00
Backup Storage (30 days): $2.20
RDS Proxy: $10.95
Total: ~$455/month
Annual: ~$5,460/year
```

**Cost Difference:** $87/month ($1,044/year) more for Provisioned

**When Provisioned is More Cost-Effective:**
- Workload runs at high capacity 24/7
- Serverless would average > 6 ACU continuously
- Need predictable monthly costs
- Require maximum performance consistency

**When Serverless v2 is More Cost-Effective:**
- Variable workload (spiky traffic)
- Average < 4 ACU utilization
- Dev/test environments
- Infrequent usage patterns

### 9.4 Reserved Instance Pricing (Provisioned Only)

**1-Year Reserved Instance (No Upfront):**
```
db.r6g.xlarge: $0.27/hour (33% savings)
  Monthly: $197.10 (vs $292.00 on-demand)
  Annual savings: $1,138.80

db.r6g.large: $0.135/hour (33% savings)
  Monthly: $98.55 (vs $146.00 on-demand)
  Annual savings: $569.40

Total Annual Savings: $1,708.20
```

**3-Year Reserved Instance (All Upfront):**
```
db.r6g.xlarge: $0.18/hour (55% savings)
  Monthly: $131.40 (vs $292.00 on-demand)
  3-year savings: $5,781.60

db.r6g.large: $0.09/hour (55% savings)
  Monthly: $65.70 (vs $146.00 on-demand)
  3-year savings: $2,890.80

Total 3-Year Savings: $8,672.40
```

**Recommendation:** For production workloads with predictable usage, Reserved Instances provide significant cost savings over Serverless v2.

---

## 10. Maintenance Windows

### 10.1 Recommended Maintenance Schedule

**Configuration (Both Serverless and Provisioned):**

```yaml
Preferred Maintenance Window: Sun:03:00-Sun:04:00 UTC
Auto Minor Version Upgrade: Enabled (for security patches)
```

**Note:** 
- Serverless v2: Maintenance is seamless with minimal downtime
- Provisioned: Maintenance may cause brief connection interruption (30-60 seconds)

### 10.2 Maintenance Tasks

**Weekly:**
- Review slow query log
- Check for table bloat (pg_stat_user_tables)
- Monitor index usage (pg_stat_user_indexes)

**Monthly:**
- Review and optimize slow queries
- Analyze partition performance
- Review backup retention and costs

**Quarterly:**
- Major version upgrade planning
- Capacity planning review
- Disaster recovery drill

---

## 11. Troubleshooting Guide

### 11.1 High CPU Usage

```sql
-- Find CPU-intensive queries
SELECT 
    pid,
    usename,
    application_name,
    state,
    query_start,
    state_change,
    query
FROM pg_stat_activity
WHERE state = 'active'
ORDER BY query_start;

-- Terminate long-running query
SELECT pg_terminate_backend(pid);
```

### 11.2 Connection Pool Exhaustion

```sql
-- Check current connections
SELECT 
    datname,
    usename,
    application_name,
    state,
    COUNT(*)
FROM pg_stat_activity
GROUP BY datname, usename, application_name, state
ORDER BY COUNT(*) DESC;

-- Kill idle connections
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE state = 'idle'
  AND state_change < NOW() - INTERVAL '10 minutes';
```

### 11.3 Lock Contention

```sql
-- Find blocking queries
SELECT 
    blocked_locks.pid AS blocked_pid,
    blocked_activity.usename AS blocked_user,
    blocking_locks.pid AS blocking_pid,
    blocking_activity.usename AS blocking_user,
    blocked_activity.query AS blocked_statement,
    blocking_activity.query AS blocking_statement
FROM pg_catalog.pg_locks blocked_locks
JOIN pg_catalog.pg_stat_activity blocked_activity ON blocked_activity.pid = blocked_locks.pid
JOIN pg_catalog.pg_locks blocking_locks 
    ON blocking_locks.locktype = blocked_locks.locktype
    AND blocking_locks.database IS NOT DISTINCT FROM blocked_locks.database
    AND blocking_locks.relation IS NOT DISTINCT FROM blocked_locks.relation
    AND blocking_locks.page IS NOT DISTINCT FROM blocked_locks.page
    AND blocking_locks.tuple IS NOT DISTINCT FROM blocked_locks.tuple
    AND blocking_locks.virtualxid IS NOT DISTINCT FROM blocked_locks.virtualxid
    AND blocking_locks.transactionid IS NOT DISTINCT FROM blocked_locks.transactionid
    AND blocking_locks.classid IS NOT DISTINCT FROM blocked_locks.classid
    AND blocking_locks.objid IS NOT DISTINCT FROM blocked_locks.objid
    AND blocking_locks.objsubid IS NOT DISTINCT FROM blocked_locks.objsubid
    AND blocking_locks.pid != blocked_locks.pid
JOIN pg_catalog.pg_stat_activity blocking_activity ON blocking_activity.pid = blocking_locks.pid
WHERE NOT blocked_locks.granted;
```

---

## 12. Migration Checklist

### 12.1 Serverless v2 Checklist

- [ ] Create Aurora Serverless v2 cluster with recommended ACU settings (2-16)
- [ ] Apply custom cluster parameter group
- [ ] Configure RDS Proxy
- [ ] Enable Performance Insights
- [ ] Configure automated backups (30-day retention)
- [ ] Enable encryption at rest (KMS)
- [ ] Configure security groups (private subnets only)
- [ ] Create IAM database users
- [ ] Set up CloudWatch alarms
- [ ] Test connection from ECS/Lambda
- [ ] Run V1__initial_schema.sql
- [ ] Run V2__seed_reference_data.sql
- [ ] Migrate data from mainframe
- [ ] Run validate_migration.sql
- [ ] Perform load testing
- [ ] Document connection strings in Secrets Manager
- [ ] Schedule maintenance windows
- [ ] Create runbooks for common operations

### 12.2 Provisioned Checklist

- [ ] Create Aurora Provisioned cluster
- [ ] Create writer instance (db.r6g.xlarge recommended)
- [ ] Create reader instance(s) (db.r6g.large recommended)
- [ ] Configure read replica auto-scaling (1-5 replicas)
- [ ] Apply custom cluster parameter group
- [ ] Apply custom instance parameter group
- [ ] Configure RDS Proxy
- [ ] Enable Performance Insights (per instance)
- [ ] Enable Enhanced Monitoring (per instance)
- [ ] Configure automated backups (30-day retention)
- [ ] Enable encryption at rest (KMS)
- [ ] Configure security groups (private subnets only)
- [ ] Create IAM database users
- [ ] Set up CloudWatch alarms (including replica lag)
- [ ] Test connection from ECS/Lambda
- [ ] Test reader endpoint load balancing
- [ ] Run V1__initial_schema.sql
- [ ] Run V2__seed_reference_data.sql
- [ ] Migrate data from mainframe
- [ ] Run validate_migration.sql
- [ ] Perform load testing (test auto-scaling)
- [ ] Document connection strings in Secrets Manager
- [ ] Schedule maintenance windows
- [ ] Create runbooks for common operations
- [ ] Consider Reserved Instances for cost savings

---

## 13. Decision Matrix: Serverless v2 vs Provisioned

| Factor | Serverless v2 | Provisioned | Winner |
|--------|---------------|-------------|--------|
| **Workload Pattern** | Variable, spiky | Steady, predictable | Depends |
| **Cost (Low Usage)** | $88-$350/month | $438/month | Serverless |
| **Cost (High Usage)** | $350+/month | $438/month (with RI: $295/month) | Provisioned |
| **Scaling** | Automatic (seconds) | Manual/Auto (minutes) | Serverless |
| **Performance Consistency** | Variable during scaling | Consistent | Provisioned |
| **Connection Handling** | Scales with capacity | Fixed per instance | Serverless |
| **Management Overhead** | Minimal | Moderate | Serverless |
| **Read Replicas** | Limited control | Full control | Provisioned |
| **Enhanced Monitoring** | Not available | Available | Provisioned |
| **Reserved Pricing** | Not available | 33-55% savings | Provisioned |
| **Dev/Test** | Ideal | Overkill | Serverless |
| **Production (24/7)** | Good | Better | Provisioned |

**Recommendation for CardDemo:**

- **Development/Test:** Serverless v2 (0.5-4 ACU)
- **Production (Variable Load):** Serverless v2 (2-16 ACU)
- **Production (Steady Load):** Provisioned (db.r6g.xlarge + db.r6g.large with Reserved Instances)

---

## 10. Maintenance Windows

- [ ] Create Aurora cluster with recommended ACU settings
- [ ] Apply custom parameter group
- [ ] Configure RDS Proxy
- [ ] Enable Performance Insights
- [ ] Configure automated backups (30-day retention)
- [ ] Enable encryption at rest (KMS)
- [ ] Configure security groups (private subnets only)
- [ ] Create IAM database users
- [ ] Set up CloudWatch alarms
- [ ] Test connection from ECS/Lambda
- [ ] Run V1__initial_schema.sql
- [ ] Run V2__seed_reference_data.sql
- [ ] Migrate data from mainframe
- [ ] Run validate_migration.sql
- [ ] Perform load testing
- [ ] Document connection strings in Secrets Manager
- [ ] Schedule maintenance windows
- [ ] Create runbooks for common operations

---

## Summary

This Aurora Configuration Guide provides comprehensive instructions for deploying CardDemo on both Aurora Serverless v2 and Aurora Provisioned instances.

**Key Takeaways:**

1. **Serverless v2** is ideal for:
   - Variable workloads with unpredictable traffic
   - Development and test environments
   - Applications requiring automatic scaling
   - Cost optimization for low-utilization periods

2. **Provisioned** is ideal for:
   - Steady, predictable workloads running 24/7
   - Maximum performance consistency
   - Cost predictability with Reserved Instances
   - Full control over read replica configuration

3. **Both deployment types** support:
   - RDS Proxy for connection pooling
   - Encryption at rest and in transit
   - Automated backups and point-in-time recovery
   - Performance Insights
   - IAM database authentication

4. **Cost Comparison** (Production):
   - Serverless v2: ~$368/month
   - Provisioned (On-Demand): ~$455/month
   - Provisioned (1-Year RI): ~$306/month (best value for 24/7 workloads)

**Recommended Configuration for CardDemo:**
- **Dev/Test:** Serverless v2 (0.5-4 ACU) - $88/month
- **Production:** Provisioned (db.r6g.xlarge + db.r6g.large) with 1-Year Reserved Instances - $306/month

For questions or support, refer to the troubleshooting section or contact the database team.

---

**Document End**

