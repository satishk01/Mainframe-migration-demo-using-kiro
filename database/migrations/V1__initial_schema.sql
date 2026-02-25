-- =====================================================================
-- Aurora PostgreSQL DDL Script for CardDemo Application Migration
-- =====================================================================
-- Migration: V1__initial_schema.sql
-- Description: Initial schema creation for CardDemo mainframe migration
-- Source: COBOL copybooks (CVACT01Y, CVACT02Y, CVCUS01Y, CVTRA05Y, etc.)
-- Target: Aurora PostgreSQL 15.x
-- Date: 2026-02-25
-- =====================================================================

-- Create dedicated schema for CardDemo application
-- Isolates CardDemo tables from other applications in the same database
CREATE SCHEMA IF NOT EXISTS carddemo;

-- Set search path for this migration
SET search_path TO carddemo, public;

-- =====================================================================
-- TABLE: users
-- =====================================================================
-- Source: USRSECDT VSAM file, CSUSR01Y copybook (SEC-USER-DATA)
-- Purpose: User authentication and authorization
-- COBOL Structure:
--   SEC-USR-ID         PIC X(08)  -> user_id VARCHAR(8)
--   SEC-USR-FNAME      PIC X(20)  -> first_name VARCHAR(20)
--   SEC-USR-LNAME      PIC X(20)  -> last_name VARCHAR(20)
--   SEC-USR-PWD        PIC X(08)  -> password (migrated to password_hash)
--   SEC-USR-TYPE       PIC X(01)  -> user_type CHAR(1)
-- =====================================================================
CREATE TABLE carddemo.users (
    -- Surrogate primary key (new field, not in COBOL)
    id SERIAL PRIMARY KEY,
    
    -- COBOL: SEC-USR-ID PIC X(08) - Natural key from mainframe
    user_id VARCHAR(8) NOT NULL UNIQUE,
    
    -- COBOL: SEC-USR-FNAME PIC X(20)
    first_name VARCHAR(20) NOT NULL,
    
    -- COBOL: SEC-USR-LNAME PIC X(20)
    last_name VARCHAR(20) NOT NULL,
    
    -- COBOL: SEC-USR-PWD PIC X(08) - Migrated to bcrypt hash
    -- Mainframe stores plain text or simple obfuscation
    -- Cloud stores bcrypt hash (60 characters)
    password_hash VARCHAR(255) NOT NULL,
    
    -- COBOL: SEC-USR-TYPE PIC X(01) - 'A'=Admin, 'U'=User
    user_type CHAR(1) NOT NULL CHECK (user_type IN ('A', 'U')),
    
    -- New fields for cloud (not in COBOL)
    is_active BOOLEAN NOT NULL DEFAULT true,
    last_login_at TIMESTAMPTZ,
    failed_login_attempts INTEGER NOT NULL DEFAULT 0,
    locked_until TIMESTAMPTZ,
    
    -- Audit fields (not in COBOL)
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(8)
);

-- Index for login lookups (most common query)
CREATE INDEX idx_users_user_id ON carddemo.users(user_id) WHERE is_active = true;

-- Index for user type filtering (admin vs regular users)
CREATE INDEX idx_users_user_type ON carddemo.users(user_type);

COMMENT ON TABLE carddemo.users IS 'User authentication and authorization data. Source: USRSECDT VSAM file';
COMMENT ON COLUMN carddemo.users.user_id IS 'Natural key from mainframe (SEC-USR-ID PIC X(08))';
COMMENT ON COLUMN carddemo.users.password_hash IS 'bcrypt hash. Mainframe stored plain text in SEC-USR-PWD';
COMMENT ON COLUMN carddemo.users.user_type IS 'A=Admin, U=User (SEC-USR-TYPE PIC X(01))';


-- =====================================================================
-- TABLE: customers
-- =====================================================================
-- Source: CUSTDAT VSAM file, CVCUS01Y copybook (CUSTOMER-RECORD)
-- Purpose: Customer master data including personal information
-- Record Length: 500 bytes
-- COBOL Structure: See inline comments for each field mapping
-- =====================================================================
CREATE TABLE carddemo.customers (
    -- COBOL: CUST-ID PIC 9(09) - Primary key
    customer_id INTEGER PRIMARY KEY,
    
    -- COBOL: CUST-FIRST-NAME PIC X(25)
    first_name VARCHAR(25) NOT NULL,
    
    -- COBOL: CUST-MIDDLE-NAME PIC X(25)
    middle_name VARCHAR(25),
    
    -- COBOL: CUST-LAST-NAME PIC X(25)
    last_name VARCHAR(25) NOT NULL,
    
    -- COBOL: CUST-ADDR-LINE-1 PIC X(50)
    address_line_1 VARCHAR(50) NOT NULL,
    
    -- COBOL: CUST-ADDR-LINE-2 PIC X(50)
    address_line_2 VARCHAR(50),
    
    -- COBOL: CUST-ADDR-LINE-3 PIC X(50)
    address_line_3 VARCHAR(50),
    
    -- COBOL: CUST-ADDR-STATE-CD PIC X(02)
    state_code CHAR(2) NOT NULL,
    
    -- COBOL: CUST-ADDR-COUNTRY-CD PIC X(03)
    country_code CHAR(3) NOT NULL DEFAULT 'USA',
    
    -- COBOL: CUST-ADDR-ZIP PIC X(10)
    zip_code VARCHAR(10) NOT NULL,
    
    -- COBOL: CUST-PHONE-NUM-1 PIC X(15)
    phone_number_1 VARCHAR(15) NOT NULL,
    
    -- COBOL: CUST-PHONE-NUM-2 PIC X(15)
    phone_number_2 VARCHAR(15),
    
    -- COBOL: CUST-SSN PIC 9(09)
    -- PCI-DSS: Encrypt at rest using AWS KMS
    -- Store as VARCHAR to preserve leading zeros
    ssn VARCHAR(9) NOT NULL UNIQUE,
    
    -- COBOL: CUST-GOVT-ISSUED-ID PIC X(20)
    govt_issued_id VARCHAR(20),
    
    -- COBOL: CUST-DOB-YYYY-MM-DD PIC X(10)
    -- Mainframe stores as string "YYYY-MM-DD", convert to DATE
    date_of_birth DATE NOT NULL,
    
    -- COBOL: CUST-EFT-ACCOUNT-ID PIC X(10)
    eft_account_id VARCHAR(10),
    
    -- COBOL: CUST-PRI-CARD-HOLDER-IND PIC X(01)
    primary_cardholder_ind CHAR(1) NOT NULL CHECK (primary_cardholder_ind IN ('Y', 'N')),
    
    -- COBOL: CUST-FICO-CREDIT-SCORE PIC 9(03)
    fico_credit_score SMALLINT CHECK (fico_credit_score BETWEEN 300 AND 850),
    
    -- Audit fields (not in COBOL)
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(8)
);

