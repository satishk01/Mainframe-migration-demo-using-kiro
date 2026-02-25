-- =====================================================================
-- Data Validation Script for CardDemo Migration
-- =====================================================================
-- Purpose: Validate data migration completeness and integrity
-- Usage: Run after data migration from mainframe VSAM files
-- Expected: Compare counts and checksums with mainframe extract
-- Date: 2026-02-25
-- =====================================================================

SET search_path TO carddemo, public;

-- =====================================================================
-- SECTION 1: RECORD COUNT VALIDATION
-- =====================================================================
-- Compare record counts with mainframe VSAM file counts
-- Expected counts should be provided from mainframe extract
-- =====================================================================

\echo '====================================================================='
\echo 'SECTION 1: RECORD COUNT VALIDATION'
\echo '====================================================================='
\echo ''

-- Create temporary table to store expected counts from mainframe
CREATE TEMP TABLE IF NOT EXISTS expected_counts (
    table_name VARCHAR(50) PRIMARY KEY,
    expected_count BIGINT NOT NULL,
    source_file VARCHAR(50)
);

-- Insert expected counts (these should be updated with actual mainframe counts)
-- Example values shown - replace with actual counts from mainframe extract
INSERT INTO expected_counts (table_name, expected_count, source_file) VALUES
    ('users', 50, 'USRSECDT'),
    ('customers', 450000, 'CUSTDAT'),
    ('accounts', 500000, 'ACCTDAT'),
    ('credit_cards', 750000, 'CARDDAT'),
    ('card_account_xref', 750000, 'CARDXREF'),
    ('transactions', 60000000, 'TRANSACT'),
    ('transaction_category_balances', 2000000, 'TCATBAL')
ON CONFLICT (table_name) DO UPDATE SET 
    expected_count = EXCLUDED.expected_count,
    source_file = EXCLUDED.source_file;

-- Compare actual vs expected counts
\echo 'Record Count Comparison:'
\echo '------------------------'

SELECT 
    ec.table_name,
    ec.source_file AS vsam_file,
    ec.expected_count,
    CASE ec.table_name
        WHEN 'users' THEN (SELECT COUNT(*) FROM carddemo.users)
        WHEN 'customers' THEN (SELECT COUNT(*) FROM carddemo.customers)
        WHEN 'accounts' THEN (SELECT COUNT(*) FROM carddemo.accounts)
        WHEN 'credit_cards' THEN (SELECT COUNT(*) FROM carddemo.credit_cards)
        WHEN 'card_account_xref' THEN (SELECT COUNT(*) FROM carddemo.card_account_xref)
        WHEN 'transactions' THEN (SELECT COUNT(*) FROM carddemo.transactions)
        WHEN 'transaction_category_balances' THEN (SELECT COUNT(*) FROM carddemo.transaction_category_balances)
    END AS actual_count,
    CASE 
        WHEN ec.expected_count = CASE ec.table_name
            WHEN 'users' THEN (SELECT COUNT(*) FROM carddemo.users)
            WHEN 'customers' THEN (SELECT COUNT(*) FROM carddemo.customers)
            WHEN 'accounts' THEN (SELECT COUNT(*) FROM carddemo.accounts)
            WHEN 'credit_cards' THEN (SELECT COUNT(*) FROM carddemo.credit_cards)
            WHEN 'card_account_xref' THEN (SELECT COUNT(*) FROM carddemo.card_account_xref)
            WHEN 'transactions' THEN (SELECT COUNT(*) FROM carddemo.transactions)
            WHEN 'transaction_category_balances' THEN (SELECT COUNT(*) FROM carddemo.transaction_category_balances)
        END THEN 'PASS ✓'
        ELSE 'FAIL ✗'
    END AS validation_status,
    CASE ec.table_name
        WHEN 'users' THEN (SELECT COUNT(*) FROM carddemo.users) - ec.expected_count
        WHEN 'customers' THEN (SELECT COUNT(*) FROM carddemo.customers) - ec.expected_count
        WHEN 'accounts' THEN (SELECT COUNT(*) FROM carddemo.accounts) - ec.expected_count
        WHEN 'credit_cards' THEN (SELECT COUNT(*) FROM carddemo.credit_cards) - ec.expected_count
        WHEN 'card_account_xref' THEN (SELECT COUNT(*) FROM carddemo.card_account_xref) - ec.expected_count
        WHEN 'transactions' THEN (SELECT COUNT(*) FROM carddemo.transactions) - ec.expected_count
        WHEN 'transaction_category_balances' THEN (SELECT COUNT(*) FROM carddemo.transaction_category_balances) - ec.expected_count
    END AS difference
