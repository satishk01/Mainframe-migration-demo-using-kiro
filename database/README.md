# CardDemo Database Migration - Aurora PostgreSQL

Complete database schema and migration scripts for migrating the CardDemo mainframe application from VSAM to Aurora PostgreSQL.

## 📁 Directory Structure

```
database/
├── migrations/
│   ├── V1__initial_schema.sql          # Main schema creation
│   └── V2__seed_reference_data.sql     # Reference data and lookups
├── scripts/
│   └── validate_migration.sql          # Data validation and reconciliation
├── docs/
│   └── Aurora_Configuration_Guide.md   # Aurora optimization guide
└── README.md                            # This file
```

## 🎯 Overview

This database schema migrates 7 VSAM files to 11 PostgreSQL tables with:
- **PCI-DSS compliance** (card number tokenization, CVV not stored)
- **Row-level security** (RLS policies for multi-tenant access)
- **Partitioning** (transactions table partitioned by month)
- **Audit trails** (comprehensive logging for compliance)
- **Financial precision** (NUMERIC types for all monetary values)

## 📊 COBOL to PostgreSQL Mapping

| VSAM File | COBOL Copybook | PostgreSQL Table | Records (Est.) |
|-----------|----------------|------------------|----------------|
| USRSECDT | CSUSR01Y | users | 50 |
| CUSTDAT | CVCUS01Y | customers | 450,000 |
| ACCTDAT | CVACT01Y | accounts | 500,000 |
| CARDDAT | CVACT02Y | credit_cards | 750,000 |
| CARDXREF | CVACT03Y | card_account_xref | 750,000 |
| TRANSACT | CVTRA05Y | transactions | 60,000,000 |
| TCATBAL | CVTRA01Y | transaction_category_balances | 2,000,000 |

## 🚀 Quick Start

### Prerequisites

- Aurora PostgreSQL 15.x cluster
- PostgreSQL client (psql) or database tool
- Flyway (optional, for versioned migrations)

### Step 1: Create Aurora Cluster

```bash
aws rds create-db-cluster \
  --db-cluster-identifier carddemo-aurora-cluster \
  --engine aurora-postgresql \
  --engine-version 15.4 \
  --master-username postgres \
  --master-user-password <secure-password> \
  --db-subnet-group-name carddemo-db-subnet-group \
  --vpc-security-group-ids sg-xxxxx \
  --serverless-v2-scaling-configuration MinCapacity=2,MaxCapacity=16 \
  --enable-http-endpoint \
  --storage-encrypted \
  --kms-key-id arn:aws:kms:us-east-1:123456789012:key/carddemo-db-key
```

### Step 2: Run Schema Migration

```bash
# Connect to Aurora cluster
psql -h carddemo-aurora-cluster.cluster-xxxxx.us-east-1.rds.amazonaws.com \
     -U postgres \
     -d postgres

# Run migrations in order
\i migrations/V1__initial_schema.sql
\i migrations/V2__seed_reference_data.sql
```

### Step 3: Migrate Data from Mainframe

```bash
# Extract data from mainframe VSAM files (COBOL programs)
# Transfer to S3
# Load using AWS Glue or COPY command

# Example COPY command for customers
\copy carddemo.customers FROM 's3://carddemo-migration/customers.csv' 
  WITH (FORMAT csv, HEADER true, DELIMITER ',');
```

### Step 4: Validate Migration

```bash
# Run validation script
psql -h carddemo-aurora-cluster.cluster-xxxxx.us-east-1.rds.amazonaws.com \
     -U postgres \
     -d carddemo \
     -f scripts/validate_migration.sql
```

## 📋 Schema Highlights

### 1. PCI-DSS Compliance

**Card Number Tokenization:**
```sql
-- Card numbers are tokenized with UUID
card_number_token UUID PRIMARY KEY DEFAULT gen_random_uuid()

-- Only masked version stored
card_number_masked VARCHAR(19)  -- "4000XXXXXX001234"

-- First 6 and last 4 stored separately for BIN routing and display
card_number_first6 VARCHAR(6)
card_number_last4 VARCHAR(4)
```

