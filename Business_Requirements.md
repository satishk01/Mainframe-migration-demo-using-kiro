# Business Requirements Document (BRD)
## AWS Mainframe Modernization - CardDemo Application

**Document Version:** 1.0  
**Date:** February 25, 2026  
**Project:** Mainframe to Cloud Migration - Credit Card Management System

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Business Context](#2-business-context)
3. [Functional Requirements](#3-functional-requirements)
4. [Non-Functional Requirements](#4-non-functional-requirements)
5. [Data Requirements](#5-data-requirements)
6. [Integration Requirements](#6-integration-requirements)
7. [Migration Constraints & Assumptions](#7-migration-constraints--assumptions)
8. [Acceptance Criteria](#8-acceptance-criteria)
9. [Traceability Matrix](#9-traceability-matrix)

---

## 1. EXECUTIVE SUMMARY

### 1.1 Application Purpose and Business Domain

The CardDemo application is a comprehensive **credit card lifecycle management system** that handles the complete spectrum of credit card operations including:
- Customer and account management
- Credit card issuance and maintenance
- Transaction processing and authorization
- Bill payment processing
- Interest calculation and statement generation
- User administration and security

### 1.2 Current State

**Technology Stack:**
- **Platform:** IBM Mainframe (z/OS)
- **Programming Language:** COBOL (CICS online, Batch programs)
- **Transaction Manager:** CICS (Customer Information Control System)
- **Data Storage:** VSAM (Virtual Storage Access Method) files
- **Screen Interface:** BMS (Basic Mapping Support) - 3270 green screens
- **Batch Processing:** JCL (Job Control Language)

**Key VSAM Files:**
- ACCTDAT - Account master data
- CARDDAT - Credit card master data
- CUSTDAT - Customer master data
- CCXREF - Card-to-Account cross-reference
- USRSEC - User security data
- TRANSACT - Transaction records
- TCATBAL - Transaction category balances


### 1.3 Modernization Objective

**Target Architecture:**
- **Platform:** AWS Cloud (Amazon ECS with Fargate)
- **Programming Language:** TypeScript/Node.js microservices
- **Database:** Amazon Aurora PostgreSQL
- **API Layer:** RESTful APIs with API Gateway
- **User Interface:** Modern web-based responsive UI (React/Angular)
- **Authentication:** AWS Cognito or IAM-based authentication
- **Batch Processing:** AWS Batch or Step Functions

**Business Drivers:**
- Reduce operational costs associated with mainframe maintenance
- Address talent scarcity in COBOL/mainframe skills
- Improve user experience with modern web interfaces
- Enable faster feature deployment and agility
- Improve scalability and disaster recovery capabilities
- Enable integration with modern payment networks and APIs

### 1.4 Key Stakeholders and User Personas

**Primary Stakeholders:**
- **Business Sponsor:** CFO / CIO
- **Product Owner:** Head of Credit Card Operations
- **Technical Lead:** Enterprise Architect
- **Compliance Officer:** Risk & Compliance Manager

**User Personas:**

1. **Administrator User (ADMIN)**
   - Full system access
   - User management capabilities
   - System configuration
   - Access to all functional areas

2. **Regular User (USER)**
   - Account viewing and updates
   - Card management
   - Transaction viewing
   - Bill payment processing
   - Limited to assigned accounts

3. **Back-Office Operations Staff**
   - Batch job monitoring
   - Report generation
   - Data reconciliation

---

## 2. BUSINESS CONTEXT

### 2.1 Industry Domain

**Financial Services - Credit Card Lifecycle Management**

The application supports the complete credit card business process:
- Customer onboarding and KYC (Know Your Customer)
- Credit assessment and account opening
- Card issuance and activation
- Transaction authorization and posting
- Billing cycle management
- Payment processing
- Interest calculation
- Statement generation
- Account maintenance and closure


### 2.2 Regulatory Considerations

**PCI-DSS (Payment Card Industry Data Security Standard):**
- Card numbers must be masked in displays (show only last 4 digits)
- Secure storage of cardholder data
- Access controls and authentication
- Audit logging of all access to cardholder data
- Encryption of data in transit and at rest

**Data Retention:**
- Transaction records: Minimum 7 years
- Account statements: Minimum 7 years
- Audit logs: Minimum 3 years
- Customer data: Duration of relationship + 7 years

**Audit Trail Requirements:**
- All financial transactions must be immutable
- User actions must be logged with timestamp and user ID
- Changes to account data must maintain history
- Failed authentication attempts must be logged

**Regulatory Compliance:**
- SOX (Sarbanes-Oxley) compliance for financial reporting
- GLBA (Gramm-Leach-Bliley Act) for customer privacy
- State-specific consumer protection laws

### 2.3 Current Pain Points of Mainframe

**Operational Costs:**
- High MIPS (Million Instructions Per Second) costs
- Expensive software licensing (CICS, DB2, utilities)
- Specialized hardware maintenance costs
- Premium support contracts

**Talent Scarcity:**
- Aging workforce with COBOL expertise
- Difficulty recruiting new COBOL developers
- Knowledge transfer challenges
- High contractor rates for mainframe skills

**Green-Screen User Experience:**
- 3270 terminal emulation required
- Non-intuitive navigation (PF keys)
- Limited data visualization
- No mobile access
- Poor user productivity

**Technical Limitations:**
- Difficult integration with modern APIs
- Limited scalability options
- Slow deployment cycles
- Complex testing environments
- Batch processing windows constraints

---

## 3. FUNCTIONAL REQUIREMENTS

### 3.1 Authentication & Session Management

**FR-AUTH-001: User Login**
- **Description:** Users must authenticate with User ID and Password
- **Business Rule:** 
  - User ID is 8 characters alphanumeric
  - Password validation against USRSEC file
  - Failed login attempts logged
  - User type determines initial menu (ADMIN vs USER)
- **Source Program:** COSGN00C (Transaction CC00)
- **Priority:** MUST HAVE
- **Acceptance Criteria:**
  - Valid credentials grant access
  - Invalid credentials display error message
  - Admin users directed to admin menu (COADM01C)
  - Regular users directed to main menu (COMEN01C)


**FR-AUTH-002: Session Management**
- **Description:** Maintain user session across transactions
- **Business Rule:**
  - Session data stored in COMMAREA
  - User ID, User Type, and navigation context preserved
  - PF3 returns to previous screen
- **Source Program:** All CICS programs (COCOM01Y copybook)
- **Priority:** MUST HAVE

**FR-AUTH-003: User Type Authorization**
- **Description:** Enforce role-based access control
- **Business Rule:**
  - ADMIN users: Full access to all functions
  - USER: Limited to assigned accounts and standard operations
- **Source Program:** COSGN00C, COADM01C, COMEN01C
- **Priority:** MUST HAVE

### 3.2 Account Management

**FR-ACCT-001: View Account Details**
- **Description:** Display comprehensive account information
- **Business Rule:**
  - Show Account ID, Customer details, balances, limits, status
  - Display current balance, credit limit, cash credit limit
  - Show account open date, expiration date
  - Display associated customer information
- **Source Program:** COACTVWC (Transaction CAVW)
- **Priority:** MUST HAVE
- **Data Sources:** ACCTDAT, CUSTDAT, CCXREF files

**FR-ACCT-002: Update Account Information**
- **Description:** Modify account attributes
- **Business Rule:**
  - Update credit limits (regular and cash advance)
  - Change account status (Active Y/N)
  - Modify current balance
  - Update cycle credit/debit amounts
  - Validate all numeric fields
  - Validate date formats (YYYY-MM-DD)
  - Confirm changes before committing
- **Source Program:** COACTUPC (Transaction CAUP)
- **Priority:** MUST HAVE
- **Validation Rules:**
  - Credit limit must be positive number
  - Account status must be Y or N
  - Dates must be valid calendar dates
  - Changes require confirmation (F5 to save)

**FR-ACCT-003: Account Search**
- **Description:** Search accounts by Account ID
- **Business Rule:**
  - Account ID is 11-digit numeric
  - Search via CCXREF alternate index
  - Display "not found" if account doesn't exist
- **Source Program:** COACTVWC, COACTUPC
- **Priority:** MUST HAVE


### 3.3 Credit Card Management

**FR-CARD-001: List Credit Cards**
- **Description:** Display paginated list of credit cards
- **Business Rule:**
  - Show 7 cards per page
  - Display Card Number, Account ID, Status
  - Support pagination (PF7=Previous, PF8=Next)
  - Allow selection for detail view (S) or update (U)
  - Filter by Account ID if provided
- **Source Program:** COCRDLIC (Transaction CCLI)
- **Priority:** MUST HAVE
- **Data Source:** CARDDAT file with CARDAIX alternate index

**FR-CARD-002: View Card Details**
- **Description:** Display detailed card information
- **Business Rule:**
  - Show Card Number (16 digits)
  - Display Account ID association
  - Show cardholder name embossed on card
  - Display expiration date (YYYY-MM-DD)
  - Show card status (Active Y/N)
  - Display CVV code (masked for security)
- **Source Program:** COCRDSLC (Transaction CCDL)
- **Priority:** MUST HAVE

**FR-CARD-003: Update Card Information**
- **Description:** Modify credit card attributes
- **Business Rule:**
  - Update cardholder name (alphabetic only)
  - Change card status (Y/N)
  - Modify expiration date
  - Validate expiration month (1-12)
  - Validate expiration year (1950-2099)
  - Confirm changes before saving
  - Lock record during update to prevent concurrent modifications
- **Source Program:** COCRDUPC (Transaction CCUP)
- **Priority:** MUST HAVE
- **Validation Rules:**
  - Card number: 16 digits, numeric
  - Cardholder name: Alphabetic characters and spaces only
  - Expiration month: 01-12
  - Expiration year: Valid 4-digit year
  - Status: Y or N only

**FR-CARD-004: Add New Card**
- **Description:** Issue new credit card to account
- **Business Rule:**
  - Generate unique 16-digit card number
  - Associate with existing Account ID
  - Set initial status as Active
  - Generate CVV code
  - Set expiration date (typically 3-5 years from issue)
- **Source Program:** COCRDUPC (Transaction CCUP)
- **Priority:** MUST HAVE

**FR-CARD-005: Delete/Deactivate Card**
- **Description:** Remove or deactivate credit card
- **Business Rule:**
  - Set card status to 'N' (inactive)
  - Maintain card record for audit purposes
  - Prevent transactions on inactive cards
- **Source Program:** COCRDUPC (Transaction CCUP)
- **Priority:** MUST HAVE


### 3.4 Transaction Management

**FR-TRAN-001: List Transactions**
- **Description:** Display paginated transaction history
- **Business Rule:**
  - Show 10 transactions per page
  - Display Transaction ID, Date, Description, Amount
  - Support pagination (PF7=Previous, PF8=Next)
  - Allow selection for detail view (S)
  - Optional filter by Transaction ID
- **Source Program:** COTRN00C (Transaction CT00)
- **Priority:** MUST HAVE
- **Data Source:** TRANSACT file

**FR-TRAN-002: View Transaction Details**
- **Description:** Display comprehensive transaction information
- **Business Rule:**
  - Show Transaction ID (16 characters)
  - Display transaction type and category
  - Show merchant/origination details
  - Display transaction amount (signed)
  - Show transaction timestamp
  - Display card number used
  - Show authorization code
- **Source Program:** COTRN01C (Transaction CT01)
- **Priority:** MUST HAVE

**FR-TRAN-003: Transaction Date Range Search**
- **Description:** Search transactions by date range
- **Business Rule:**
  - Accept start date and end date
  - Date format: YYYY-MM-DD
  - Return all transactions within range
  - Sort by transaction date descending
- **Source Program:** COTRN02C (Transaction CT02)
- **Priority:** SHOULD HAVE

**FR-TRAN-004: Transaction Posting (Batch)**
- **Description:** Post daily transactions to accounts
- **Business Rule:**
  - Read daily transaction file
  - Validate card number against XREF
  - Validate account status
  - Update account balance
  - Update transaction category balances
  - Create transaction record in TRANSACT file
  - Log errors for invalid transactions
- **Source Program:** CBTRN01C (Batch)
- **Priority:** MUST HAVE

### 3.5 Bill Payment Processing

**FR-BILL-001: View Current Balance**
- **Description:** Display account balance for payment
- **Business Rule:**
  - Show current account balance
  - Display Account ID
  - Show available credit
  - Display last payment date and amount
- **Source Program:** COBIL00C (Transaction CB00)
- **Priority:** MUST HAVE

**FR-BILL-002: Process Bill Payment**
- **Description:** Accept and process account payment
- **Business Rule:**
  - Accept Account ID
  - Display current balance
  - Require confirmation (Y/N)
  - Create payment transaction
  - Update account balance
  - Generate transaction ID
  - Record payment timestamp
  - Payment reduces current balance
- **Source Program:** COBIL00C (Transaction CB00)
- **Priority:** MUST HAVE
- **Validation Rules:**
  - Account must exist
  - Balance must be greater than zero
  - Confirmation required before processing


### 3.6 Interest Calculation (Batch)

**FR-INT-001: Calculate Monthly Interest**
- **Description:** Calculate and apply interest charges to accounts
- **Business Rule:**
  - Read transaction category balances (TCATBAL)
  - Calculate interest based on account group and transaction type
  - Apply discount group rates if applicable
  - Update account balance with interest charges
  - Create interest transaction records
  - Process all accounts in batch window
- **Source Program:** CBACT04C (Batch)
- **Priority:** MUST HAVE
- **Calculation Rules:**
  - Interest rate varies by account group
  - Different rates for purchase vs. cash advance
  - Discount groups receive reduced rates
  - Interest calculated on daily balance
  - Compounded monthly

**FR-INT-002: Interest Rate Management**
- **Description:** Maintain interest rate tables
- **Business Rule:**
  - Store rates by account group
  - Store rates by transaction type
  - Support discount group rates
  - Effective date tracking
- **Source Program:** CBACT04C (Batch)
- **Priority:** MUST HAVE
- **Data Source:** DISCGRP file

### 3.7 Statement Generation (Batch)

**FR-STMT-001: Generate Account Statements**
- **Description:** Create monthly account statements
- **Business Rule:**
  - Generate statement for each active account
  - Include account summary (balance, credit limit, FICO score)
  - List all transactions for billing cycle
  - Calculate total charges and credits
  - Format in plain text and HTML
  - Include customer name and address
  - Show statement date and due date
- **Source Program:** CBSTM03A, CBSTM03B (Batch)
- **Priority:** MUST HAVE
- **Output Formats:**
  - Plain text (80-character width)
  - HTML (email-ready format)

**FR-STMT-002: Statement Distribution**
- **Description:** Deliver statements to customers
- **Business Rule:**
  - Generate PDF from HTML
  - Email to customer email address
  - Archive statement for 7 years
  - Track delivery status
- **Source Program:** CBSTM03A, CBSTM03B (Batch)
- **Priority:** SHOULD HAVE

### 3.8 Transaction Reporting (Batch)

**FR-RPT-001: Daily Transaction Report**
- **Description:** Generate daily transaction summary
- **Business Rule:**
  - Summarize transactions by type
  - Calculate total debits and credits
  - Show transaction counts
  - Identify exceptions and errors
- **Source Program:** CBTRN02C (Batch)
- **Priority:** MUST HAVE

**FR-RPT-002: Transaction Category Report**
- **Description:** Report transactions by category
- **Business Rule:**
  - Group by transaction category code
  - Show totals by category
  - Calculate percentages
  - Identify top categories
- **Source Program:** CBTRN03C (Batch)
- **Priority:** SHOULD HAVE


### 3.9 User Administration

**FR-USER-001: List Users**
- **Description:** Display paginated list of system users
- **Business Rule:**
  - Show 10 users per page
  - Display User ID, First Name, Last Name, User Type
  - Support pagination (PF7=Previous, PF8=Next)
  - Allow selection for update (U) or delete (D)
  - Admin users only
- **Source Program:** COUSR00C (Transaction CU00)
- **Priority:** MUST HAVE
- **Data Source:** USRSEC file

**FR-USER-002: Add New User**
- **Description:** Create new system user account
- **Business Rule:**
  - Assign unique User ID (8 characters)
  - Set password (encrypted storage)
  - Assign user type (ADMIN or USER)
  - Capture first name and last name
  - Set initial status as active
  - Admin users only
- **Source Program:** COUSR01C (Transaction CU01)
- **Priority:** MUST HAVE
- **Validation Rules:**
  - User ID must be unique
  - Password minimum 8 characters
  - User type must be valid value
  - Names must be alphabetic

**FR-USER-003: Update User**
- **Description:** Modify existing user account
- **Business Rule:**
  - Update user name
  - Change user type
  - Reset password
  - Change user status (active/inactive)
  - Admin users only
- **Source Program:** COUSR02C (Transaction CU02)
- **Priority:** MUST HAVE

**FR-USER-004: Delete User**
- **Description:** Remove user account
- **Business Rule:**
  - Confirm deletion
  - Prevent deletion of currently logged-in user
  - Maintain audit trail of deletion
  - Admin users only
- **Source Program:** COUSR03C (Transaction CU03)
- **Priority:** MUST HAVE

---

## 4. NON-FUNCTIONAL REQUIREMENTS

### 4.1 Performance Requirements

**NFR-PERF-001: Online Transaction Response Time**
- **Requirement:** Sub-200ms response time for 95% of online transactions
- **Measurement:** From user action to screen refresh
- **Priority:** MUST HAVE
- **Target:** 
  - Account lookup: < 100ms
  - Card search: < 150ms
  - Transaction list: < 200ms
  - Update operations: < 250ms

**NFR-PERF-002: Batch Processing Window**
- **Requirement:** Complete all nightly batch jobs within 4-hour window
- **Jobs Included:**
  - Transaction posting (CBTRN01C)
  - Interest calculation (CBACT04C)
  - Statement generation (CBSTM03A/B)
  - Reports (CBTRN02C, CBTRN03C)
- **Priority:** MUST HAVE
- **Target Window:** 2:00 AM - 6:00 AM

**NFR-PERF-003: Concurrent Users**
- **Requirement:** Support 500 concurrent online users
- **Priority:** MUST HAVE
- **Scalability:** Auto-scale to 1000 users during peak periods


### 4.2 Availability Requirements

**NFR-AVAIL-001: System Uptime**
- **Requirement:** 99.9% uptime SLA (8.76 hours downtime per year)
- **Measurement:** Excluding planned maintenance windows
- **Priority:** MUST HAVE
- **Maintenance Windows:** 
  - Monthly: 2nd Sunday 2:00 AM - 6:00 AM
  - Emergency: As needed with 24-hour notice

**NFR-AVAIL-002: Disaster Recovery**
- **Requirement:** RPO (Recovery Point Objective) = 1 hour
- **Requirement:** RTO (Recovery Time Objective) = 4 hours
- **Priority:** MUST HAVE
- **Implementation:** Multi-AZ deployment with automated failover

**NFR-AVAIL-003: Backup and Recovery**
- **Requirement:** Daily automated backups
- **Retention:** 30 days online, 7 years archived
- **Priority:** MUST HAVE

### 4.3 Security Requirements

**NFR-SEC-001: Authentication**
- **Requirement:** Multi-factor authentication for admin users
- **Requirement:** Password complexity requirements
  - Minimum 8 characters
  - Mix of uppercase, lowercase, numbers, special characters
  - Password expiration every 90 days
- **Priority:** MUST HAVE

**NFR-SEC-002: Authorization**
- **Requirement:** Role-based access control (RBAC)
- **Roles:** ADMIN, USER
- **Priority:** MUST HAVE
- **Implementation:** Enforce at API and UI layers

**NFR-SEC-003: Data Encryption**
- **Requirement:** Encryption at rest (AES-256)
- **Requirement:** Encryption in transit (TLS 1.2+)
- **Priority:** MUST HAVE
- **Scope:** All cardholder data, passwords, PII

**NFR-SEC-004: PCI-DSS Compliance**
- **Requirement:** Mask card numbers (show last 4 digits only)
- **Requirement:** Secure storage of CVV (encrypted)
- **Requirement:** Audit logging of all cardholder data access
- **Priority:** MUST HAVE

**NFR-SEC-005: Session Management**
- **Requirement:** Session timeout after 15 minutes of inactivity
- **Requirement:** Secure session token generation
- **Priority:** MUST HAVE

### 4.4 Scalability Requirements

**NFR-SCALE-001: ECS Auto-Scaling**
- **Requirement:** Auto-scale based on CPU and memory utilization
- **Thresholds:**
  - Scale up: CPU > 70% for 5 minutes
  - Scale down: CPU < 30% for 10 minutes
- **Priority:** MUST HAVE

**NFR-SCALE-002: Database Scaling**
- **Requirement:** Aurora PostgreSQL read replicas for read-heavy operations
- **Requirement:** Automatic storage scaling
- **Priority:** MUST HAVE

**NFR-SCALE-003: Data Volume**
- **Requirement:** Support 1 million accounts
- **Requirement:** Support 10 million transactions per month
- **Requirement:** Support 2 million active cards
- **Priority:** MUST HAVE


### 4.5 Auditability Requirements

**NFR-AUDIT-001: Transaction Audit Trail**
- **Requirement:** All financial transactions must be immutable
- **Requirement:** Maintain complete audit trail with:
  - Transaction ID
  - User ID who initiated
  - Timestamp (to millisecond precision)
  - Before and after values for updates
  - IP address and session ID
- **Priority:** MUST HAVE
- **Retention:** 7 years minimum

**NFR-AUDIT-002: User Activity Logging**
- **Requirement:** Log all user actions including:
  - Login/logout events
  - Failed authentication attempts
  - Data access (read operations)
  - Data modifications (create, update, delete)
  - Administrative actions
- **Priority:** MUST HAVE
- **Retention:** 3 years minimum

**NFR-AUDIT-003: System Event Logging**
- **Requirement:** Log system events including:
  - Application errors and exceptions
  - Batch job execution (start, end, status)
  - Database connection events
  - API calls and responses
- **Priority:** MUST HAVE
- **Retention:** 1 year minimum

### 4.6 Usability Requirements

**NFR-USE-001: Web Interface**
- **Requirement:** Modern responsive web UI
- **Requirement:** Support desktop and tablet devices
- **Priority:** MUST HAVE
- **Browsers:** Chrome, Firefox, Safari, Edge (latest 2 versions)

**NFR-USE-002: Accessibility**
- **Requirement:** WCAG 2.1 Level AA compliance
- **Priority:** SHOULD HAVE

**NFR-USE-003: User Training**
- **Requirement:** Online help and documentation
- **Requirement:** Context-sensitive help
- **Priority:** SHOULD HAVE

---

## 5. DATA REQUIREMENTS

### 5.1 VSAM Files to PostgreSQL Tables Mapping

#### 5.1.1 ACCTDAT - Account Master Data

**Business Purpose:** Stores credit card account information including balances, limits, and status

**Current Structure (VSAM):**
- Record Length: 300 bytes
- Key: Account ID (11 digits)
- Organization: KSDS (Key-Sequenced Data Set)

**Target PostgreSQL Table: `accounts`**

| Column Name | Data Type | Description | Business Rule |
|------------|-----------|-------------|---------------|
| account_id | BIGINT | Primary Key, 11-digit account number | Unique, NOT NULL |
| active_status | CHAR(1) | Account active flag | Y/N, NOT NULL |
| current_balance | DECIMAL(12,2) | Current account balance | Can be negative |
| credit_limit | DECIMAL(12,2) | Maximum credit limit | Must be positive |
| cash_credit_limit | DECIMAL(12,2) | Cash advance limit | Must be positive |
| open_date | DATE | Account opening date | NOT NULL |
| expiration_date | DATE | Account expiration date | Must be > open_date |
| reissue_date | DATE | Last reissue date | Optional |
| current_cycle_credit | DECIMAL(12,2) | Credits in current billing cycle | Default 0 |
| current_cycle_debit | DECIMAL(12,2) | Debits in current billing cycle | Default 0 |
| group_id | VARCHAR(10) | Account group for interest rates | Foreign key to groups |
| created_at | TIMESTAMP | Record creation timestamp | Auto-generated |
| updated_at | TIMESTAMP | Last update timestamp | Auto-updated |
| updated_by | VARCHAR(8) | User who last updated | Foreign key to users |

**Indexes:**
- Primary Key: account_id
- Index on: group_id, active_status


#### 5.1.2 CARDDAT - Credit Card Master Data

**Business Purpose:** Stores credit card details including card number, status, and expiration

**Current Structure (VSAM):**
- Record Length: 150 bytes
- Key: Card Number (16 characters)
- Alternate Key: Account ID (11 digits)
- Organization: KSDS with AIX (Alternate Index)

**Target PostgreSQL Table: `cards`**

| Column Name | Data Type | Description | Business Rule |
|------------|-----------|-------------|---------------|
| card_number | VARCHAR(16) | Primary Key, 16-digit card number | Unique, NOT NULL |
| account_id | BIGINT | Associated account | Foreign key to accounts |
| card_type | VARCHAR(10) | Card type (VISA, MC, AMEX) | NOT NULL |
| embossed_name | VARCHAR(50) | Name on card | NOT NULL |
| expiration_date | DATE | Card expiration date | NOT NULL |
| cvv_code | VARCHAR(3) | CVV security code | Encrypted, NOT NULL |
| active_status | CHAR(1) | Card active flag | Y/N, NOT NULL |
| issue_date | DATE | Card issue date | NOT NULL |
| created_at | TIMESTAMP | Record creation timestamp | Auto-generated |
| updated_at | TIMESTAMP | Last update timestamp | Auto-updated |
| updated_by | VARCHAR(8) | User who last updated | Foreign key to users |

**Indexes:**
- Primary Key: card_number
- Index on: account_id, active_status
- Index on: expiration_date (for expiry monitoring)

#### 5.1.3 CUSTDAT - Customer Master Data

**Business Purpose:** Stores customer personal information and demographics

**Current Structure (VSAM):**
- Record Length: 500 bytes
- Key: Customer ID (9 digits)
- Organization: KSDS

**Target PostgreSQL Table: `customers`**

| Column Name | Data Type | Description | Business Rule |
|------------|-----------|-------------|---------------|
| customer_id | INTEGER | Primary Key, 9-digit customer number | Unique, NOT NULL |
| first_name | VARCHAR(25) | Customer first name | NOT NULL |
| middle_name | VARCHAR(25) | Customer middle name | Optional |
| last_name | VARCHAR(25) | Customer last name | NOT NULL |
| address_line_1 | VARCHAR(50) | Street address | NOT NULL |
| address_line_2 | VARCHAR(50) | Apartment/Suite | Optional |
| address_line_3 | VARCHAR(50) | Additional address | Optional |
| city | VARCHAR(50) | City | NOT NULL |
| state_code | CHAR(2) | State code | NOT NULL |
| country_code | CHAR(3) | Country code | NOT NULL |
| zip_code | VARCHAR(10) | Postal code | NOT NULL |
| phone_number_1 | VARCHAR(15) | Primary phone | NOT NULL |
| phone_number_2 | VARCHAR(15) | Secondary phone | Optional |
| ssn | VARCHAR(9) | Social Security Number | Encrypted, Unique |
| govt_issued_id | VARCHAR(20) | Government ID | Optional |
| date_of_birth | DATE | Date of birth | NOT NULL |
| eft_account_id | VARCHAR(10) | EFT account for payments | Optional |
| primary_card_indicator | CHAR(1) | Primary cardholder flag | Y/N |
| fico_credit_score | SMALLINT | Credit score | 300-850 range |
| created_at | TIMESTAMP | Record creation timestamp | Auto-generated |
| updated_at | TIMESTAMP | Last update timestamp | Auto-updated |

**Indexes:**
- Primary Key: customer_id
- Unique Index on: ssn (encrypted)
- Index on: last_name, first_name


#### 5.1.4 CCXREF - Card-to-Account Cross-Reference

**Business Purpose:** Links credit cards to accounts and customers

**Current Structure (VSAM):**
- Record Length: 50 bytes
- Key: Card Number (16 characters)
- Alternate Key: Account ID (11 digits)
- Organization: KSDS with AIX

**Target PostgreSQL Table: `card_account_xref`**

| Column Name | Data Type | Description | Business Rule |
|------------|-----------|-------------|---------------|
| card_number | VARCHAR(16) | Credit card number | Foreign key to cards |
| customer_id | INTEGER | Customer ID | Foreign key to customers |
| account_id | BIGINT | Account ID | Foreign key to accounts |
| created_at | TIMESTAMP | Record creation timestamp | Auto-generated |

**Indexes:**
- Primary Key: card_number
- Index on: account_id
- Index on: customer_id

**Referential Integrity:**
- card_number → cards.card_number (CASCADE on delete)
- customer_id → customers.customer_id (RESTRICT on delete)
- account_id → accounts.account_id (RESTRICT on delete)

#### 5.1.5 USRSEC - User Security Data

**Business Purpose:** Stores system user credentials and authorization

**Current Structure (VSAM):**
- Record Length: 100 bytes
- Key: User ID (8 characters)
- Organization: KSDS

**Target PostgreSQL Table: `users`**

| Column Name | Data Type | Description | Business Rule |
|------------|-----------|-------------|---------------|
| user_id | VARCHAR(8) | Primary Key, user login ID | Unique, NOT NULL |
| password_hash | VARCHAR(256) | Encrypted password | NOT NULL |
| first_name | VARCHAR(25) | User first name | NOT NULL |
| last_name | VARCHAR(25) | User last name | NOT NULL |
| user_type | VARCHAR(10) | User role (ADMIN/USER) | NOT NULL |
| active_status | CHAR(1) | User active flag | Y/N, NOT NULL |
| last_login | TIMESTAMP | Last successful login | Optional |
| failed_login_count | SMALLINT | Failed login attempts | Default 0 |
| password_changed_date | DATE | Last password change | NOT NULL |
| created_at | TIMESTAMP | Record creation timestamp | Auto-generated |
| updated_at | TIMESTAMP | Last update timestamp | Auto-updated |

**Indexes:**
- Primary Key: user_id
- Index on: user_type, active_status

#### 5.1.6 TRANSACT - Transaction Records

**Business Purpose:** Stores all credit card transactions

**Current Structure (VSAM):**
- Record Length: 350 bytes
- Key: Transaction ID (16 characters)
- Organization: KSDS

**Target PostgreSQL Table: `transactions`**

| Column Name | Data Type | Description | Business Rule |
|------------|-----------|-------------|---------------|
| transaction_id | VARCHAR(16) | Primary Key, unique transaction ID | Unique, NOT NULL |
| card_number | VARCHAR(16) | Card used for transaction | Foreign key to cards |
| account_id | BIGINT | Associated account | Foreign key to accounts |
| transaction_type_code | CHAR(2) | Transaction type | NOT NULL |
| transaction_category_code | SMALLINT | Category code | NOT NULL |
| transaction_source | VARCHAR(10) | Source (POS, ATM, ONLINE) | NOT NULL |
| transaction_description | VARCHAR(100) | Merchant/description | NOT NULL |
| transaction_amount | DECIMAL(12,2) | Transaction amount | NOT NULL (negative for credits) |
| original_timestamp | TIMESTAMP | Transaction date/time | NOT NULL |
| posting_timestamp | TIMESTAMP | Posted to account date/time | NOT NULL |
| merchant_id | VARCHAR(15) | Merchant identifier | Optional |
| merchant_name | VARCHAR(50) | Merchant name | Optional |
| merchant_city | VARCHAR(50) | Merchant city | Optional |
| merchant_zip | VARCHAR(10) | Merchant ZIP code | Optional |
| authorization_code | VARCHAR(6) | Auth code | Optional |
| created_at | TIMESTAMP | Record creation timestamp | Auto-generated |

**Indexes:**
- Primary Key: transaction_id
- Index on: card_number, original_timestamp
- Index on: account_id, posting_timestamp
- Index on: transaction_type_code, transaction_category_code


#### 5.1.7 TCATBAL - Transaction Category Balances

**Business Purpose:** Stores aggregated balances by transaction category for interest calculation

**Current Structure (VSAM):**
- Record Length: 50 bytes
- Key: Account ID + Type Code + Category Code (17 characters)
- Organization: KSDS

**Target PostgreSQL Table: `transaction_category_balances`**

| Column Name | Data Type | Description | Business Rule |
|------------|-----------|-------------|---------------|
| account_id | BIGINT | Account ID | Foreign key to accounts |
| transaction_type_code | CHAR(2) | Transaction type | NOT NULL |
| transaction_category_code | SMALLINT | Category code | NOT NULL |
| balance_amount | DECIMAL(12,2) | Category balance | NOT NULL |
| transaction_count | INTEGER | Number of transactions | Default 0 |
| last_updated | TIMESTAMP | Last update timestamp | Auto-updated |

**Indexes:**
- Primary Key: (account_id, transaction_type_code, transaction_category_code)
- Index on: account_id

### 5.2 Data Relationships and Referential Integrity

**Entity Relationship Diagram (Logical):**

```
customers (1) ----< (M) card_account_xref (M) >---- (1) accounts
                            |
                            | (M)
                            |
                            v (1)
                          cards
                            |
                            | (1)
                            |
                            v (M)
                      transactions
```

**Referential Integrity Rules:**

1. **Customer → Account:**
   - One customer can have multiple accounts
   - Account cannot exist without customer
   - Cascade: Restrict delete if accounts exist

2. **Account → Card:**
   - One account can have multiple cards
   - Card must belong to exactly one account
   - Cascade: Restrict delete if active cards exist

3. **Card → Transaction:**
   - One card can have multiple transactions
   - Transaction must reference valid card
   - Cascade: Restrict delete if transactions exist

4. **Account → Transaction Category Balance:**
   - One account can have multiple category balances
   - Balance must belong to valid account
   - Cascade: Delete balances when account deleted

5. **User → Audit Logs:**
   - One user can have multiple audit entries
   - Audit entry must reference valid user
   - Cascade: Retain audit logs even if user deleted

### 5.3 Data Volume Assumptions

**Current Production Volumes:**
- Accounts: 500,000 active accounts
- Customers: 450,000 customers
- Cards: 750,000 active cards
- Transactions: 5 million per month (60 million per year)
- Users: 50 system users

**Growth Projections (5 years):**
- Accounts: 1,000,000 (100% growth)
- Customers: 900,000 (100% growth)
- Cards: 1,500,000 (100% growth)
- Transactions: 10 million per month (100% growth)
- Users: 100 system users (100% growth)

**Storage Requirements:**
- Current: ~500 GB
- 5-year projection: ~2 TB
- Backup storage: 3x primary (6 TB)


### 5.4 Data Retention Policies

**Operational Data:**
- Active accounts: Retained indefinitely while active
- Closed accounts: 7 years after closure
- Active cards: Retained indefinitely while active
- Expired/cancelled cards: 7 years after expiration

**Transaction Data:**
- All transactions: 7 years minimum (regulatory requirement)
- Transaction category balances: 7 years
- Archived transactions: Move to cold storage after 2 years

**Audit and Compliance Data:**
- User activity logs: 3 years
- System logs: 1 year
- Financial audit trails: 7 years
- Security logs: 3 years

**Customer Data:**
- Active customers: Retained indefinitely
- Inactive customers: 7 years after last activity
- PII data: Purged after retention period (GDPR compliance)

**Archival Strategy:**
- Hot storage: Current year data (Aurora PostgreSQL)
- Warm storage: 1-2 years old (Aurora with reduced IOPS)
- Cold storage: 2-7 years old (S3 Glacier)
- Compliance archive: 7+ years (S3 Glacier Deep Archive)

---

## 6. INTEGRATION REQUIREMENTS

### 6.1 Batch-to-Online Data Dependencies

**INT-BATCH-001: Transaction Posting to Online Availability**
- **Requirement:** Transactions posted by batch must be immediately visible online
- **Dependency:** CBTRN01C (batch) → COTRN00C (online)
- **Data Flow:** TRANSACT file updated by batch, read by online
- **Timing:** Batch completes by 6:00 AM, online available at 6:00 AM
- **Priority:** MUST HAVE

**INT-BATCH-002: Interest Calculation to Account Balance**
- **Requirement:** Interest charges must update account balances
- **Dependency:** CBACT04C (batch) → COACTVWC (online)
- **Data Flow:** ACCTDAT file updated by batch, read by online
- **Timing:** Batch completes by 6:00 AM, balances reflect interest at 6:00 AM
- **Priority:** MUST HAVE

**INT-BATCH-003: Statement Generation to Customer Portal**
- **Requirement:** Generated statements must be accessible online
- **Dependency:** CBSTM03A/B (batch) → Customer portal
- **Data Flow:** Statement files generated, stored in S3, linked to customer
- **Timing:** Statements available within 1 hour of generation
- **Priority:** MUST HAVE

### 6.2 External Interfaces

**INT-EXT-001: Payment Gateway Integration**
- **Description:** Integration with external payment processors
- **Protocol:** RESTful API over HTTPS
- **Data Format:** JSON
- **Authentication:** OAuth 2.0
- **Priority:** FUTURE ENHANCEMENT
- **Use Cases:**
  - Real-time payment authorization
  - Settlement processing
  - Chargeback handling

**INT-EXT-002: Credit Bureau Integration**
- **Description:** Integration with credit reporting agencies
- **Protocol:** Secure FTP or API
- **Data Format:** Metro 2 format or JSON
- **Frequency:** Monthly reporting
- **Priority:** FUTURE ENHANCEMENT

**INT-EXT-003: Email Service Integration**
- **Description:** Integration with email service (AWS SES)
- **Protocol:** AWS SDK
- **Use Cases:**
  - Statement delivery
  - Payment confirmations
  - Account alerts
- **Priority:** SHOULD HAVE


**INT-EXT-004: Fraud Detection System**
- **Description:** Integration with fraud detection service
- **Protocol:** RESTful API
- **Real-time:** Transaction scoring before authorization
- **Priority:** FUTURE ENHANCEMENT

### 6.3 API Gateway Requirements

**INT-API-001: RESTful API Design**
- **Requirement:** All business functions exposed as REST APIs
- **Standards:** OpenAPI 3.0 specification
- **Authentication:** JWT tokens
- **Rate Limiting:** 1000 requests per minute per user
- **Priority:** MUST HAVE

**INT-API-002: API Versioning**
- **Requirement:** Support multiple API versions
- **Strategy:** URI versioning (/api/v1/, /api/v2/)
- **Deprecation:** 6-month notice before version retirement
- **Priority:** MUST HAVE

**INT-API-003: API Documentation**
- **Requirement:** Auto-generated API documentation
- **Tool:** Swagger UI
- **Content:** Endpoints, parameters, examples, error codes
- **Priority:** MUST HAVE

---

## 7. MIGRATION CONSTRAINTS & ASSUMPTIONS

### 7.1 Data Migration Constraints

**MIG-DATA-001: Zero Data Loss**
- **Constraint:** No data loss during migration
- **Validation:** Checksum validation of all migrated records
- **Reconciliation:** Row count and balance totals must match
- **Priority:** MUST HAVE

**MIG-DATA-002: Data Transformation**
- **Constraint:** EBCDIC to ASCII conversion
- **Constraint:** Fixed-length to variable-length fields
- **Constraint:** COMP-3 (packed decimal) to PostgreSQL DECIMAL
- **Constraint:** Date format conversion (YYYYMMDD to YYYY-MM-DD)
- **Priority:** MUST HAVE

**MIG-DATA-003: Data Cleansing**
- **Assumption:** Source data quality is acceptable
- **Requirement:** Identify and fix data quality issues before migration
- **Examples:**
  - Invalid dates
  - Orphaned records (cards without accounts)
  - Duplicate records
- **Priority:** MUST HAVE

### 7.2 Parallel Run Requirements

**MIG-PAR-001: Parallel Run Period**
- **Requirement:** Run mainframe and cloud systems in parallel
- **Duration:** Minimum 30 days
- **Validation:** Daily reconciliation of transactions and balances
- **Priority:** MUST HAVE

**MIG-PAR-002: Dual Data Entry**
- **Requirement:** Transactions entered in both systems
- **Method:** Real-time replication or batch synchronization
- **Validation:** End-of-day reconciliation
- **Priority:** MUST HAVE

**MIG-PAR-003: Cutover Criteria**
- **Criteria:**
  - 30 consecutive days of successful parallel run
  - Zero critical defects
  - All reconciliation discrepancies resolved
  - User acceptance testing completed
  - Disaster recovery tested
- **Priority:** MUST HAVE


### 7.3 Rollback Strategy

**MIG-ROLL-001: Rollback Decision Point**
- **Timing:** Within 72 hours of cutover
- **Criteria for Rollback:**
  - Critical system failure
  - Data corruption detected
  - Performance degradation > 50%
  - Security breach
- **Priority:** MUST HAVE

**MIG-ROLL-002: Rollback Procedure**
- **Requirement:** Documented rollback procedure
- **Steps:**
  1. Freeze cloud system (read-only mode)
  2. Reactivate mainframe system
  3. Synchronize data from cloud to mainframe
  4. Validate data integrity
  5. Resume mainframe operations
- **Testing:** Rollback procedure tested during parallel run
- **Priority:** MUST HAVE

**MIG-ROLL-003: Data Synchronization**
- **Requirement:** Ability to sync data back to mainframe
- **Method:** Reverse ETL process
- **Validation:** Checksum and balance validation
- **Priority:** MUST HAVE

### 7.4 Assumptions

**MIG-ASSUM-001: Infrastructure Readiness**
- **Assumption:** AWS infrastructure provisioned and tested
- **Assumption:** Network connectivity established
- **Assumption:** Security controls implemented

**MIG-ASSUM-002: Team Readiness**
- **Assumption:** Development team trained on TypeScript/Node.js
- **Assumption:** Operations team trained on AWS services
- **Assumption:** Support team trained on new system

**MIG-ASSUM-003: Business Readiness**
- **Assumption:** Business users trained on new UI
- **Assumption:** Business processes documented
- **Assumption:** Change management plan approved

**MIG-ASSUM-004: Third-Party Dependencies**
- **Assumption:** No changes to external interfaces during migration
- **Assumption:** Payment networks support new system
- **Assumption:** Regulatory approvals obtained

---

## 8. ACCEPTANCE CRITERIA

### 8.1 Functional Parity Checklist

**ACC-FUNC-001: Authentication & Session Management**
- [ ] User login with valid credentials succeeds
- [ ] User login with invalid credentials fails with appropriate message
- [ ] Admin users directed to admin menu
- [ ] Regular users directed to main menu
- [ ] Session maintained across transactions
- [ ] Session timeout after 15 minutes of inactivity
- [ ] PF3 (or equivalent) returns to previous screen

**ACC-FUNC-002: Account Management**
- [ ] View account details displays all required fields
- [ ] Account search by Account ID returns correct account
- [ ] Account search with invalid ID displays error message
- [ ] Update account credit limit succeeds with valid data
- [ ] Update account status (Y/N) succeeds
- [ ] Update with invalid data displays validation errors
- [ ] Changes require confirmation before saving
- [ ] Updated data persists and is visible on subsequent views

**ACC-FUNC-003: Credit Card Management**
- [ ] List cards displays paginated results (7 per page)
- [ ] Pagination (Previous/Next) works correctly
- [ ] Filter by Account ID returns only cards for that account
- [ ] View card details displays all required fields
- [ ] Update card name with valid data succeeds
- [ ] Update card expiration date with valid data succeeds
- [ ] Update with invalid data displays validation errors
- [ ] Card number masked in displays (show last 4 digits)
- [ ] Add new card generates unique card number
- [ ] Deactivate card sets status to 'N'


**ACC-FUNC-004: Transaction Management**
- [ ] List transactions displays paginated results (10 per page)
- [ ] Pagination (Previous/Next) works correctly
- [ ] View transaction details displays all required fields
- [ ] Transaction date range search returns correct results
- [ ] Transaction amounts display with correct sign (debit/credit)
- [ ] Transaction timestamps accurate to second

**ACC-FUNC-005: Bill Payment Processing**
- [ ] View current balance displays correct amount
- [ ] Payment requires confirmation (Y/N)
- [ ] Confirmed payment updates account balance
- [ ] Payment transaction created with unique ID
- [ ] Payment timestamp recorded accurately
- [ ] Cannot process payment on zero balance account

**ACC-FUNC-006: Interest Calculation (Batch)**
- [ ] Batch job completes within 4-hour window
- [ ] Interest calculated correctly for all accounts
- [ ] Account balances updated with interest charges
- [ ] Interest transactions created
- [ ] Discount group rates applied correctly
- [ ] Batch job logs success/failure status

**ACC-FUNC-007: Statement Generation (Batch)**
- [ ] Statements generated for all active accounts
- [ ] Statement includes all required sections
- [ ] Transaction list complete and accurate
- [ ] Balances and totals calculated correctly
- [ ] Plain text format generated
- [ ] HTML format generated
- [ ] Statements accessible online after generation

**ACC-FUNC-008: User Administration**
- [ ] List users displays paginated results (10 per page)
- [ ] Add new user with valid data succeeds
- [ ] Add user with duplicate User ID fails
- [ ] Update user information succeeds
- [ ] Delete user requires confirmation
- [ ] Cannot delete currently logged-in user
- [ ] Only admin users can access user administration

### 8.2 User Acceptance Test Scenarios

**UAT-001: End-to-End Account Management**
1. Login as admin user
2. Navigate to account management
3. Search for account by Account ID
4. View account details
5. Update credit limit
6. Confirm changes
7. Verify updated credit limit displayed
8. Logout

**Expected Result:** All steps complete successfully, credit limit updated and persisted

**UAT-002: End-to-End Card Management**
1. Login as regular user
2. Navigate to card list
3. Filter by Account ID
4. Select card for update
5. Update cardholder name
6. Update expiration date
7. Confirm changes
8. Verify updated card details
9. Logout

**Expected Result:** All steps complete successfully, card details updated and persisted

**UAT-003: End-to-End Transaction Viewing**
1. Login as regular user
2. Navigate to transaction list
3. View first page of transactions
4. Navigate to next page
5. Select transaction for detail view
6. View transaction details
7. Return to transaction list
8. Logout

**Expected Result:** All steps complete successfully, transactions displayed accurately


**UAT-004: End-to-End Bill Payment**
1. Login as regular user
2. Navigate to bill payment
3. Enter Account ID
4. View current balance
5. Confirm payment (Y)
6. Verify payment processed message
7. View updated account balance
8. Logout

**Expected Result:** Payment processed successfully, balance reduced by payment amount

**UAT-005: Batch Processing Validation**
1. Verify batch jobs scheduled correctly
2. Monitor batch job execution
3. Verify interest calculation batch completes
4. Verify statement generation batch completes
5. Verify transaction posting batch completes
6. Review batch job logs
7. Verify online data reflects batch updates
8. Reconcile batch totals with online balances

**Expected Result:** All batch jobs complete successfully within window, data consistent

**UAT-006: User Administration**
1. Login as admin user
2. Navigate to user administration
3. Add new user
4. Verify new user in list
5. Update user information
6. Verify updated information
7. Attempt to delete currently logged-in user (should fail)
8. Delete test user
9. Verify user removed from list
10. Logout

**Expected Result:** All user administration functions work correctly

### 8.3 Performance Acceptance Criteria

**ACC-PERF-001: Response Time**
- [ ] Account lookup: < 100ms (95th percentile)
- [ ] Card search: < 150ms (95th percentile)
- [ ] Transaction list: < 200ms (95th percentile)
- [ ] Update operations: < 250ms (95th percentile)

**ACC-PERF-002: Batch Processing**
- [ ] Transaction posting: < 2 hours for 500K transactions
- [ ] Interest calculation: < 1 hour for 500K accounts
- [ ] Statement generation: < 1 hour for 500K accounts
- [ ] All batch jobs: < 4 hours total

**ACC-PERF-003: Concurrent Users**
- [ ] System supports 500 concurrent users
- [ ] Response time degradation < 10% at 500 users
- [ ] No errors or timeouts at 500 concurrent users

**ACC-PERF-004: Database Performance**
- [ ] Query response time < 50ms for indexed lookups
- [ ] Transaction commit time < 10ms
- [ ] Batch insert rate > 10,000 records/second

### 8.4 Security Acceptance Criteria

**ACC-SEC-001: Authentication**
- [ ] Invalid credentials rejected
- [ ] Failed login attempts logged
- [ ] Session timeout after 15 minutes
- [ ] Password complexity enforced
- [ ] Multi-factor authentication for admin users

**ACC-SEC-002: Authorization**
- [ ] Admin users can access all functions
- [ ] Regular users cannot access admin functions
- [ ] Users can only view/update assigned accounts
- [ ] Unauthorized access attempts logged

**ACC-SEC-003: Data Protection**
- [ ] Card numbers masked in UI (last 4 digits only)
- [ ] CVV codes encrypted in database
- [ ] Passwords hashed (not stored in plain text)
- [ ] SSN encrypted in database
- [ ] Data encrypted in transit (TLS 1.2+)
- [ ] Data encrypted at rest (AES-256)

**ACC-SEC-004: Audit Logging**
- [ ] All financial transactions logged
- [ ] User actions logged with timestamp and user ID
- [ ] Failed authentication attempts logged
- [ ] Data access logged
- [ ] Audit logs immutable


---

## 9. TRACEABILITY MATRIX

### 9.1 Functional Requirements to Source Programs

| FR-ID | Functional Requirement | Source Program(s) | Transaction ID | VSAM Files | Priority |
|-------|------------------------|-------------------|----------------|------------|----------|
| FR-AUTH-001 | User Login | COSGN00C | CC00 | USRSEC | MUST HAVE |
| FR-AUTH-002 | Session Management | All CICS programs | All | N/A | MUST HAVE |
| FR-AUTH-003 | User Type Authorization | COSGN00C, COADM01C, COMEN01C | CC00, CA00, CM00 | USRSEC | MUST HAVE |
| FR-ACCT-001 | View Account Details | COACTVWC | CAVW | ACCTDAT, CUSTDAT, CCXREF | MUST HAVE |
| FR-ACCT-002 | Update Account Information | COACTUPC | CAUP | ACCTDAT, CUSTDAT | MUST HAVE |
| FR-ACCT-003 | Account Search | COACTVWC, COACTUPC | CAVW, CAUP | CCXREF, ACCTDAT | MUST HAVE |
| FR-CARD-001 | List Credit Cards | COCRDLIC | CCLI | CARDDAT, CARDAIX | MUST HAVE |
| FR-CARD-002 | View Card Details | COCRDSLC | CCDL | CARDDAT | MUST HAVE |
| FR-CARD-003 | Update Card Information | COCRDUPC | CCUP | CARDDAT | MUST HAVE |
| FR-CARD-004 | Add New Card | COCRDUPC | CCUP | CARDDAT, CCXREF | MUST HAVE |
| FR-CARD-005 | Delete/Deactivate Card | COCRDUPC | CCUP | CARDDAT | MUST HAVE |
| FR-TRAN-001 | List Transactions | COTRN00C | CT00 | TRANSACT | MUST HAVE |
| FR-TRAN-002 | View Transaction Details | COTRN01C | CT01 | TRANSACT | MUST HAVE |
| FR-TRAN-003 | Transaction Date Range Search | COTRN02C | CT02 | TRANSACT | SHOULD HAVE |
| FR-TRAN-004 | Transaction Posting (Batch) | CBTRN01C | Batch | TRANSACT, ACCTDAT, CARDDAT, CCXREF | MUST HAVE |
| FR-BILL-001 | View Current Balance | COBIL00C | CB00 | ACCTDAT | MUST HAVE |
| FR-BILL-002 | Process Bill Payment | COBIL00C | CB00 | ACCTDAT, TRANSACT | MUST HAVE |
| FR-INT-001 | Calculate Monthly Interest | CBACT04C | Batch | TCATBAL, ACCTDAT, DISCGRP | MUST HAVE |
| FR-INT-002 | Interest Rate Management | CBACT04C | Batch | DISCGRP | MUST HAVE |
| FR-STMT-001 | Generate Account Statements | CBSTM03A, CBSTM03B | Batch | ACCTDAT, CUSTDAT, TRANSACT | MUST HAVE |
| FR-STMT-002 | Statement Distribution | CBSTM03A, CBSTM03B | Batch | N/A | SHOULD HAVE |
| FR-RPT-001 | Daily Transaction Report | CBTRN02C | Batch | TRANSACT | MUST HAVE |
| FR-RPT-002 | Transaction Category Report | CBTRN03C | Batch | TRANSACT, TCATBAL | SHOULD HAVE |
| FR-USER-001 | List Users | COUSR00C | CU00 | USRSEC | MUST HAVE |
| FR-USER-002 | Add New User | COUSR01C | CU01 | USRSEC | MUST HAVE |
| FR-USER-003 | Update User | COUSR02C | CU02 | USRSEC | MUST HAVE |
| FR-USER-004 | Delete User | COUSR03C | CU03 | USRSEC | MUST HAVE |

### 9.2 COBOL Programs to Business Functions

| Program Name | Type | Transaction ID | Business Function | Key Files Accessed |
|--------------|------|----------------|-------------------|-------------------|
| COSGN00C | Online | CC00 | User Authentication | USRSEC |
| COADM01C | Online | CA00 | Admin Menu | N/A |
| COMEN01C | Online | CM00 | Main Menu | N/A |
| COACTVWC | Online | CAVW | View Account | ACCTDAT, CUSTDAT, CCXREF |
| COACTUPC | Online | CAUP | Update Account | ACCTDAT, CUSTDAT |
| COCRDLIC | Online | CCLI | List Cards | CARDDAT, CARDAIX |
| COCRDSLC | Online | CCDL | View Card Details | CARDDAT |
| COCRDUPC | Online | CCUP | Update Card | CARDDAT |
| COTRN00C | Online | CT00 | List Transactions | TRANSACT |
| COTRN01C | Online | CT01 | View Transaction Details | TRANSACT |
| COTRN02C | Online | CT02 | Transaction Date Search | TRANSACT |
| COBIL00C | Online | CB00 | Bill Payment | ACCTDAT, TRANSACT |
| COUSR00C | Online | CU00 | List Users | USRSEC |
| COUSR01C | Online | CU01 | Add User | USRSEC |
| COUSR02C | Online | CU02 | Update User | USRSEC |
| COUSR03C | Online | CU03 | Delete User | USRSEC |
| CBTRN01C | Batch | N/A | Post Daily Transactions | TRANSACT, ACCTDAT, CARDDAT, CCXREF |
| CBACT04C | Batch | N/A | Calculate Interest | TCATBAL, ACCTDAT, DISCGRP, TRANSACT |
| CBSTM03A | Batch | N/A | Generate Statements (Text) | ACCTDAT, CUSTDAT, TRANSACT |
| CBSTM03B | Batch | N/A | Generate Statements (HTML) | ACCTDAT, CUSTDAT, TRANSACT |
| CBTRN02C | Batch | N/A | Daily Transaction Report | TRANSACT |
| CBTRN03C | Batch | N/A | Transaction Category Report | TRANSACT, TCATBAL |


### 9.3 BMS Maps to UI Screens

| BMS Map | Program | Transaction | UI Screen Name | Purpose |
|---------|---------|-------------|----------------|---------|
| COSGN00 | COSGN00C | CC00 | Login Screen | User authentication |
| COADM01 | COADM01C | CA00 | Admin Menu | Administrator main menu |
| COMEN01 | COMEN01C | CM00 | Main Menu | Regular user main menu |
| COACTVW | COACTVWC | CAVW | Account View | Display account details |
| COACTUP | COACTUPC | CAUP | Account Update | Modify account information |
| COCRDLI | COCRDLIC | CCLI | Card List | Display paginated card list |
| COCRDSL | COCRDSLC | CCDL | Card Details | Display card details |
| COCRDUP | COCRDUPC | CCUP | Card Update | Modify card information |
| COTRN00 | COTRN00C | CT00 | Transaction List | Display paginated transactions |
| COTRN01 | COTRN01C | CT01 | Transaction Details | Display transaction details |
| COTRN02 | COTRN02C | CT02 | Transaction Search | Search transactions by date |
| COBIL00 | COBIL00C | CB00 | Bill Payment | Process account payment |
| COUSR00 | COUSR00C | CU00 | User List | Display paginated user list |
| COUSR01 | COUSR01C | CU01 | Add User | Create new user |
| COUSR02 | COUSR02C | CU02 | Update User | Modify user information |
| COUSR03 | COUSR03C | CU03 | Delete User | Remove user account |
| CORPT00 | CORPT00C | CR00 | Report Menu | Report selection menu |

### 9.4 JCL Jobs to Batch Processes

| JCL Job | Program(s) | Schedule | Purpose | Dependencies |
|---------|-----------|----------|---------|--------------|
| POSTTRAN | CBTRN01C | Daily 2:00 AM | Post daily transactions | Daily transaction file |
| INTCALC | CBACT04C | Monthly last day 3:00 AM | Calculate interest | POSTTRAN complete |
| CREASTMT | CBSTM03A, CBSTM03B | Monthly 1st day 4:00 AM | Generate statements | INTCALC complete |
| TRANREPT | CBTRN02C, CBTRN03C | Daily 5:00 AM | Transaction reports | POSTTRAN complete |
| DALYREJS | CBTRN01C | Daily 2:30 AM | Process rejected transactions | POSTTRAN complete |

---

## APPENDIX A: GLOSSARY

**CICS:** Customer Information Control System - IBM transaction processing system  
**VSAM:** Virtual Storage Access Method - IBM file storage system  
**BMS:** Basic Mapping Support - CICS screen definition system  
**JCL:** Job Control Language - Mainframe batch job scripting  
**KSDS:** Key-Sequenced Data Set - VSAM indexed file  
**AIX:** Alternate Index - VSAM secondary index  
**COMP-3:** Packed decimal format - COBOL numeric storage  
**EBCDIC:** Extended Binary Coded Decimal Interchange Code - Mainframe character encoding  
**PF Key:** Program Function Key - Mainframe keyboard function keys  
**COMMAREA:** Communication Area - CICS inter-program data passing  
**MIPS:** Million Instructions Per Second - Mainframe processing capacity metric  
**ECS:** Elastic Container Service - AWS container orchestration  
**Aurora:** Amazon Aurora - AWS managed relational database  
**PCI-DSS:** Payment Card Industry Data Security Standard  
**FICO:** Fair Isaac Corporation credit score  
**CVV:** Card Verification Value - 3-digit security code  
**EFT:** Electronic Funds Transfer  
**KYC:** Know Your Customer - Identity verification process  
**GLBA:** Gramm-Leach-Bliley Act - Financial privacy law  
**SOX:** Sarbanes-Oxley Act - Financial reporting law  
**RPO:** Recovery Point Objective - Maximum acceptable data loss  
**RTO:** Recovery Time Objective - Maximum acceptable downtime  
**RBAC:** Role-Based Access Control  
**JWT:** JSON Web Token - Authentication token format  
**TLS:** Transport Layer Security - Encryption protocol  
**AES:** Advanced Encryption Standard  

---

## APPENDIX B: DOCUMENT REVISION HISTORY

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2026-02-25 | Business Analyst | Initial document creation |

---

**END OF DOCUMENT**