FROM expected_counts ec
ORDER BY ec.table_name;

\echo ''


-- =====================================================================
-- SECTION 2: CHECKSUM VALIDATION
-- =====================================================================
-- Validate data integrity by comparing checksums of key totals
-- =====================================================================

\echo '====================================================================='
\echo 'SECTION 2: CHECKSUM VALIDATION'
\echo '====================================================================='
\echo ''

-- Create temporary table to store expected checksums from mainframe
CREATE TEMP TABLE IF NOT EXISTS expected_checksums (
    checksum_name VARCHAR(100) PRIMARY KEY,
    expected_value NUMERIC(20,2) NOT NULL,
    description VARCHAR(255)
);

-- Insert expected checksums (these should be updated with actual mainframe totals)
-- Example values shown - replace with actual checksums from mainframe extract
INSERT INTO expected_checksums (checksum_name, expected_value, description) VALUES
    ('total_account_balances', 1234567890.12, 'Sum of all account current balances'),
    ('total_credit_limits', 2500000000.00, 'Sum of all account credit limits'),
    ('total_transaction_amounts', 987654321.98, 'Sum of all transaction amounts'),
    ('total_category_balances', 456789012.34, 'Sum of all transaction category balances')
ON CONFLICT (checksum_name) DO UPDATE SET 
    expected_value = EXCLUDED.expected_value,
    description = EXCLUDED.description;

-- Calculate actual checksums
\echo 'Checksum Comparison:'
\echo '--------------------'

WITH actual_checksums AS (
    SELECT 
        'total_account_balances' AS checksum_name,
        COALESCE(SUM(current_balance), 0) AS actual_value
    FROM carddemo.accounts
    
    UNION ALL
    
    SELECT 
        'total_credit_limits',
        COALESCE(SUM(credit_limit), 0)
    FROM carddemo.accounts
    
    UNION ALL
    
    SELECT 
        'total_transaction_amounts',
        COALESCE(SUM(transaction_amount), 0)
    FROM carddemo.transactions
    
    UNION ALL
    
    SELECT 
        'total_category_balances',
        COALESCE(SUM(balance_amount), 0)
    FROM carddemo.transaction_category_balances
)
SELECT 
    ec.checksum_name,
    ec.description,
    ec.expected_value,
    ac.actual_value,
    CASE 
        WHEN ABS(ec.expected_value - ac.actual_value) < 0.01 THEN 'PASS ✓'
        ELSE 'FAIL ✗'
    END AS validation_status,
    (ac.actual_value - ec.expected_value) AS difference
FROM expected_checksums ec
INNER JOIN actual_checksums ac ON ec.checksum_name = ac.checksum_name
ORDER BY ec.checksum_name;

\echo ''

-- =====================================================================
-- SECTION 3: REFERENTIAL INTEGRITY VALIDATION
-- =====================================================================
-- Check for orphaned records and broken foreign key relationships
-- =====================================================================

\echo '====================================================================='
\echo 'SECTION 3: REFERENTIAL INTEGRITY VALIDATION'
\echo '====================================================================='
\echo ''

\echo 'Orphaned Records Check:'
\echo '------------------------'

-- Check for orphaned credit cards (no matching account)
SELECT 
    'credit_cards' AS table_name,
    'Orphaned cards (no matching account)' AS check_description,
    COUNT(*) AS orphaned_count,
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END AS validation_status
FROM carddemo.credit_cards cc
LEFT JOIN carddemo.accounts a ON cc.account_id = a.account_id
WHERE a.account_id IS NULL

UNION ALL

-- Check for orphaned accounts (no matching customer)
SELECT 
    'accounts',
    'Orphaned accounts (no matching customer)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.accounts a
LEFT JOIN carddemo.customers c ON a.customer_id = c.customer_id
WHERE c.customer_id IS NULL

UNION ALL

-- Check for orphaned transactions (no matching card)
SELECT 
    'transactions',
    'Orphaned transactions (no matching card)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.transactions t
LEFT JOIN carddemo.credit_cards cc ON t.card_number_token = cc.card_number_token
WHERE cc.card_number_token IS NULL

UNION ALL

-- Check for orphaned xref records (no matching card)
SELECT 
    'card_account_xref',
    'Orphaned xref (no matching card)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.card_account_xref x
LEFT JOIN carddemo.credit_cards cc ON x.card_number_token = cc.card_number_token
WHERE cc.card_number_token IS NULL

UNION ALL

-- Check for orphaned xref records (no matching account)
SELECT 
    'card_account_xref',
    'Orphaned xref (no matching account)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.card_account_xref x
