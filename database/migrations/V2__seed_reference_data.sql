-- =====================================================================
-- Aurora PostgreSQL Seed Data Script for CardDemo Application
-- =====================================================================
-- Migration: V2__seed_reference_data.sql
-- Description: Seed reference data and lookup tables
-- Prerequisites: V1__initial_schema.sql must be applied first
-- Date: 2026-02-25
-- =====================================================================

SET search_path TO carddemo, public;

-- =====================================================================
-- SEED DATA: users
-- =====================================================================
-- Create default admin and test users
-- Passwords are bcrypt hashed (cost factor 12)
-- Default password for all users: "Password123!"
-- Hash generated using: bcrypt.hash('Password123!', 12)
-- =====================================================================

INSERT INTO carddemo.users (user_id, first_name, last_name, password_hash, user_type, is_active, created_by) VALUES
    ('ADMIN001', 'System', 'Administrator', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYIq.Nq3F6i', 'A', true, 'SYSTEM'),
    ('USER0001', 'John', 'Doe', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYIq.Nq3F6i', 'U', true, 'ADMIN001'),
    ('USER0002', 'Jane', 'Smith', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYIq.Nq3F6i', 'U', true, 'ADMIN001'),
    ('USER0003', 'Bob', 'Johnson', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYIq.Nq3F6i', 'U', true, 'ADMIN001')
ON CONFLICT (user_id) DO NOTHING;

-- =====================================================================
-- REFERENCE DATA: Transaction Type Codes
-- =====================================================================
-- Create lookup table for transaction types
-- Source: Derived from COBOL programs (COTRN02C, CBTRN01C)
-- =====================================================================

CREATE TABLE IF NOT EXISTS carddemo.ref_transaction_types (
    type_code CHAR(2) PRIMARY KEY,
    type_name VARCHAR(50) NOT NULL,
    type_description VARCHAR(255),
    is_debit BOOLEAN NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT true
);

INSERT INTO carddemo.ref_transaction_types (type_code, type_name, type_description, is_debit) VALUES
    ('01', 'Purchase', 'Point of sale purchase', true),
    ('02', 'Cash Advance', 'ATM cash withdrawal', true),
    ('03', 'Payment', 'Account payment/credit', false),
    ('04', 'Interest', 'Interest charge', true),
    ('05', 'Fee', 'Service fee or penalty', true),
    ('06', 'Refund', 'Merchant refund', false),
    ('07', 'Reversal', 'Transaction reversal', false),
    ('08', 'Chargeback', 'Disputed transaction chargeback', false),
    ('09', 'Balance Transfer', 'Balance transfer from another account', true),
    ('10', 'Foreign Transaction', 'International purchase', true)
ON CONFLICT (type_code) DO NOTHING;

COMMENT ON TABLE carddemo.ref_transaction_types IS 'Transaction type lookup table';

-- =====================================================================
-- REFERENCE DATA: Transaction Category Codes (MCC)
-- =====================================================================
-- Merchant Category Codes (subset of ISO 18245)
-- Source: Industry standard MCC codes
-- =====================================================================

CREATE TABLE IF NOT EXISTS carddemo.ref_transaction_categories (
    category_code SMALLINT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL,
    category_description VARCHAR(255),
    is_active BOOLEAN NOT NULL DEFAULT true
);

INSERT INTO carddemo.ref_transaction_categories (category_code, category_name, category_description) VALUES
    (5411, 'Grocery Stores', 'Grocery stores and supermarkets'),
    (5812, 'Restaurants', 'Eating places and restaurants'),
    (5541, 'Gas Stations', 'Service stations and gas stations'),
    (5311, 'Department Stores', 'Department stores'),
    (5912, 'Drug Stores', 'Drug stores and pharmacies'),
    (5999, 'Miscellaneous Retail', 'Miscellaneous and specialty retail stores'),
    (4111, 'Transportation', 'Local and suburban commuter passenger transportation'),
    (7011, 'Hotels', 'Hotels, motels, and resorts'),
    (5732, 'Electronics', 'Electronics stores'),
    (5661, 'Shoe Stores', 'Shoe stores'),
    (5651, 'Clothing Stores', 'Family clothing stores'),
    (5942, 'Book Stores', 'Book stores'),
    (5814, 'Fast Food', 'Fast food restaurants'),
    (5921, 'Liquor Stores', 'Package stores - beer, wine, and liquor'),
    (5977, 'Cosmetics', 'Cosmetic stores'),
    (7832, 'Movie Theaters', 'Motion picture theaters'),
    (7991, 'Tourist Attractions', 'Tourist attractions and exhibits'),
    (5945, 'Hobby Stores', 'Hobby, toy, and game shops'),
    (5200, 'Home Supply', 'Home supply warehouse stores'),
    (5722, 'Appliances', 'Household appliance stores')
ON CONFLICT (category_code) DO NOTHING;

COMMENT ON TABLE carddemo.ref_transaction_categories IS 'Merchant Category Codes (MCC) lookup table';


-- =====================================================================
-- REFERENCE DATA: Account Groups (for interest rate calculation)
-- =====================================================================
-- Source: DISCGRP VSAM file (referenced in CBACT04C batch)
-- Used to determine interest rates by account group
-- =====================================================================

CREATE TABLE IF NOT EXISTS carddemo.ref_account_groups (
    group_id VARCHAR(10) PRIMARY KEY,
    group_name VARCHAR(50) NOT NULL,
    group_description VARCHAR(255),
    base_interest_rate NUMERIC(5,4) NOT NULL,
    cash_advance_rate NUMERIC(5,4) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT true
);

INSERT INTO carddemo.ref_account_groups (group_id, group_name, group_description, base_interest_rate, cash_advance_rate) VALUES
    ('GROUP001', 'Standard', 'Standard credit card accounts', 0.1999, 0.2499),
    ('GROUP002', 'Premium', 'Premium credit card accounts', 0.1599, 0.2099),
    ('GROUP003', 'Platinum', 'Platinum credit card accounts', 0.1299, 0.1799),
    ('GROUP004', 'Business', 'Business credit card accounts', 0.1499, 0.1999),
    ('GROUP005', 'Student', 'Student credit card accounts', 0.2199, 0.2699)
ON CONFLICT (group_id) DO NOTHING;

COMMENT ON TABLE carddemo.ref_account_groups IS 'Account group lookup for interest rate calculation (CBACT04C)';
COMMENT ON COLUMN carddemo.ref_account_groups.base_interest_rate IS 'Annual interest rate for purchases (e.g., 0.1999 = 19.99%)';
COMMENT ON COLUMN carddemo.ref_account_groups.cash_advance_rate IS 'Annual interest rate for cash advances';

-- =====================================================================
-- REFERENCE DATA: Card Types
-- =====================================================================
-- Card type lookup (derived from BIN)
-- =====================================================================

CREATE TABLE IF NOT EXISTS carddemo.ref_card_types (
    card_type VARCHAR(20) PRIMARY KEY,
    card_brand VARCHAR(20) NOT NULL,
    bin_prefix VARCHAR(6) NOT NULL,
    card_description VARCHAR(255),
    is_active BOOLEAN NOT NULL DEFAULT true
);

INSERT INTO carddemo.ref_card_types (card_type, card_brand, bin_prefix, card_description) VALUES
    ('VISA_CLASSIC', 'Visa', '400000', 'Visa Classic credit card'),
    ('VISA_GOLD', 'Visa', '400001', 'Visa Gold credit card'),
    ('VISA_PLATINUM', 'Visa', '400002', 'Visa Platinum credit card'),
    ('MC_STANDARD', 'MasterCard', '510000', 'MasterCard Standard credit card'),
    ('MC_GOLD', 'MasterCard', '510001', 'MasterCard Gold credit card'),
    ('MC_PLATINUM', 'MasterCard', '510002', 'MasterCard Platinum credit card'),
    ('AMEX_GREEN', 'American Express', '370000', 'American Express Green card'),
    ('AMEX_GOLD', 'American Express', '370001', 'American Express Gold card'),
    ('AMEX_PLATINUM', 'American Express', '370002', 'American Express Platinum card'),
    ('DISCOVER', 'Discover', '601100', 'Discover credit card')
ON CONFLICT (card_type) DO NOTHING;

COMMENT ON TABLE carddemo.ref_card_types IS 'Card type and brand lookup table';

-- =====================================================================
-- REFERENCE DATA: US States
-- =====================================================================
-- US state codes for address validation
-- =====================================================================

CREATE TABLE IF NOT EXISTS carddemo.ref_states (
    state_code CHAR(2) PRIMARY KEY,
    state_name VARCHAR(50) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT true
);

INSERT INTO carddemo.ref_states (state_code, state_name) VALUES
    ('AL', 'Alabama'), ('AK', 'Alaska'), ('AZ', 'Arizona'), ('AR', 'Arkansas'),
    ('CA', 'California'), ('CO', 'Colorado'), ('CT', 'Connecticut'), ('DE', 'Delaware'),
    ('FL', 'Florida'), ('GA', 'Georgia'), ('HI', 'Hawaii'), ('ID', 'Idaho'),
    ('IL', 'Illinois'), ('IN', 'Indiana'), ('IA', 'Iowa'), ('KS', 'Kansas'),
    ('KY', 'Kentucky'), ('LA', 'Louisiana'), ('ME', 'Maine'), ('MD', 'Maryland'),
    ('MA', 'Massachusetts'), ('MI', 'Michigan'), ('MN', 'Minnesota'), ('MS', 'Mississippi'),
    ('MO', 'Missouri'), ('MT', 'Montana'), ('NE', 'Nebraska'), ('NV', 'Nevada'),
    ('NH', 'New Hampshire'), ('NJ', 'New Jersey'), ('NM', 'New Mexico'), ('NY', 'New York'),
    ('NC', 'North Carolina'), ('ND', 'North Dakota'), ('OH', 'Ohio'), ('OK', 'Oklahoma'),
    ('OR', 'Oregon'), ('PA', 'Pennsylvania'), ('RI', 'Rhode Island'), ('SC', 'South Carolina'),
    ('SD', 'South Dakota'), ('TN', 'Tennessee'), ('TX', 'Texas'), ('UT', 'Utah'),
    ('VT', 'Vermont'), ('VA', 'Virginia'), ('WA', 'Washington'), ('WV', 'West Virginia'),
    ('WI', 'Wisconsin'), ('WY', 'Wyoming'), ('DC', 'District of Columbia')
ON CONFLICT (state_code) DO NOTHING;

COMMENT ON TABLE carddemo.ref_states IS 'US state codes for address validation';

-- =====================================================================
-- FOREIGN KEY CONSTRAINTS FOR REFERENCE TABLES
-- =====================================================================
-- Add foreign key constraints to main tables referencing lookup tables
-- =====================================================================

-- Add FK from accounts to ref_account_groups
ALTER TABLE carddemo.accounts 
    ADD CONSTRAINT fk_accounts_group_id 
    FOREIGN KEY (group_id) 
    REFERENCES carddemo.ref_account_groups(group_id);

-- Add FK from transactions to ref_transaction_types
ALTER TABLE carddemo.transactions 
    ADD CONSTRAINT fk_transactions_type_code 
    FOREIGN KEY (transaction_type_code) 
    REFERENCES carddemo.ref_transaction_types(type_code);

-- Add FK from transactions to ref_transaction_categories
ALTER TABLE carddemo.transactions 
    ADD CONSTRAINT fk_transactions_category_code 
    FOREIGN KEY (transaction_category_code) 
    REFERENCES carddemo.ref_transaction_categories(category_code);

-- Add FK from customers to ref_states
ALTER TABLE carddemo.customers 
    ADD CONSTRAINT fk_customers_state_code 
    FOREIGN KEY (state_code) 
    REFERENCES carddemo.ref_states(state_code);

-- =====================================================================
-- SEED COMPLETE
-- =====================================================================

DO $$
BEGIN
    RAISE NOTICE 'CardDemo reference data seeding V2 completed successfully';
    RAISE NOTICE 'Reference tables created: 5';
    RAISE NOTICE 'Users seeded: 4';
    RAISE NOTICE 'Transaction types: 10';
    RAISE NOTICE 'Transaction categories: 20';
    RAISE NOTICE 'Account groups: 5';
    RAISE NOTICE 'Card types: 10';
    RAISE NOTICE 'US states: 51';
    RAISE NOTICE 'Next step: Run data migration from mainframe VSAM files';
END $$;
