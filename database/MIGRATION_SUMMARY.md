# CardDemo Database Migration Summary

## Executive Summary

Complete Aurora PostgreSQL DDL scripts generated for migrating CardDemo mainframe application from VSAM to cloud-native database.

**Migration Scope:**
- 7 VSAM files → 11 PostgreSQL tables
- 64M records (current) → 159M records (5-year projection)
- 22 GB → 54 GB storage
- PCI-DSS compliant design
- Zero data loss requirement

---

## Files Generated

### 1. V1__initial_schema.sql (Primary Migration)
**Size:** ~1,200 lines  
**Purpose:** Complete schema creation

**Tables Created:**
1. `users` - User authentication (USRSECDT → 50 records)
2. `customers` - Customer master (CUSTDAT → 450K records)
3. `accounts` - Account master (ACCTDAT → 500K records)
4. `credit_cards` - Card master with tokenization (CARDDAT → 750K records)
5. `card_account_xref` - Cross-reference (CARDXREF → 750K records)
6. `transactions` - Transaction records, partitioned (TRANSACT → 60M records)
7. `transaction_category_balances` - Category balances (TCATBAL → 2M records)
8. `interest_calculations` - Audit trail for CBACT04C batch
9. `batch_job_runs` - Operational tracking
10. `audit_log` - Compliance audit trail

**Key Features:**
- ✅ All COBOL PIC clauses mapped to PostgreSQL types
- ✅ COMP-3 packed decimals → NUMERIC(15,2)
- ✅ PIC X → VARCHAR/CHAR
- ✅ PIC 9 → INTEGER/BIGINT
- ✅ Date strings → DATE/TIMESTAMPTZ
- ✅ 50+ indexes for performance
- ✅ 6 RLS policies for security
- ✅ 3 views for common queries
- ✅ Triggers for automatic timestamp updates

### 2. V2__seed_reference_data.sql
**Size:** ~300 lines  
**Purpose:** Reference data and lookups

**Reference Tables:**
- `ref_transaction_types` - 10 transaction types
- `ref_transaction_categories` - 20 MCC codes
- `ref_account_groups` - 5 interest rate groups
- `ref_card_types` - 10 card types/brands
- `ref_states` - 51 US states

**Seed Data:**
- 4 default users (1 admin, 3 regular)
- All reference data pre-populated
- Foreign key constraints added

### 3. validate_migration.sql
**Size:** ~600 lines  
**Purpose:** Comprehensive data validation

**Validation Sections:**
1. Record count comparison (expected vs actual)
2. Checksum validation (sum of balances, limits)
3. Referential integrity (orphaned records)
4. Data quality (nulls, invalid values)
5. Partition validation (transaction partitions)
6. Index health check
7. Summary report with pass/fail status

### 4. Aurora_Configuration_Guide.md
**Size:** ~500 lines  
**Purpose:** Production-ready Aurora configuration

**Sections:**
1. Aurora Serverless v2 ACU settings (2-16 ACU)
2. RDS Proxy configuration (1000 connections)
3. Parameter group settings (30+ parameters)
4. Monitoring and alerting (CloudWatch metrics)
5. Backup and recovery (30-day retention)
6. Security configuration (encryption, IAM)
7. Cost optimization ($368/month estimate)
8. Maintenance windows and tasks
9. Troubleshooting guide
10. Migration checklist

---

## COBOL to PostgreSQL Mapping Examples

### Example 1: Account Record (CVACT01Y)

```cobol
COBOL:
01  ACCOUNT-RECORD.
    05  ACCT-ID                    PIC 9(11).
    05  ACCT-ACTIVE-STATUS         PIC X(01).
    05  ACCT-CURR-BAL              PIC S9(10)V99 COMP-3.
    05  ACCT-CREDIT-LIMIT          PIC S9(10)V99 COMP-3.
    05  ACCT-OPEN-DATE             PIC X(10).
```

```sql
PostgreSQL:
CREATE TABLE carddemo.accounts (
    account_id BIGINT PRIMARY KEY,
    account_status CHAR(1) NOT NULL CHECK (account_status IN ('Y', 'N')),
    current_balance NUMERIC(15,2) NOT NULL DEFAULT 0.00,
    credit_limit NUMERIC(15,2) NOT NULL,
    open_date DATE NOT NULL
);
```

### Example 2: Transaction Record (CVTRA05Y)

```cobol
COBOL:
01  TRAN-RECORD.
    05  TRAN-ID                    PIC X(16).
    05  TRAN-TYPE-CD               PIC X(02).
    05  TRAN-AMT                   PIC S9(09)V99 COMP-3.
    05  TRAN-CARD-NUM              PIC X(16).
    05  TRAN-ORIG-TS               PIC X(26).
```