LEFT JOIN carddemo.accounts a ON x.account_id = a.account_id
WHERE a.account_id IS NULL

UNION ALL

-- Check for orphaned xref records (no matching customer)
SELECT 
    'card_account_xref',
    'Orphaned xref (no matching customer)',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.card_account_xref x
LEFT JOIN carddemo.customers c ON x.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

\echo ''


-- =====================================================================
-- SECTION 4: DATA QUALITY VALIDATION
-- =====================================================================
-- Check for data quality issues (nulls, invalid values, etc.)
-- =====================================================================

\echo '====================================================================='
\echo 'SECTION 4: DATA QUALITY VALIDATION'
\echo '====================================================================='
\echo ''

\echo 'Data Quality Checks:'
\echo '--------------------'

-- Check for NULL values in required fields
SELECT 
    'customers' AS table_name,
    'NULL first_name' AS check_description,
    COUNT(*) AS issue_count,
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END AS validation_status
FROM carddemo.customers
WHERE first_name IS NULL

UNION ALL

SELECT 
    'customers',
    'NULL last_name',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.customers
WHERE last_name IS NULL

UNION ALL

SELECT 
    'customers',
    'NULL SSN',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.customers
WHERE ssn IS NULL

UNION ALL

SELECT 
    'customers',
    'Duplicate SSN',
    COUNT(*) - COUNT(DISTINCT ssn),
    CASE WHEN COUNT(*) = COUNT(DISTINCT ssn) THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.customers

UNION ALL

-- Check for invalid account balances
SELECT 
    'accounts',
    'Negative credit limit',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.accounts
WHERE credit_limit < 0

UNION ALL

SELECT 
    'accounts',
    'Balance exceeds credit limit',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.accounts
WHERE current_balance > credit_limit

UNION ALL

-- Check for expired cards that are still active
SELECT 
    'credit_cards',
    'Expired cards marked active',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.credit_cards
WHERE expiry_date < CURRENT_DATE AND card_status = 'Y'

UNION ALL

-- Check for invalid transaction amounts
SELECT 
    'transactions',
    'Zero transaction amounts',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.transactions
WHERE transaction_amount = 0

UNION ALL

-- Check for future-dated transactions
SELECT 
    'transactions',
    'Future-dated transactions',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END
FROM carddemo.transactions
WHERE transaction_date > CURRENT_DATE;

\echo ''

-- =====================================================================
-- SECTION 5: PARTITION VALIDATION
-- =====================================================================
-- Validate transaction table partitions
-- =====================================================================

\echo '====================================================================='
\echo 'SECTION 5: PARTITION VALIDATION'
\echo '====================================================================='
\echo ''

\echo 'Transaction Partitions:'
\echo '-----------------------'

SELECT 
    schemaname,
    tablename AS partition_name,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS partition_size,
    (SELECT COUNT(*) FROM carddemo.transactions t 
     WHERE pg_catalog.pg_get_expr(c.relpartbound, c.oid) IS NOT NULL) AS row_count
FROM pg_tables pt
JOIN pg_class c ON c.relname = pt.tablename
WHERE schemaname = 'carddemo' 
  AND tablename LIKE 'transactions_%'
ORDER BY tablename;

\echo ''

-- =====================================================================
-- SECTION 6: INDEX VALIDATION
-- =====================================================================
-- Validate all indexes are created and not corrupted
-- =====================================================================

\echo '====================================================================='
\echo 'SECTION 6: INDEX VALIDATION'
\echo '====================================================================='
\echo ''

\echo 'Index Health Check:'
\echo '--------------------'

SELECT 
    schemaname,
    tablename,
    indexname,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size,
    idx_scan AS times_used,
    CASE 
        WHEN idx_scan = 0 THEN 'UNUSED'
        WHEN idx_scan < 100 THEN 'LOW USAGE'
        ELSE 'ACTIVE'
    END AS usage_status
FROM pg_stat_user_indexes
WHERE schemaname = 'carddemo'
ORDER BY tablename, indexname;

\echo ''

-- =====================================================================
-- SECTION 7: SUMMARY REPORT
-- =====================================================================
-- Generate overall migration validation summary
-- =====================================================================

\echo '====================================================================='
\echo 'SECTION 7: MIGRATION VALIDATION SUMMARY'
\echo '====================================================================='
\echo ''