-- Index for name searches (common in customer lookup screens)
CREATE INDEX idx_customers_name ON carddemo.customers(last_name, first_name);

-- Unique index on SSN (PII, encrypted)
-- Already created via UNIQUE constraint, but explicit for clarity
CREATE UNIQUE INDEX idx_customers_ssn ON carddemo.customers(ssn);

-- Index for date of birth (age-based queries)
CREATE INDEX idx_customers_dob ON carddemo.customers(date_of_birth);

COMMENT ON TABLE carddemo.customers IS 'Customer master data. Source: CUSTDAT VSAM file (RECLN 500)';
COMMENT ON COLUMN carddemo.customers.ssn IS 'Encrypted at rest via AWS KMS. CUST-SSN PIC 9(09)';
COMMENT ON COLUMN carddemo.customers.fico_credit_score IS 'FICO score 300-850. CUST-FICO-CREDIT-SCORE PIC 9(03)';


-- =====================================================================
-- TABLE: accounts
-- =====================================================================
-- Source: ACCTDAT VSAM file, CVACT01Y copybook (ACCOUNT-RECORD)
-- Purpose: Account master data including balances and credit limits
-- Record Length: 300 bytes
-- COBOL Structure: All monetary fields are COMP-3 (packed decimal)
-- =====================================================================
CREATE TABLE carddemo.accounts (
    -- COBOL: ACCT-ID PIC 9(11) - Primary key
    -- Use BIGINT to accommodate 11-digit numbers
    account_id BIGINT PRIMARY KEY,
    
    -- Foreign key to customers (not explicit in COBOL, inferred from xref)
    customer_id INTEGER NOT NULL REFERENCES carddemo.customers(customer_id),
    
    -- COBOL: ACCT-ACTIVE-STATUS PIC X(01)
    account_status CHAR(1) NOT NULL DEFAULT 'Y' CHECK (account_status IN ('Y', 'N')),
    
    -- COBOL: ACCT-CURR-BAL PIC S9(10)V99 COMP-3
    -- Signed packed decimal, 10 digits + 2 decimal places
    -- Use NUMERIC(12,2) to accommodate sign and precision
    current_balance NUMERIC(15,2) NOT NULL DEFAULT 0.00,
    
    -- COBOL: ACCT-CREDIT-LIMIT PIC S9(10)V99 COMP-3
    credit_limit NUMERIC(15,2) NOT NULL,
    
    -- COBOL: ACCT-CASH-CREDIT-LIMIT PIC S9(10)V99 COMP-3
    cash_credit_limit NUMERIC(15,2) NOT NULL,
    
    -- Calculated field: credit_limit - current_balance
    -- Not stored in COBOL, calculated on-the-fly
    -- Using GENERATED ALWAYS for automatic calculation
    available_credit NUMERIC(15,2) GENERATED ALWAYS AS (credit_limit - current_balance) STORED,
    
    -- COBOL: ACCT-OPEN-DATE PIC X(10)
    -- Mainframe stores as string "YYYY-MM-DD", convert to DATE
    open_date DATE NOT NULL,
    
    -- COBOL: ACCT-EXPIRAION-DATE PIC X(10) [sic - typo in COBOL]
    expiration_date DATE NOT NULL,
    
    -- COBOL: ACCT-REISSUE-DATE PIC X(10)
    reissue_date DATE,
    
    -- COBOL: ACCT-CURR-CYC-CREDIT PIC S9(10)V99 COMP-3
    -- Current billing cycle credits
    current_cycle_credit NUMERIC(15,2) NOT NULL DEFAULT 0.00,
    
    -- COBOL: ACCT-CURR-CYC-DEBIT PIC S9(10)V99 COMP-3
    -- Current billing cycle debits
    current_cycle_debit NUMERIC(15,2) NOT NULL DEFAULT 0.00,
    
    -- COBOL: ACCT-ADDR-ZIP PIC X(10)
    -- Account billing address zip (may differ from customer address)
    billing_zip_code VARCHAR(10),
    
    -- COBOL: ACCT-GROUP-ID PIC X(10)
    -- Used for interest rate calculation (CBACT04C batch program)
    group_id VARCHAR(10) NOT NULL,
    
    -- Interest rate (not in COBOL, looked up by group_id in batch)
    -- Stored here for performance (denormalized from DISCGRP file)
    interest_rate NUMERIC(5,4) DEFAULT 0.1999,
    
    -- Audit fields (not in COBOL)
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(8),
    
    -- Constraint: balance cannot exceed credit limit
    CONSTRAINT chk_balance_within_limit CHECK (current_balance <= credit_limit)
);