**CVV Not Stored:**
```sql
-- CVV hash only (if verification needed)
cvv_hash VARCHAR(64)  -- SHA-256 hash, NOT plain text
```

### 2. Row-Level Security (RLS)

```sql
-- Enable RLS on sensitive tables
ALTER TABLE carddemo.accounts ENABLE ROW LEVEL SECURITY;

-- Admin users can access all rows
CREATE POLICY admin_all_access ON carddemo.accounts
    FOR ALL TO PUBLIC
    USING (current_setting('app.user_type', true) = 'A');

-- Regular users can only access assigned accounts
CREATE POLICY user_assigned_accounts ON carddemo.accounts
    FOR SELECT TO PUBLIC
    USING (
        current_setting('app.user_type', true) = 'U' AND
        account_id::TEXT = ANY(string_to_array(current_setting('app.assigned_accounts', true), ','))
    );
```

**Application Usage:**
```typescript
// Set session variables before queries
await prisma.$executeRaw`SET app.user_type = 'U'`;
await prisma.$executeRaw`SET app.assigned_accounts = '00000000001,00000000002'`;

// Now queries automatically filtered by RLS
const accounts = await prisma.account.findMany();
```

### 3. Partitioning (Transactions)

```sql
-- Partitioned by month for performance
CREATE TABLE carddemo.transactions (
    ...
    transaction_date DATE NOT NULL GENERATED ALWAYS AS (DATE(original_timestamp)) STORED
) PARTITION BY RANGE (transaction_date);

-- Monthly partitions
CREATE TABLE carddemo.transactions_2026_01 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
```

**Benefits:**
- Faster queries with partition pruning
- Easier archival (detach old partitions)
- Better vacuum performance

### 4. Audit Trail

```sql
-- Comprehensive audit logging
CREATE TABLE carddemo.audit_log (
    id BIGSERIAL PRIMARY KEY,
    timestamp TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    user_id VARCHAR(8) NOT NULL,
    action VARCHAR(50) NOT NULL,
    resource VARCHAR(100) NOT NULL,
    ip_address INET,
    result VARCHAR(20) NOT NULL,
    changes JSONB  -- {"creditLimit": {"old": 5000, "new": 7500}}
);
```

### 5. Financial Precision

```sql
-- All monetary fields use NUMERIC(15,2)
-- NEVER use FLOAT or DOUBLE for money!
current_balance NUMERIC(15,2) NOT NULL DEFAULT 0.00
credit_limit NUMERIC(15,2) NOT NULL
transaction_amount NUMERIC(15,2) NOT NULL
```

**COBOL Mapping:**
```cobol
COBOL: ACCT-CURR-BAL PIC S9(10)V99 COMP-3
PostgreSQL: current_balance NUMERIC(15,2)

COBOL: TRAN-AMT PIC S9(09)V99 COMP-3
PostgreSQL: transaction_amount NUMERIC(15,2)
```

## 🔍 Key Indexes

### Performance-Critical Indexes

```sql
-- Account lookup by customer
CREATE INDEX idx_accounts_customer_id ON carddemo.accounts(customer_id);

-- Transaction lookup by card and date (most common query)
CREATE INDEX idx_transactions_card_timestamp 
    ON carddemo.transactions(card_number_token, original_timestamp DESC);

-- Transaction lookup by account and date range
CREATE INDEX idx_transactions_account_date 
    ON carddemo.transactions(account_id, transaction_date DESC);

-- Partial index for active cards only
CREATE INDEX idx_credit_cards_active 
    ON carddemo.credit_cards(card_status) WHERE card_status = 'Y';
```

## 📈 Views for Common Queries

### Account Summary View (COACTVWC Screen)