```sql
PostgreSQL:
CREATE TABLE carddemo.transactions (
    transaction_id VARCHAR(16) PRIMARY KEY,
    transaction_type_code CHAR(2) NOT NULL,
    transaction_amount NUMERIC(15,2) NOT NULL,
    card_number_token UUID NOT NULL,  -- PCI-DSS tokenization
    original_timestamp TIMESTAMPTZ NOT NULL,
    transaction_date DATE NOT NULL GENERATED ALWAYS AS (DATE(original_timestamp)) STORED
) PARTITION BY RANGE (transaction_date);
```

---

## PCI-DSS Compliance Features

### 1. Card Number Tokenization

**Mainframe (COBOL):**
```cobol
05  CARD-NUM  PIC X(16).  *> Plain text: "4000123456789012"
```

**Cloud (PostgreSQL):**
```sql
card_number_token UUID PRIMARY KEY DEFAULT gen_random_uuid()
card_number_masked VARCHAR(19)  -- "4000XXXXXX001234"
card_number_first6 VARCHAR(6)   -- "400012" (BIN routing)
card_number_last4 VARCHAR(4)    -- "9012" (display)
```

### 2. CVV Not Stored

**Mainframe (COBOL):**
```cobol
05  CARD-CVV-CD  PIC 9(03).  *> Plain text CVV stored
```

**Cloud (PostgreSQL):**
```sql
cvv_hash VARCHAR(64)  -- SHA-256 hash only (if verification needed)
-- CVV NEVER stored in plain text
```

### 3. Audit Trail

```sql
CREATE TABLE carddemo.audit_log (
    timestamp TIMESTAMPTZ NOT NULL,
    user_id VARCHAR(8) NOT NULL,
    action VARCHAR(50) NOT NULL,
    resource VARCHAR(100) NOT NULL,
    ip_address INET,
    result VARCHAR(20) NOT NULL,
    changes JSONB  -- {"creditLimit": {"old": 5000, "new": 7500}}
);
```

---

## Row-Level Security (RLS)

### Application Usage

```typescript
// Set session variables
await prisma.$executeRaw`SET app.user_type = ${userType}`;
await prisma.$executeRaw`SET app.assigned_accounts = ${accountIds.join(',')}`;

// Queries automatically filtered by RLS policies
const accounts = await prisma.account.findMany();
// Admin sees all accounts
// Regular user sees only assigned accounts
```

### Policy Examples

```sql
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

---

## Partitioning Strategy

### Transactions Table (60M records/year)

**Partition by Month:**
```sql
CREATE TABLE carddemo.transactions (
    ...
    transaction_date DATE NOT NULL GENERATED ALWAYS AS (DATE(original_timestamp)) STORED
) PARTITION BY RANGE (transaction_date);

-- Monthly partitions
CREATE TABLE carddemo.transactions_2026_01 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
```

**Benefits:**
- Query performance: Partition pruning eliminates irrelevant partitions
- Maintenance: Vacuum/analyze only active partitions
- Archival: Detach old partitions to S3 Glacier
- Scalability: Add new partitions automatically

**Automated Partition Creation:**
```sql
-- Create function to auto-create next month's partition
CREATE OR REPLACE FUNCTION carddemo.create_next_partition()
RETURNS void AS $$
DECLARE
    next_month DATE := DATE_TRUNC('month', CURRENT_DATE + INTERVAL '1 month');
    partition_name TEXT := 'transactions_' || TO_CHAR(next_month, 'YYYY_MM');
BEGIN
    EXECUTE format('CREATE TABLE IF NOT EXISTS carddemo.%I PARTITION OF carddemo.transactions
                    FOR VALUES FROM (%L) TO (%L)',
                   partition_name,
                   next_month,
                   next_month + INTERVAL '1 month');
END;
$$ LANGUAGE plpgsql;

-- Schedule via EventBridge + Lambda (monthly)
```

---

## Index Strategy

### Performance-Critical Indexes

```sql
-- 1. Account lookup by customer (FK)
CREATE INDEX idx_accounts_customer_id ON carddemo.accounts(customer_id);

-- 2. Transaction lookup by card and date (most common query)
CREATE INDEX idx_transactions_card_timestamp 
    ON carddemo.transactions(card_number_token, original_timestamp DESC);

-- 3. Transaction lookup by account and date range
CREATE INDEX idx_transactions_account_date 
    ON carddemo.transactions(account_id, transaction_date DESC);

-- 4. Partial index for active cards only (reduces index size)
CREATE INDEX idx_credit_cards_active 
    ON carddemo.credit_cards(card_status) WHERE card_status = 'Y';

-- 5. GIN index for JSONB audit log searches
CREATE INDEX idx_audit_log_changes 
    ON carddemo.audit_log USING GIN (changes);