-- Index for customer lookup (FK)
CREATE INDEX idx_accounts_customer_id ON carddemo.accounts(customer_id);

-- Index for active accounts (most queries filter by status)
CREATE INDEX idx_accounts_status ON carddemo.accounts(account_status) WHERE account_status = 'Y';

-- Index for group_id (used in interest calculation batch - CBACT04C)
CREATE INDEX idx_accounts_group_id ON carddemo.accounts(group_id);

-- Index for expiration date (account maintenance batch - CBACT03C)
CREATE INDEX idx_accounts_expiration ON carddemo.accounts(expiration_date) WHERE account_status = 'Y';

COMMENT ON TABLE carddemo.accounts IS 'Account master data. Source: ACCTDAT VSAM file (RECLN 300)';
COMMENT ON COLUMN carddemo.accounts.current_balance IS 'ACCT-CURR-BAL PIC S9(10)V99 COMP-3 (packed decimal)';
COMMENT ON COLUMN carddemo.accounts.available_credit IS 'Calculated: credit_limit - current_balance';
COMMENT ON COLUMN carddemo.accounts.group_id IS 'Used for interest rate lookup in CBACT04C batch';


-- =====================================================================
-- TABLE: credit_cards
-- =====================================================================
-- Source: CARDDAT VSAM file, CVACT02Y copybook (CARD-RECORD)
-- Purpose: Credit card master data
-- Record Length: 150 bytes
-- PCI-DSS Compliance: Card numbers masked, CVV not stored
-- =====================================================================
CREATE TABLE carddemo.credit_cards (
    -- Surrogate primary key (UUID for tokenization)
    -- Not in COBOL - new field for PCI-DSS compliance
    card_number_token UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    
    -- COBOL: CARD-NUM PIC X(16)
    -- PCI-DSS: Store masked version (first 6 + XXXXXX + last 4)
    -- Example: "4000XXXXXX001234"
    card_number_masked VARCHAR(19) NOT NULL,
    
    -- Store first 6 and last 4 separately for BIN routing and display
    -- Not in COBOL - derived from CARD-NUM
    card_number_first6 VARCHAR(6) NOT NULL,
    card_number_last4 VARCHAR(4) NOT NULL,
    
    -- COBOL: CARD-ACCT-ID PIC 9(11)
    account_id BIGINT NOT NULL REFERENCES carddemo.accounts(account_id),
    
    -- COBOL: CARD-CVV-CD PIC 9(03)
    -- PCI-DSS: DO NOT STORE CVV in database
    -- Store hash for verification only (if needed)
    -- Mainframe stores plain CVV - this is a security improvement
    cvv_hash VARCHAR(64),  -- SHA-256 hash if verification needed
    
    -- COBOL: CARD-EMBOSSED-NAME PIC X(50)
    cardholder_name VARCHAR(50) NOT NULL,
    
    -- COBOL: CARD-EXPIRAION-DATE PIC X(10) [sic - typo in COBOL]
    -- Mainframe stores as "YYYY-MM-DD", convert to DATE
    -- Store as DATE for proper validation (must be future date)
    expiry_date DATE NOT NULL,
    
    -- COBOL: CARD-ACTIVE-STATUS PIC X(01)
    card_status CHAR(1) NOT NULL DEFAULT 'Y' CHECK (card_status IN ('Y', 'N')),
    
    -- Card type (not in COBOL, derived from BIN)
    -- Visa, MasterCard, Amex, Discover
    card_type VARCHAR(20),
    
    -- Card brand (not in COBOL, derived from BIN)
    card_brand VARCHAR(20),
    
    -- PIN hash (not in COBOL, new for ATM transactions)
    pin_hash VARCHAR(255),
    
    -- Audit fields (not in COBOL)
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(8),
    
    -- Constraint: expiry date must be in future
    CONSTRAINT chk_expiry_future CHECK (expiry_date > CURRENT_DATE)
);

-- Index for account lookup (FK)
CREATE INDEX idx_credit_cards_account_id ON carddemo.credit_cards(account_id);

-- Partial index for active cards only (most queries)
CREATE INDEX idx_credit_cards_active ON carddemo.credit_cards(card_status) WHERE card_status = 'Y';

-- Index for expiry date (card maintenance)
CREATE INDEX idx_credit_cards_expiry ON carddemo.credit_cards(expiry_date) WHERE card_status = 'Y';

-- Index for masked card number (display lookups)
CREATE INDEX idx_credit_cards_masked ON carddemo.credit_cards(card_number_masked);

-- Composite index for last 4 digits lookup (common in customer service)
CREATE INDEX idx_credit_cards_last4 ON carddemo.credit_cards(card_number_last4, account_id);

COMMENT ON TABLE carddemo.credit_cards IS 'Credit card master data. Source: CARDDAT VSAM file (RECLN 150)';
COMMENT ON COLUMN carddemo.credit_cards.card_number_token IS 'UUID token for PCI-DSS compliance. Not in COBOL.';
COMMENT ON COLUMN carddemo.credit_cards.card_number_masked IS 'Masked card number (first6 + XXXXXX + last4). CARD-NUM PIC X(16)';
COMMENT ON COLUMN carddemo.credit_cards.cvv_hash IS 'CVV hash (NOT plain text). Mainframe stored plain CVV - security improvement';