```sql
CREATE VIEW carddemo.v_account_summary AS
SELECT 
    a.account_id,
    a.current_balance,
    a.credit_limit,
    a.available_credit,
    c.first_name,
    c.last_name,
    COUNT(cc.card_number_token) AS card_count
FROM carddemo.accounts a
INNER JOIN carddemo.customers c ON a.customer_id = c.customer_id
LEFT JOIN carddemo.credit_cards cc ON cc.account_id = a.account_id
GROUP BY a.account_id, c.customer_id;
```

### Transaction List View (COTRN00C Screen)

```sql
CREATE VIEW carddemo.v_transaction_list AS
SELECT 
    t.transaction_id,
    t.transaction_date,
    t.transaction_amount,
    t.merchant_name,
    cc.card_number_masked,
    t.account_id
FROM carddemo.transactions t
INNER JOIN carddemo.credit_cards cc ON t.card_number_token = cc.card_number_token;
```

## 🔐 Security Best Practices

### 1. Secrets Management

```bash
# Store database credentials in AWS Secrets Manager
aws secretsmanager create-secret \
  --name carddemo/db-credentials \
  --secret-string '{
    "username": "carddemo_app",
    "password": "<secure-password>",
    "host": "carddemo-aurora-cluster.cluster-xxxxx.us-east-1.rds.amazonaws.com",
    "port": 5432,
    "dbname": "carddemo"
  }'
```

### 2. IAM Database Authentication

```sql
-- Create IAM-authenticated user
CREATE USER carddemo_iam_user;
GRANT rds_iam TO carddemo_iam_user;
GRANT carddemo_app TO carddemo_iam_user;
```

### 3. Encryption

- **At Rest:** AWS KMS encryption enabled
- **In Transit:** TLS 1.3 required
- **PII Fields:** SSN encrypted via application-level encryption

## 📊 Monitoring Queries

### Check Table Sizes

```sql
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size,
    pg_size_pretty(pg_relation_size(schemaname||'.'||tablename)) AS table_size,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename) - 
                   pg_relation_size(schemaname||'.'||tablename)) AS index_size
FROM pg_tables
WHERE schemaname = 'carddemo'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;
```

### Check Index Usage

```sql
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_scan AS times_used,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM pg_stat_user_indexes
WHERE schemaname = 'carddemo'
ORDER BY idx_scan ASC;
```

### Check Slow Queries

```sql
SELECT 
    query,
    calls,
    total_exec_time,
    mean_exec_time,
    max_exec_time
FROM pg_stat_statements
WHERE query NOT LIKE '%pg_stat%'
ORDER BY mean_exec_time DESC
LIMIT 10;
```

## 🛠️ Maintenance Tasks

### Weekly

```sql
-- Analyze tables for query planner
ANALYZE carddemo.accounts;
ANALYZE carddemo.transactions;

-- Check for table bloat
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
FROM pg_tables
WHERE schemaname = 'carddemo'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;
```

### Monthly

```sql
-- Vacuum analyze (Aurora auto-vacuum handles this, but manual for critical tables)
VACUUM ANALYZE carddemo.transactions;

-- Reindex if needed (rarely required on Aurora)
REINDEX TABLE CONCURRENTLY carddemo.transactions;
```

## 📚 Additional Resources

- [Aurora Configuration Guide](docs/Aurora_Configuration_Guide.md) - Comprehensive guide for both Serverless v2 and Provisioned
- [Aurora Quick Reference](docs/Aurora_Quick_Reference.md) - Side-by-side comparison and quick commands
- [Business Requirements](../Business_Requirements.md) - Functional requirements
- [Technical Analysis](../Technical_Analysis_Document.md) - Architecture and design

## 🤝 Support

For issues or questions:
1. Check validation script output
2. Review CloudWatch logs
3. Check Performance Insights
4. Contact database team

---

**Migration Status:** Ready for Production  
**Last Updated:** February 25, 2026  
**Schema Version:** 1.0
