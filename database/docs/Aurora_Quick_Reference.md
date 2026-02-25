# Aurora PostgreSQL Quick Reference Guide
## Serverless v2 vs Provisioned Comparison for CardDemo

**Last Updated:** February 25, 2026

---

## Quick Decision Tree

```
Do you have predictable, steady 24/7 workload?
├─ YES → Use Provisioned with Reserved Instances
│         Cost: $306/month (1-Year RI)
│         Performance: Consistent
│
└─ NO → Use Serverless v2
          Cost: $88-$368/month (scales with load)
          Performance: Auto-scales
```

---

## Side-by-Side Comparison

| Feature | Serverless v2 | Provisioned |
|---------|---------------|-------------|
| **Scaling** | Automatic (seconds) | Manual or auto-scaling (minutes) |
| **Min Cost** | $88/month (0.5 ACU) | $53/month (db.t4g.medium) |
| **Prod Cost** | $368/month (2-16 ACU) | $455/month on-demand<br>$306/month (1-Year RI) |
| **Performance** | Variable during scaling | Consistent |
| **Management** | Minimal | Moderate |
| **Read Replicas** | Auto-managed | Manual configuration |
| **Enhanced Monitoring** | ❌ Not available | ✅ Available |
| **Reserved Pricing** | ❌ Not available | ✅ 33-55% savings |
| **Best For** | Variable workloads, dev/test | Steady workloads, production |

---

## Configuration Commands

### Serverless v2 Setup

```bash
# Create cluster
aws rds create-db-cluster \
  --db-cluster-identifier carddemo-aurora-serverless \
  --engine aurora-postgresql \
  --engine-version 15.4 \
  --serverless-v2-scaling-configuration MinCapacity=2,MaxCapacity=16 \
  --master-username postgres \
  --master-user-password <password>

# Create writer instance
aws rds create-db-instance \
  --db-instance-identifier carddemo-serverless-writer \
  --db-instance-class db.serverless \
  --engine aurora-postgresql \
  --db-cluster-identifier carddemo-aurora-serverless
```

### Provisioned Setup

```bash
# Create cluster
aws rds create-db-cluster \
  --db-cluster-identifier carddemo-aurora-provisioned \
  --engine aurora-postgresql \
  --engine-version 15.4 \
  --master-username postgres \
  --master-user-password <password>

# Create writer instance
aws rds create-db-instance \
  --db-instance-identifier carddemo-writer \
  --db-instance-class db.r6g.xlarge \
  --engine aurora-postgresql \
  --db-cluster-identifier carddemo-aurora-provisioned

# Create reader instance
aws rds create-db-instance \
  --db-instance-identifier carddemo-reader-1 \
  --db-instance-class db.r6g.large \
  --engine aurora-postgresql \
  --db-cluster-identifier carddemo-aurora-provisioned
```

---

## Connection Strings

### Serverless v2

```
# Writer endpoint
postgresql://user:pass@carddemo-serverless.cluster-xxxxx.us-east-1.rds.amazonaws.com:5432/carddemo

# Via RDS Proxy (recommended)
postgresql://user:pass@carddemo-proxy.proxy-xxxxx.us-east-1.rds.amazonaws.com:5432/carddemo
```

### Provisioned

```
# Writer endpoint
postgresql://user:pass@carddemo-provisioned.cluster-xxxxx.us-east-1.rds.amazonaws.com:5432/carddemo

# Reader endpoint (load-balanced across replicas)
postgresql://user:pass@carddemo-provisioned.cluster-ro-xxxxx.us-east-1.rds.amazonaws.com:5432/carddemo

# Via RDS Proxy (recommended)
postgresql://user:pass@carddemo-proxy.proxy-xxxxx.us-east-1.rds.amazonaws.com:5432/carddemo
```

---

## Recommended Instance Classes (Provisioned)

| Environment | Writer | Reader | Monthly Cost |
|-------------|--------|--------|--------------|
| Dev/Test | db.t4g.medium | None | $53 |
| Small Prod | db.r6g.large | db.r6g.large | $292 |
| **Production** | **db.r6g.xlarge** | **db.r6g.large** | **$438 ($306 with RI)** |
| High Load | db.r6g.2xlarge | db.r6g.xlarge | $730 |

---

## Key Metrics to Monitor

### Serverless v2

```yaml
ServerlessDatabaseCapacity: Current ACU usage
CPUUtilization: CPU percentage
DatabaseConnections: Active connections
ReadLatency / WriteLatency: Query performance
```

### Provisioned

```yaml
CPUUtilization: CPU percentage per instance
FreeableMemory: Available RAM
DatabaseConnections: Active connections per instance
AuroraReplicaLag: Replication delay (readers)
ReadLatency / WriteLatency: Query performance
```