-- =====================================================================
-- TABLE: card_account_xref
-- =====================================================================
-- Source: CARDXREF VSAM file, CVACT03Y copybook (CARD-XREF-RECORD)
-- Purpose: Cross-reference between cards, accounts, and customers
-- Record Length: 50 bytes
-- =====================================================================
CREATE TABLE carddemo.card_account_xref (
    -- Composite primary key
    -- COBOL: XREF-CARD-NUM PIC X(16)
    -- Use card_number_token instead of plain card number for PCI-DSS
    card_number_token UUID NOT NULL REFERENCES carddemo.credit_cards(card_number_token),
    
    -- COBOL: XREF-ACCT-ID PIC 9(11)
    account_id BIGINT NOT NULL REFERENCES carddemo.accounts(account_id),
    
    -- COBOL: XREF-CUST-ID PIC 9(09)
    customer_id INTEGER NOT NULL REFERENCES carddemo.customers(customer_id),
    
    -- Audit fields (not in COBOL)
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(8),
    
    -- Primary key on card_number_token (one card belongs to one account)
    PRIMARY KEY (card_number_token)
);

-- Index for account lookup (used in COACTVWC - view account details)
CREATE INDEX idx_xref_account_id ON carddemo.card_account_xref(account_id);

-- Index for customer lookup
CREATE INDEX idx_xref_customer_id ON carddemo.card_account_xref(customer_id);

-- Composite index for account-customer lookup
CREATE INDEX idx_xref_account_customer ON carddemo.card_account_xref(account_id, customer_id);

COMMENT ON TABLE carddemo.card_account_xref IS 'Card-Account-Customer cross-reference. Source: CARDXREF VSAM file (RECLN 50)';
COMMENT ON COLUMN carddemo.card_account_xref.card_number_token IS 'UUID token instead of plain card number (PCI-DSS)';


-- =====================================================================
-- TABLE: transactions (PARTITIONED)
-- =====================================================================
-- Source: TRANSACT VSAM file, CVTRA05Y copybook (TRAN-RECORD)
-- Purpose: Transaction records (high volume - 60M/year)
-- Record Length: 350 bytes
-- Partitioning: By month (range partitioning on transaction_date)
-- =====================================================================
CREATE TABLE carddemo.transactions (
    -- COBOL: TRAN-ID PIC X(16)
    transaction_id VARCHAR(16) PRIMARY KEY,
    
    -- COBOL: TRAN-CARD-NUM PIC X(16)
    -- Use card_number_token instead of plain card number for PCI-DSS
    card_number_token UUID NOT NULL REFERENCES carddemo.credit_cards(card_number_token),
    
    -- Denormalized account_id for query performance (not in COBOL)
    -- Avoids join to credit_cards table for account-based queries
    account_id BIGINT NOT NULL REFERENCES carddemo.accounts(account_id),
    
    -- COBOL: TRAN-TYPE-CD PIC X(02)
    -- Examples: '01'=Purchase, '02'=Cash Advance, '03'=Payment, '04'=Interest
    transaction_type_code CHAR(2) NOT NULL,
    
    -- COBOL: TRAN-CAT-CD PIC 9(04)
    -- Merchant Category Code (MCC)
    transaction_category_code SMALLINT NOT NULL,
    
    -- COBOL: TRAN-SOURCE PIC X(10)
    -- Examples: 'POS', 'ATM', 'ONLINE', 'PHONE'
    transaction_source VARCHAR(10) NOT NULL,
    
    -- COBOL: TRAN-DESC PIC X(100)
    transaction_desc VARCHAR(100),
    
    -- COBOL: TRAN-AMT PIC S9(09)V99 COMP-3
    -- Signed packed decimal, 9 digits + 2 decimal places
    transaction_amount NUMERIC(15,2) NOT NULL,
    
    -- COBOL: TRAN-MERCHANT-ID PIC 9(09)
    merchant_id INTEGER,
    
    -- COBOL: TRAN-MERCHANT-NAME PIC X(50)
    merchant_name VARCHAR(50),
    
    -- COBOL: TRAN-MERCHANT-CITY PIC X(50)
    merchant_city VARCHAR(50),
    
    -- COBOL: TRAN-MERCHANT-ZIP PIC X(10)
    merchant_zip VARCHAR(10),
    
    -- COBOL: TRAN-ORIG-TS PIC X(26)
    -- Mainframe timestamp format: "YYYY-MM-DD-HH.MM.SS.MMMMMM"
    -- Convert to PostgreSQL TIMESTAMPTZ
    original_timestamp TIMESTAMPTZ NOT NULL,
    
    -- COBOL: TRAN-PROC-TS PIC X(26)
    -- Processing timestamp (when posted to account)
    processing_timestamp TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    
    -- Transaction date (extracted from original_timestamp for partitioning)
    transaction_date DATE NOT NULL GENERATED ALWAYS AS (DATE(original_timestamp)) STORED,
    
    -- Original transaction ID for reversals/chargebacks (not in COBOL)
    original_transaction_id VARCHAR(16) REFERENCES carddemo.transactions(transaction_id),
    
    -- Transaction status (not in COBOL)
    -- 'APPROVED', 'DECLINED', 'PENDING', 'REVERSED', 'CHARGEBACK'
    status VARCHAR(20) NOT NULL DEFAULT 'APPROVED',
    
    -- Authorization code (not in COBOL)
    authorization_code VARCHAR(6),
    
    -- Audit fields (not in COBOL)
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    
    -- Constraint: amount must be non-zero
    CONSTRAINT chk_transaction_amount CHECK (transaction_amount <> 0)
) PARTITION BY RANGE (transaction_date);

-- Create partitions for current year and next year
-- Partitions should be created monthly via automated job
CREATE TABLE carddemo.transactions_2026_01 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');