```

### Index Sizing

```
Estimated Index Sizes:
- idx_accounts_customer_id: 20 MB
- idx_transactions_card_timestamp: 2.5 GB (partitioned)
- idx_transactions_account_date: 2.5 GB (partitioned)
- idx_credit_cards_active: 30 MB
- Total: ~5.5 GB (25% of data size)
```

---

## Aurora Serverless v2 Configuration

### Recommended Settings

```yaml
Environment: Production
  Min ACU: 2 (4 GB RAM)
  Max ACU: 16 (32 GB RAM)
  Auto-Pause: Disabled (24/7 availability)
  
Connection Pooling: RDS Proxy
  Max Connections: 1000
  Connection Borrow Timeout: 120s
  
Parameter Group:
  shared_buffers: {DBInstanceClassMemory/4096}  # 25% of RAM
  effective_cache_size: {DBInstanceClassMemory/2048}  # 50% of RAM
  work_mem: 64MB
  maintenance_work_mem: 512MB
  random_page_cost: 1.1  # SSD storage
  effective_io_concurrency: 200
  statement_timeout: 30s
  lock_timeout: 10s
```

### Cost Estimate

```
Production Monthly Cost:
  ACU (avg 4 ACU): $350.40
  Storage (22 GB): $2.20
  I/O (10M requests): $2.00
  Backup (30 days): $2.20
  RDS Proxy: $10.95
  Total: ~$368/month (~$4,416/year)
```

---

## Migration Validation

### Validation Script Output Example

```
=====================================================================
SECTION 1: RECORD COUNT VALIDATION
=====================================================================

Record Count Comparison:
------------------------
table_name                      | vsam_file | expected_count | actual_count | validation_status | difference
--------------------------------|-----------|----------------|--------------|-------------------|------------
users                           | USRSECDT  | 50             | 50           | PASS ✓            | 0
customers                       | CUSTDAT   | 450000         | 450000       | PASS ✓            | 0
accounts                        | ACCTDAT   | 500000         | 500000       | PASS ✓            | 0
credit_cards                    | CARDDAT   | 750000         | 750000       | PASS ✓            | 0
card_account_xref               | CARDXREF  | 750000         | 750000       | PASS ✓            | 0
transactions                    | TRANSACT  | 60000000       | 60000000     | PASS ✓            | 0
transaction_category_balances   | TCATBAL   | 2000000        | 2000000      | PASS ✓            | 0

=====================================================================
SECTION 2: CHECKSUM VALIDATION
=====================================================================

Checksum Comparison:
--------------------
checksum_name              | description                          | expected_value  | actual_value    | validation_status | difference
---------------------------|--------------------------------------|-----------------|-----------------|-------------------|------------
total_account_balances     | Sum of all account current balances  | 1234567890.12   | 1234567890.12   | PASS ✓            | 0.00
total_credit_limits        | Sum of all account credit limits     | 2500000000.00   | 2500000000.00   | PASS ✓            | 0.00
total_transaction_amounts  | Sum of all transaction amounts       | 987654321.98    | 987654321.98    | PASS ✓            | 0.00

=====================================================================
MIGRATION VALIDATION SUMMARY
=====================================================================

validation_category | total_checks | passed_checks | failed_checks | pass_percentage | overall_status
--------------------|--------------|---------------|---------------|-----------------|------------------------
Record Counts       | 7            | 7             | 0             | 100.00          | MIGRATION SUCCESSFUL ✓
```

---

## Next Steps

### 1. Pre-Migration

- [ ] Review and approve DDL scripts
- [ ] Create Aurora cluster with recommended settings
- [ ] Apply parameter group
- [ ] Configure RDS Proxy
- [ ] Set up CloudWatch alarms

### 2. Migration Execution

- [ ] Run V1__initial_schema.sql
- [ ] Run V2__seed_reference_data.sql
- [ ] Extract data from mainframe VSAM files
- [ ] Load data into Aurora (AWS Glue or COPY)
- [ ] Run validate_migration.sql
- [ ] Verify all checks PASS

### 3. Post-Migration

- [ ] Performance testing (load test with 500 concurrent users)
- [ ] Security audit (penetration testing)
- [ ] Disaster recovery drill (restore from snapshot)
- [ ] User acceptance testing (UAT)
- [ ] Production cutover
- [ ] Monitor for 2 weeks (parallel run with mainframe)

---

## Support and Documentation

**Primary Documents:**
- [Database README](README.md) - Quick start guide
- [Aurora Configuration Guide](docs/Aurora_Configuration_Guide.md) - Detailed configuration
- [Business Requirements](../Business_Requirements.md) - Functional requirements
- [Technical Analysis](../Technical_Analysis_Document.md) - Architecture design

**Scripts:**
- `migrations/V1__initial_schema.sql` - Main schema
- `migrations/V2__seed_reference_data.sql` - Reference data
- `scripts/validate_migration.sql` - Validation

**Contact:**
- Database Team: database-team@example.com
- Migration Lead: migration-lead@example.com
- AWS Support: Enterprise Support Plan

---

**Document Version:** 1.0  
**Last Updated:** February 25, 2026  
**Status:** Ready for Production Migration