-- Create summary report
WITH validation_summary AS (
    SELECT 
        'Record Counts' AS validation_category,
        COUNT(*) AS total_checks,
        SUM(CASE WHEN validation_status = 'PASS ✓' THEN 1 ELSE 0 END) AS passed_checks,
        SUM(CASE WHEN validation_status = 'FAIL ✗' THEN 1 ELSE 0 END) AS failed_checks
    FROM (
        SELECT 
            CASE 
                WHEN ec.expected_count = CASE ec.table_name
                    WHEN 'users' THEN (SELECT COUNT(*) FROM carddemo.users)
                    WHEN 'customers' THEN (SELECT COUNT(*) FROM carddemo.customers)
                    WHEN 'accounts' THEN (SELECT COUNT(*) FROM carddemo.accounts)
                    WHEN 'credit_cards' THEN (SELECT COUNT(*) FROM carddemo.credit_cards)
                    WHEN 'card_account_xref' THEN (SELECT COUNT(*) FROM carddemo.card_account_xref)
                    WHEN 'transactions' THEN (SELECT COUNT(*) FROM carddemo.transactions)
                    WHEN 'transaction_category_balances' THEN (SELECT COUNT(*) FROM carddemo.transaction_category_balances)
                END THEN 'PASS ✓'
                ELSE 'FAIL ✗'
            END AS validation_status
        FROM expected_counts ec
    ) rc
)
SELECT 
    validation_category,
    total_checks,
    passed_checks,
    failed_checks,
    ROUND((passed_checks::NUMERIC / total_checks::NUMERIC) * 100, 2) AS pass_percentage,
    CASE 
        WHEN failed_checks = 0 THEN 'MIGRATION SUCCESSFUL ✓'
        ELSE 'MIGRATION ISSUES DETECTED ✗'
    END AS overall_status
FROM validation_summary;

\echo ''
\echo '====================================================================='
\echo 'VALIDATION COMPLETE'
\echo '====================================================================='
\echo ''
\echo 'Review the results above and address any FAIL status items.'
\echo 'For production cutover, all validation checks must PASS.'
\echo ''

-- =====================================================================
-- SECTION 8: DETAILED DISCREPANCY REPORT (if failures detected)
-- =====================================================================
-- Generate detailed report of any discrepancies found
-- =====================================================================

\echo 'Generating detailed discrepancy report...'
\echo ''

-- Export discrepancies to a report table for further analysis
CREATE TABLE IF NOT EXISTS carddemo.migration_validation_report (
    id SERIAL PRIMARY KEY,
    validation_run_timestamp TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    validation_category VARCHAR(50),
    check_name VARCHAR(100),
    expected_value NUMERIC(20,2),
    actual_value NUMERIC(20,2),
    status VARCHAR(20),
    notes TEXT
);

-- Insert validation results
INSERT INTO carddemo.migration_validation_report 
    (validation_category, check_name, expected_value, actual_value, status, notes)
SELECT 
    'Record Count' AS validation_category,
    ec.table_name AS check_name,
    ec.expected_count AS expected_value,
    CASE ec.table_name
        WHEN 'users' THEN (SELECT COUNT(*) FROM carddemo.users)
        WHEN 'customers' THEN (SELECT COUNT(*) FROM carddemo.customers)
        WHEN 'accounts' THEN (SELECT COUNT(*) FROM carddemo.accounts)
        WHEN 'credit_cards' THEN (SELECT COUNT(*) FROM carddemo.credit_cards)
        WHEN 'card_account_xref' THEN (SELECT COUNT(*) FROM carddemo.card_account_xref)
        WHEN 'transactions' THEN (SELECT COUNT(*) FROM carddemo.transactions)
        WHEN 'transaction_category_balances' THEN (SELECT COUNT(*) FROM carddemo.transaction_category_balances)
    END AS actual_value,
    CASE 
        WHEN ec.expected_count = CASE ec.table_name
            WHEN 'users' THEN (SELECT COUNT(*) FROM carddemo.users)
            WHEN 'customers' THEN (SELECT COUNT(*) FROM carddemo.customers)
            WHEN 'accounts' THEN (SELECT COUNT(*) FROM carddemo.accounts)
            WHEN 'credit_cards' THEN (SELECT COUNT(*) FROM carddemo.credit_cards)
            WHEN 'card_account_xref' THEN (SELECT COUNT(*) FROM carddemo.card_account_xref)
            WHEN 'transactions' THEN (SELECT COUNT(*) FROM carddemo.transactions)
            WHEN 'transaction_category_balances' THEN (SELECT COUNT(*) FROM carddemo.transaction_category_balances)
        END THEN 'PASS'
        ELSE 'FAIL'
    END AS status,
    'Source: ' || ec.source_file AS notes
FROM expected_counts ec;

\echo 'Validation report saved to carddemo.migration_validation_report table'
\echo ''

-- =====================================================================
-- END OF VALIDATION SCRIPT
-- =====================================================================