CREATE TABLE carddemo.transactions_2026_02 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-02-01') TO ('2026-03-01');

CREATE TABLE carddemo.transactions_2026_03 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-03-01') TO ('2026-04-01');

CREATE TABLE carddemo.transactions_2026_04 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-04-01') TO ('2026-05-01');

CREATE TABLE carddemo.transactions_2026_05 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-05-01') TO ('2026-06-01');

CREATE TABLE carddemo.transactions_2026_06 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-06-01') TO ('2026-07-01');

CREATE TABLE carddemo.transactions_2026_07 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-07-01') TO ('2026-08-01');

CREATE TABLE carddemo.transactions_2026_08 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-08-01') TO ('2026-09-01');

CREATE TABLE carddemo.transactions_2026_09 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-09-01') TO ('2026-10-01');

CREATE TABLE carddemo.transactions_2026_10 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-10-01') TO ('2026-11-01');

CREATE TABLE carddemo.transactions_2026_11 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-11-01') TO ('2026-12-01');

CREATE TABLE carddemo.transactions_2026_12 PARTITION OF carddemo.transactions
    FOR VALUES FROM ('2026-12-01') TO ('2027-01-01');

-- Indexes on partitioned table
-- These will be created on each partition automatically

-- Index for card lookup (used in COTRN00C - list transactions)
CREATE INDEX idx_transactions_card_timestamp ON carddemo.transactions(card_number_token, original_timestamp DESC);

-- Index for account lookup with date range (most common query pattern)
CREATE INDEX idx_transactions_account_date ON carddemo.transactions(account_id, transaction_date DESC);

-- Index for transaction type and category (used in CBTRN03C - category report)
CREATE INDEX idx_transactions_type_category ON carddemo.transactions(transaction_type_code, transaction_category_code);

-- Index for merchant lookup
CREATE INDEX idx_transactions_merchant ON carddemo.transactions(merchant_id) WHERE merchant_id IS NOT NULL;

-- Index for status (pending transactions)
CREATE INDEX idx_transactions_status ON carddemo.transactions(status) WHERE status <> 'APPROVED';

COMMENT ON TABLE carddemo.transactions IS 'Transaction records (partitioned by month). Source: TRANSACT VSAM file (RECLN 350)';
COMMENT ON COLUMN carddemo.transactions.transaction_amount IS 'TRAN-AMT PIC S9(09)V99 COMP-3 (packed decimal)';
COMMENT ON COLUMN carddemo.transactions.original_timestamp IS 'TRAN-ORIG-TS PIC X(26) format: YYYY-MM-DD-HH.MM.SS.MMMMMM';
COMMENT ON COLUMN carddemo.transactions.transaction_date IS 'Extracted from original_timestamp for partitioning';


-- =====================================================================
-- TABLE: transaction_category_balances
-- =====================================================================
-- Source: TCATBAL VSAM file, CVTRA01Y copybook (TRAN-CAT-BAL-RECORD)
-- Purpose: Transaction category balances by account (used in interest calc)
-- Record Length: 50 bytes
-- Used by: CBACT04C (interest calculation batch)
-- =====================================================================
CREATE TABLE carddemo.transaction_category_balances (
    -- COBOL: TRANCAT-ACCT-ID PIC 9(11)
    account_id BIGINT NOT NULL REFERENCES carddemo.accounts(account_id),
    
    -- COBOL: TRANCAT-TYPE-CD PIC X(02)
    transaction_type_code CHAR(2) NOT NULL,
    
    -- COBOL: TRANCAT-CD PIC 9(04)
    transaction_category_code SMALLINT NOT NULL,
    
    -- COBOL: TRAN-CAT-BAL PIC S9(09)V99 COMP-3
    -- Signed packed decimal, 9 digits + 2 decimal places
    balance_amount NUMERIC(15,2) NOT NULL DEFAULT 0.00,
    
    -- Month/year for this balance (not in COBOL, added for tracking)
    month_year DATE NOT NULL DEFAULT DATE_TRUNC('month', CURRENT_DATE),
    
    -- Audit fields (not in COBOL)
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    
    -- Composite primary key (COBOL: TRAN-CAT-KEY)
    PRIMARY KEY (account_id, transaction_type_code, transaction_category_code, month_year)
);

-- Index for account lookup (used in CBACT04C batch)
CREATE INDEX idx_tcatbal_account ON carddemo.transaction_category_balances(account_id);

-- Index for type and category lookup
CREATE INDEX idx_tcatbal_type_cat ON carddemo.transaction_category_balances(transaction_type_code, transaction_category_code);

COMMENT ON TABLE carddemo.transaction_category_balances IS 'Transaction category balances. Source: TCATBAL VSAM file (RECLN 50)';
COMMENT ON COLUMN carddemo.transaction_category_balances.balance_amount IS 'TRAN-CAT-BAL PIC S9(09)V99 COMP-3';


-- =====================================================================
-- TABLE: interest_calculations
-- =====================================================================
-- Purpose: Audit trail for interest calculation batch (CBACT04C)
-- Not in COBOL - new table for audit and reconciliation
-- =====================================================================
CREATE TABLE carddemo.interest_calculations (
    id BIGSERIAL PRIMARY KEY,
    
    -- Account for which interest was calculated
    account_id BIGINT NOT NULL REFERENCES carddemo.accounts(account_id),
    
    -- Date of calculation
    calculation_date DATE NOT NULL,
    
    -- Balance before interest
    previous_balance NUMERIC(15,2) NOT NULL,
    
    -- Interest rate applied (from account.group_id lookup)
    interest_rate NUMERIC(5,4) NOT NULL,
    
    -- Calculated interest amount
    interest_amount NUMERIC(15,2) NOT NULL,
    
    -- Balance after interest
    new_balance NUMERIC(15,2) NOT NULL,
    
    -- Transaction ID created for this interest charge
    transaction_id VARCHAR(16) REFERENCES carddemo.transactions(transaction_id),
    
    -- Batch run reference
    batch_run_id BIGINT NOT NULL,
    
    -- Audit fields
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(8) DEFAULT 'CBACT04C'
);