---

## Auto-Scaling Configuration

### Serverless v2

```yaml
# Automatic - no configuration needed
Min ACU: 2
Max ACU: 16
Scales in seconds based on load
```

### Provisioned

```bash
# Configure read replica auto-scaling
aws application-autoscaling register-scalable-target \
  --service-namespace rds \
  --resource-id cluster:carddemo-aurora-provisioned \
  --scalable-dimension rds:cluster:ReadReplicaCount \
  --min-capacity 1 \
  --max-capacity 5

aws application-autoscaling put-scaling-policy \
  --service-namespace rds \
  --resource-id cluster:carddemo-aurora-provisioned \
  --scalable-dimension rds:cluster:ReadReplicaCount \
  --policy-name cpu-scaling \
  --policy-type TargetTrackingScaling \
  --target-tracking-scaling-policy-configuration '{
    "TargetValue": 70.0,
    "PredefinedMetricSpecification": {
      "PredefinedMetricType": "RDSReaderAverageCPUUtilization"
    }
  }'
```

---

## Cost Optimization Tips

### Serverless v2

1. Set appropriate min/max ACU based on actual usage
2. Use RDS Proxy to reduce connection overhead
3. Monitor ACU usage and adjust limits
4. Consider provisioned if sustained at max ACU

### Provisioned

1. **Use Reserved Instances** for production (33-55% savings)
2. Right-size instances based on actual usage
3. Use auto-scaling for read replicas
4. Schedule non-critical workloads during off-peak
5. Use reader endpoints for reporting queries

---

## Common Operations

### Scale Serverless v2

```bash
aws rds modify-db-cluster \
  --db-cluster-identifier carddemo-aurora-serverless \
  --serverless-v2-scaling-configuration MinCapacity=4,MaxCapacity=32
```

### Scale Provisioned (Vertical)

```bash
# Upgrade writer instance
aws rds modify-db-instance \
  --db-instance-identifier carddemo-writer \
  --db-instance-class db.r6g.2xlarge \
  --apply-immediately
```

### Add Read Replica (Provisioned)

```bash
aws rds create-db-instance \
  --db-instance-identifier carddemo-reader-2 \
  --db-instance-class db.r6g.large \
  --engine aurora-postgresql \
  --db-cluster-identifier carddemo-aurora-provisioned
```

### Create Snapshot

```bash
# Works for both Serverless and Provisioned
aws rds create-db-cluster-snapshot \
  --db-cluster-identifier carddemo-aurora-<serverless|provisioned> \
  --db-cluster-snapshot-identifier carddemo-snapshot-$(date +%Y%m%d)
```

---

## Troubleshooting Quick Reference

### High CPU

```sql
-- Find CPU-intensive queries
SELECT pid, usename, query_start, state, query
FROM pg_stat_activity
WHERE state = 'active'
ORDER BY query_start;
```

### Connection Issues

```sql
-- Check current connections
SELECT datname, usename, COUNT(*)
FROM pg_stat_activity
GROUP BY datname, usename;

-- Kill idle connections
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE state = 'idle' AND state_change < NOW() - INTERVAL '10 minutes';
```

### Replication Lag (Provisioned)

```bash
# Check replica lag via CloudWatch
aws cloudwatch get-metric-statistics \
  --namespace AWS/RDS \
  --metric-name AuroraReplicaLag \
  --dimensions Name=DBInstanceIdentifier,Value=carddemo-reader-1 \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Average
```

---

## When to Switch

### From Serverless v2 to Provisioned

**Indicators:**
- Sustained at max ACU (16+) for > 80% of time
- Need consistent performance (no scaling delays)
- Want to use Reserved Instances for cost savings
- Require Enhanced Monitoring

**Action:**
1. Create provisioned cluster
2. Restore from Serverless snapshot
3. Test performance
4. Switch application connection strings

### From Provisioned to Serverless v2

**Indicators:**
- Variable workload (< 50% utilization)
- Paying for unused capacity
- Want automatic scaling
- Don't need Enhanced Monitoring

**Action:**
1. Create Serverless v2 cluster
2. Restore from Provisioned snapshot
3. Test auto-scaling behavior
4. Switch application connection strings

---

## Support Resources

- **Full Configuration Guide:** [Aurora_Configuration_Guide.md](Aurora_Configuration_Guide.md)
- **AWS Documentation:** https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/
- **Pricing Calculator:** https://calculator.aws/
- **Database Team:** database-team@example.com

---

**Document Version:** 1.0  
**Last Updated:** February 25, 2026