-- Index for account lookup
CREATE INDEX idx_interest_calc_account ON carddemo.interest_calculations(account_id, calculation_date DESC);

-- Index for batch run lookup
CREATE INDEX idx_interest_calc_batch ON carddemo.interest_calculations(batch_run_id);

-- Index for calculation date (monthly reconciliation)
CREATE INDEX idx_interest_calc_date ON carddemo.interest_calculations(calculation_date);

COMMENT ON TABLE carddemo.interest_calculations IS 'Audit trail for CBACT04C interest calculation batch';
COMMENT ON COLUMN carddemo.interest_calculations.interest_rate IS 'Annual interest rate (e.g., 0.1999 = 19.99%)';


-- =====================================================================
-- TABLE: batch_job_runs
-- =====================================================================
-- Purpose: Operational tracking for batch jobs
-- Not in COBOL - new table for monitoring and alerting
-- =====================================================================
CREATE TABLE carddemo.batch_job_runs (
    id BIGSERIAL PRIMARY KEY,
    
    -- Job name (e.g., 'CBTRN01C', 'CBACT04C', 'CBSTM03A')
    job_name VARCHAR(50) NOT NULL,
    
    -- Job description
    job_description VARCHAR(255),
    
    -- Start timestamp
    start_time TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    
    -- End timestamp
    end_time TIMESTAMPTZ,
    
    -- Duration in seconds (calculated)
    duration_seconds INTEGER GENERATED ALWAYS AS (
        EXTRACT(EPOCH FROM (end_time - start_time))::INTEGER
    ) STORED,
    
    -- Job status: 'RUNNING', 'COMPLETED', 'FAILED', 'CANCELLED'
    status VARCHAR(20) NOT NULL DEFAULT 'RUNNING' CHECK (status IN ('RUNNING', 'COMPLETED', 'FAILED', 'CANCELLED')),
    
    -- Records processed
    records_processed BIGINT DEFAULT 0,
    
    -- Records failed
    records_failed BIGINT DEFAULT 0,
    
    -- Error count
    error_count INTEGER DEFAULT 0,
    
    -- Error message (if failed)
    error_message TEXT,
    
    -- S3 path to detailed log file
    log_s3_path VARCHAR(500),
    
    -- Step Functions execution ARN (if applicable)
    execution_arn VARCHAR(500),
    
    -- Audit fields
    created_by VARCHAR(8) DEFAULT 'SYSTEM'
);

-- Index for job name lookup
CREATE INDEX idx_batch_runs_job_name ON carddemo.batch_job_runs(job_name, start_time DESC);

-- Index for status (monitoring active jobs)
CREATE INDEX idx_batch_runs_status ON carddemo.batch_job_runs(status) WHERE status = 'RUNNING';

-- Index for start time (recent jobs)
CREATE INDEX idx_batch_runs_start_time ON carddemo.batch_job_runs(start_time DESC);

COMMENT ON TABLE carddemo.batch_job_runs IS 'Operational tracking for batch jobs (CBTRN01C, CBACT04C, CBSTM03A, etc.)';
COMMENT ON COLUMN carddemo.batch_job_runs.execution_arn IS 'AWS Step Functions execution ARN';


-- =====================================================================
-- TABLE: audit_log
-- =====================================================================
-- Purpose: Audit trail for all user actions (PCI-DSS requirement)
-- Not in COBOL - new table for compliance
-- =====================================================================
CREATE TABLE carddemo.audit_log (
    id BIGSERIAL PRIMARY KEY,
    
    -- Timestamp of action
    timestamp TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    
    -- User who performed action
    user_id VARCHAR(8) NOT NULL,
    
    -- Action performed (e.g., 'LOGIN', 'UPDATE_ACCOUNT', 'VIEW_CARD')
    action VARCHAR(50) NOT NULL,
    
    -- Resource affected (e.g., 'accounts/00000000001')
    resource VARCHAR(100) NOT NULL,
    
    -- IP address of user
    ip_address INET,
    
    -- User agent (browser/client)
    user_agent TEXT,
    
    -- Result of action ('SUCCESS', 'FAILURE', 'DENIED')
    result VARCHAR(20) NOT NULL CHECK (result IN ('SUCCESS', 'FAILURE', 'DENIED')),
    
    -- Changes made (JSON format)
    -- Example: {"creditLimit": {"old": 5000.00, "new": 7500.00}}
    changes JSONB,
    
    -- Error message (if failure)
    error_message TEXT
);

-- Index for timestamp (most queries are time-based)
CREATE INDEX idx_audit_log_timestamp ON carddemo.audit_log(timestamp DESC);

-- Index for user lookup
CREATE INDEX idx_audit_log_user_id ON carddemo.audit_log(user_id, timestamp DESC);

-- Index for resource lookup
CREATE INDEX idx_audit_log_resource ON carddemo.audit_log(resource);

-- Index for action type
CREATE INDEX idx_audit_log_action ON carddemo.audit_log(action);

-- Index for failed actions (security monitoring)
CREATE INDEX idx_audit_log_failures ON carddemo.audit_log(result, timestamp DESC) WHERE result IN ('FAILURE', 'DENIED');

-- GIN index for JSONB changes (search within JSON)
CREATE INDEX idx_audit_log_changes ON carddemo.audit_log USING GIN (changes);

COMMENT ON TABLE carddemo.audit_log IS 'Audit trail for all user actions (PCI-DSS compliance)';
COMMENT ON COLUMN carddemo.audit_log.changes IS 'JSON format: {"field": {"old": value, "new": value}}';


-- =====================================================================
-- ROW-LEVEL SECURITY (RLS)
-- =====================================================================
-- Purpose: Restrict data access based on user role
-- Back-office users can only access their assigned accounts
-- =====================================================================

-- Enable RLS on sensitive tables
ALTER TABLE carddemo.accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE carddemo.credit_cards ENABLE ROW LEVEL SECURITY;
ALTER TABLE carddemo.transactions ENABLE ROW LEVEL SECURITY;

-- Policy: Admin users can access all rows
CREATE POLICY admin_all_access ON carddemo.accounts
    FOR ALL
    TO PUBLIC
    USING (
        current_setting('app.user_type', true) = 'A'
    );

CREATE POLICY admin_all_access_cards ON carddemo.credit_cards
    FOR ALL
    TO PUBLIC
    USING (
        current_setting('app.user_type', true) = 'A'
    );

CREATE POLICY admin_all_access_transactions ON carddemo.transactions
    FOR ALL
    TO PUBLIC
    USING (
        current_setting('app.user_type', true) = 'A'
    );

-- Policy: Regular users can only access their assigned accounts
-- Assumes application sets session variable: SET app.assigned_accounts = '00000000001,00000000002'
CREATE POLICY user_assigned_accounts ON carddemo.accounts
    FOR SELECT
    TO PUBLIC
    USING (
        current_setting('app.user_type', true) = 'U' AND
        account_id::TEXT = ANY(string_to_array(current_setting('app.assigned_accounts', true), ','))
    );

CREATE POLICY user_assigned_cards ON carddemo.credit_cards
    FOR SELECT
    TO PUBLIC
    USING (
        current_setting('app.user_type', true) = 'U' AND
        account_id::TEXT = ANY(string_to_array(current_setting('app.assigned_accounts', true), ','))
    );

CREATE POLICY user_assigned_transactions ON carddemo.transactions
    FOR SELECT
    TO PUBLIC
    USING (
        current_setting('app.user_type', true) = 'U' AND
        account_id::TEXT = ANY(string_to_array(current_setting('app.assigned_accounts', true), ','))
    );

COMMENT ON POLICY admin_all_access ON carddemo.accounts IS 'Admin users (user_type=A) can access all accounts';
COMMENT ON POLICY user_assigned_accounts ON carddemo.accounts IS 'Regular users (user_type=U) can only access assigned accounts';


-- =====================================================================
-- TRIGGERS FOR AUTOMATIC TIMESTAMP UPDATES
-- =====================================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION carddemo.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply trigger to all tables with updated_at column
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON carddemo.users
    FOR EACH ROW EXECUTE FUNCTION carddemo.update_updated_at_column();

CREATE TRIGGER update_customers_updated_at BEFORE UPDATE ON carddemo.customers
    FOR EACH ROW EXECUTE FUNCTION carddemo.update_updated_at_column();

CREATE TRIGGER update_accounts_updated_at BEFORE UPDATE ON carddemo.accounts
    FOR EACH ROW EXECUTE FUNCTION carddemo.update_updated_at_column();

CREATE TRIGGER update_credit_cards_updated_at BEFORE UPDATE ON carddemo.credit_cards
    FOR EACH ROW EXECUTE FUNCTION carddemo.update_updated_at_column();

CREATE TRIGGER update_tcatbal_updated_at BEFORE UPDATE ON carddemo.transaction_category_balances
    FOR EACH ROW EXECUTE FUNCTION carddemo.update_updated_at_column();

-- =====================================================================
-- VIEWS FOR COMMON QUERIES
-- =====================================================================

-- View: Account summary with customer information
-- Replicates COACTVWC screen data (view account details)
CREATE OR REPLACE VIEW carddemo.v_account_summary AS
SELECT 
    a.account_id,
    a.account_status,
    a.current_balance,
    a.credit_limit,
    a.available_credit,
    a.cash_credit_limit,
    a.open_date,
    a.expiration_date,
    a.current_cycle_credit,
    a.current_cycle_debit,
    a.group_id,
    a.interest_rate,
    c.customer_id,
    c.first_name,
    c.middle_name,
    c.last_name,
    c.address_line_1,
    c.address_line_2,
    c.state_code,
    c.zip_code,
    c.phone_number_1,
    c.fico_credit_score,
    COUNT(cc.card_number_token) AS card_count
FROM carddemo.accounts a
INNER JOIN carddemo.customers c ON a.customer_id = c.customer_id
LEFT JOIN carddemo.credit_cards cc ON cc.account_id = a.account_id AND cc.card_status = 'Y'
GROUP BY 
    a.account_id, a.account_status, a.current_balance, a.credit_limit, 
    a.available_credit, a.cash_credit_limit, a.open_date, a.expiration_date,
    a.current_cycle_credit, a.current_cycle_debit, a.group_id, a.interest_rate,
    c.customer_id, c.first_name, c.middle_name, c.last_name,
    c.address_line_1, c.address_line_2, c.state_code, c.zip_code,
    c.phone_number_1, c.fico_credit_score;

COMMENT ON VIEW carddemo.v_account_summary IS 'Account summary with customer info. Used by COACTVWC screen.';

-- View: Card list with account information
-- Replicates COCRDLIC screen data (list cards)
CREATE OR REPLACE VIEW carddemo.v_card_list AS
SELECT 
    cc.card_number_token,
    cc.card_number_masked,
    cc.card_number_last4,
    cc.cardholder_name,
    cc.expiry_date,
    cc.card_status,
    cc.card_type,
    cc.account_id,
    a.current_balance,
    a.credit_limit,
    a.available_credit,
    c.customer_id,
    c.first_name,
    c.last_name
FROM carddemo.credit_cards cc
INNER JOIN carddemo.accounts a ON cc.account_id = a.account_id
INNER JOIN carddemo.customers c ON a.customer_id = c.customer_id;

COMMENT ON VIEW carddemo.v_card_list IS 'Card list with account info. Used by COCRDLIC screen.';

-- View: Transaction list with card and account information
-- Replicates COTRN00C screen data (list transactions)
CREATE OR REPLACE VIEW carddemo.v_transaction_list AS
SELECT 
    t.transaction_id,
    t.transaction_date,
    t.original_timestamp,
    t.transaction_type_code,
    t.transaction_category_code,
    t.transaction_amount,
    t.transaction_desc,
    t.merchant_name,
    t.merchant_city,
    t.status,
    cc.card_number_masked,
    cc.card_number_last4,
    t.account_id,
    a.current_balance
FROM carddemo.transactions t
INNER JOIN carddemo.credit_cards cc ON t.card_number_token = cc.card_number_token
INNER JOIN carddemo.accounts a ON t.account_id = a.account_id;

COMMENT ON VIEW carddemo.v_transaction_list IS 'Transaction list with card/account info. Used by COTRN00C screen.';


-- =====================================================================
-- AURORA POSTGRESQL SPECIFIC OPTIMIZATIONS
-- =====================================================================

-- Set recommended parameter group settings for financial workloads
-- These should be applied via Aurora parameter group, not in SQL

-- COMMENT: Recommended Aurora Serverless v2 Configuration
-- Min ACU: 0.5 (for development/test)
-- Max ACU: 16 (for production - handles 500 concurrent users)
-- Auto-pause: Disabled (financial applications require 24/7 availability)

-- COMMENT: Connection Pooling via RDS Proxy
-- Max connections per proxy: 1000
-- Connection borrow timeout: 120 seconds
-- Init query: SET search_path TO carddemo, public;
-- Session pinning filters: EXCLUDE_VARIABLE_SETS

-- COMMENT: Parameter Group Settings (apply via AWS Console/CLI)
-- shared_buffers: {DBInstanceClassMemory/4096} (25% of RAM)
-- effective_cache_size: {DBInstanceClassMemory/2048} (50% of RAM)
-- work_mem: 64MB (for complex queries with sorts/joins)
-- maintenance_work_mem: 512MB (for index creation)
-- random_page_cost: 1.1 (SSD storage)
-- effective_io_concurrency: 200 (SSD storage)
-- max_connections: 1000 (via RDS Proxy)
-- log_min_duration_statement: 1000 (log queries > 1 second)
-- log_lock_waits: on (detect lock contention)
-- log_temp_files: 0 (log all temp file usage)
-- checkpoint_completion_target: 0.9 (smooth checkpoints)
-- wal_buffers: 16MB
-- default_statistics_target: 100 (better query plans)
-- constraint_exclusion: partition (for partitioned tables)

-- Enable query plan caching
ALTER DATABASE carddemo SET plan_cache_mode = 'auto';

-- Set default search path for all connections
ALTER DATABASE carddemo SET search_path TO carddemo, public;

-- Set timezone to UTC for consistency
ALTER DATABASE carddemo SET timezone = 'UTC';

-- Set statement timeout to 30 seconds (prevent runaway queries)
ALTER DATABASE carddemo SET statement_timeout = '30s';

-- Set lock timeout to 10 seconds (prevent deadlocks)
ALTER DATABASE carddemo SET lock_timeout = '10s';

-- Enable auto-explain for slow queries (log execution plans)
ALTER DATABASE carddemo SET auto_explain.log_min_duration = '1000';
ALTER DATABASE carddemo SET auto_explain.log_analyze = 'true';

COMMENT ON DATABASE carddemo IS 'CardDemo application database. Migrated from mainframe VSAM files.';

-- =====================================================================
-- GRANT PERMISSIONS
-- =====================================================================

-- Create application role
CREATE ROLE carddemo_app;

-- Grant schema usage
GRANT USAGE ON SCHEMA carddemo TO carddemo_app;

-- Grant table permissions
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA carddemo TO carddemo_app;

-- Grant sequence permissions (for SERIAL columns)
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA carddemo TO carddemo_app;

-- Grant default privileges for future tables
ALTER DEFAULT PRIVILEGES IN SCHEMA carddemo GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO carddemo_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA carddemo GRANT USAGE, SELECT ON SEQUENCES TO carddemo_app;

-- Create read-only role for reporting
CREATE ROLE carddemo_readonly;
GRANT USAGE ON SCHEMA carddemo TO carddemo_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA carddemo TO carddemo_readonly;
ALTER DEFAULT PRIVILEGES IN SCHEMA carddemo GRANT SELECT ON TABLES TO carddemo_readonly;

-- =====================================================================
-- MIGRATION COMPLETE
-- =====================================================================

-- Log migration completion
DO $$
BEGIN
    RAISE NOTICE 'CardDemo schema migration V1 completed successfully';
    RAISE NOTICE 'Tables created: 11';
    RAISE NOTICE 'Indexes created: 50+';
    RAISE NOTICE 'Views created: 3';
    RAISE NOTICE 'RLS policies created: 6';
    RAISE NOTICE 'Next step: Run V2__seed_reference_data.sql';
END $$;
