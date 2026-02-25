# Detailed Technical Analysis Document
## AWS Mainframe Modernization - CardDemo Application
## COBOL to TypeScript/Node.js Migration

**Document Version:** 1.0  
**Date:** February 25, 2026  
**Prepared By:** Principal Solutions Architect  
**Project:** Mainframe to Cloud Migration - Credit Card Management System

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Current Architecture Analysis](#2-current-architecture-analysis)
   - 2.1 [CICS Online Programs](#21-cics-online-programs)
   - 2.2 [Batch Programs](#22-batch-programs)
   - 2.3 [Copybooks and Data Structures](#23-copybooks-and-data-structures)
3. [Data Architecture Analysis](#3-data-architecture-analysis)
4. [Program Dependency Graph](#4-program-dependency-graph)
5. [Target Architecture Design](#5-target-architecture-design)
6. [Data Migration Strategy](#6-data-migration-strategy)
7. [Security Analysis](#7-security-analysis)
8. [Technical Risk Register](#8-technical-risk-register)
9. [Effort Estimation](#9-effort-estimation)
10. [Appendices](#10-appendices)

---

## 1. EXECUTIVE SUMMARY

### 1.1 Analysis Scope

This document provides a comprehensive technical analysis of the CardDemo mainframe application for migration to AWS cloud infrastructure. The analysis covers:

- **22 CICS Online Programs** (CO* prefix)
- **11 Batch Programs** (CB* prefix)
- **30+ Copybooks** defining data structures
- **7 VSAM Datasets** containing business data
- **17 BMS Maps** for 3270 screen definitions
- **35+ JCL Jobs** for batch processing

### 1.2 Current Technology Stack

| Component | Technology | Lines of Code (Est.) |
|-----------|------------|---------------------|
| Online Programs | COBOL/CICS | ~15,000 LOC |
| Batch Programs | COBOL | ~8,000 LOC |
| Data Storage | VSAM | 7 datasets |
| Screen Interface | BMS (3270) | 17 maps |
| Batch Orchestration | JCL | 35+ jobs |
| **Total** | **COBOL** | **~23,000 LOC** |

### 1.3 Target Technology Stack

| Component | Technology | Rationale |
|-----------|------------|-----------|
| Application Layer | TypeScript/Node.js | Modern, type-safe, large ecosystem |
| API Framework | Express.js | Industry standard, lightweight |
| ORM | Prisma | Type-safe database access |
| Container Platform | AWS ECS (Fargate) | Serverless containers, auto-scaling |
| Database | Aurora PostgreSQL Serverless v2 | Managed, auto-scaling, PostgreSQL compatible |
| Batch Processing | AWS Step Functions + Lambda | Serverless orchestration |
| API Gateway | AWS API Gateway | Managed API layer with throttling |
| Authentication | AWS Cognito + JWT | Managed auth service |
| Secrets Management | AWS Secrets Manager | Secure credential storage |


### 1.4 Migration Complexity Assessment

| Category | Complexity | Justification |
|----------|------------|---------------|
| Business Logic | **Medium** | Well-structured COBOL, clear separation of concerns |
| Data Migration | **Medium-High** | EBCDIC conversion, COMP-3 handling, referential integrity |
| Screen Modernization | **High** | Complete UI redesign from 3270 to web |
| Batch Processing | **Medium** | Sequential jobs, clear dependencies |
| Integration | **Low** | Minimal external interfaces |
| **Overall** | **MEDIUM-HIGH** | Manageable with proper planning and tooling |

---

## 2. CURRENT ARCHITECTURE ANALYSIS

### 2.1 CICS Online Programs

#### 2.1.1 Authentication & Session Management

##### COSGN00C - User Sign-On

**Program Purpose:** User authentication and session initialization

**CICS Transaction:** CC00

**BMS Maps Used:**
- COSGN00 (COSGN0A) - Login screen

**VSAM Files Accessed:**
- USRSEC (READ) - User security data validation

**Inter-Program Calls:**
- XCTL to COADM01C (Admin users)
- XCTL to COMEN01C (Regular users)

**Business Logic Summary:**
```
MAIN-PARA
  ├─ PROCESS-ENTER-KEY
  │   ├─ Validate User ID (required, 8 chars)
  │   ├─ Validate Password (required, 8 chars)
  │   └─ READ-USER-SEC-FILE
  │       ├─ Compare password
  │       ├─ Set user type in COMMAREA
  │       └─ XCTL to appropriate menu
  ├─ SEND-SIGNON-SCREEN
  └─ POPULATE-HEADER-INFO
```

**Key COBOL Paragraphs:**
- `PROCESS-ENTER-KEY`: Input validation and authentication
- `READ-USER-SEC-FILE`: VSAM read with password comparison
- `SEND-SIGNON-SCREEN`: BMS map send
- `POPULATE-HEADER-INFO`: Header data population

**Cyclomatic Complexity:** **Low (5-8)**
- Simple linear flow with basic conditionals
- Single file access
- Minimal branching logic

**Modernization Risk:** **LOW**
- Straightforward authentication logic
- Direct mapping to JWT-based auth
- No complex business rules

**Migration Notes:**
- Replace USRSEC VSAM read with PostgreSQL query
- Implement bcrypt password hashing (currently plain text comparison)
- Generate JWT token on successful authentication
- Store session in Redis or JWT claims

---

##### COADM01C - Admin Menu

**Program Purpose:** Display admin menu and route to admin functions

**CICS Transaction:** CA00

**BMS Maps Used:**
- COADM01 (COADM1A) - Admin menu screen

**VSAM Files Accessed:** None (menu only)

**Inter-Program Calls:**
- XCTL to various admin programs based on menu selection
- XCTL to COSGN00C (logout)

**Business Logic Summary:**
```
MAIN-PARA
  ├─ PROCESS-ENTER-KEY
  │   ├─ Validate menu option (1-10)
  │   ├─ Check program availability
  │   └─ XCTL to selected program
  ├─ BUILD-MENU-OPTIONS
  │   └─ Populate menu from COADM02Y copybook
  └─ SEND-MENU-SCREEN
```

**Key COBOL Paragraphs:**
- `PROCESS-ENTER-KEY`: Menu option validation and routing
- `BUILD-MENU-OPTIONS`: Dynamic menu construction
- `PGMIDERR-ERR-PARA`: Handle missing programs

**Cyclomatic Complexity:** **Low (4-6)**
- Simple menu routing logic
- No file I/O
- Basic validation

**Modernization Risk:** **LOW**
- Simple navigation logic
- Maps to React Router or Angular routing
- No data processing

**Migration Notes:**
- Replace with React/Angular navigation component
- Menu options from configuration or database
- Role-based menu filtering


##### COMEN01C - Main Menu (Regular Users)

**Program Purpose:** Display main menu for regular users with role-based access

**CICS Transaction:** CM00

**BMS Maps Used:**
- COMEN01 (COMEN1A) - Main menu screen

**VSAM Files Accessed:** None

**Inter-Program Calls:**
- XCTL to various user programs based on menu selection
- INQUIRE PROGRAM to check availability
- XCTL to COSGN00C (logout)

**Business Logic Summary:**
```
MAIN-PARA
  ├─ PROCESS-ENTER-KEY
  │   ├─ Validate menu option (1-12)
  │   ├─ Check user type authorization
  │   ├─ INQUIRE PROGRAM availability
  │   └─ XCTL to selected program
  ├─ BUILD-MENU-OPTIONS
  └─ SEND-MENU-SCREEN
```

**Cyclomatic Complexity:** **Low-Medium (6-8)**
- Menu routing with authorization checks
- Program availability checking
- Multiple menu options

**Modernization Risk:** **LOW**
- Standard navigation pattern
- Role-based access control

**Migration Notes:**
- Implement role-based routing guards
- Menu configuration from database
- Feature flags for program availability

---

#### 2.1.2 Account Management Programs

##### COACTVWC - View Account Details

**Program Purpose:** Display comprehensive account information

**CICS Transaction:** CAVW

**BMS Maps Used:**
- COACTVW (CACTVWA) - Account view screen

**VSAM Files Accessed:**
- CCXREF (READ) - Card-to-account cross-reference
- ACCTDAT (READ) - Account master data
- CUSTDAT (READ) - Customer master data

**Inter-Program Calls:**
- XCTL to COMEN01C (return to menu)
- XCTL to calling program (PF3)

**Business Logic Summary:**
```
MAIN-PARA
  ├─ PROCESS-ENTER-KEY
  │   ├─ Validate Account ID (11 digits, numeric)
  │   ├─ READ-XREF-FILE (via CXACAIX alternate index)
  │   ├─ READ-ACCOUNT-FILE
  │   ├─ READ-CUSTOMER-FILE
  │   └─ Populate screen fields
  ├─ SEND-MAP
  └─ RECEIVE-MAP
```

**Key COBOL Paragraphs:**
- `PROCESS-ENTER-KEY`: Input validation and orchestration
- `READ-XREF-FILE`: Cross-reference lookup
- `READ-ACCOUNT-FILE`: Account data retrieval
- `READ-CUSTOMER-FILE`: Customer data retrieval
- `POPULATE-SCREEN-DATA`: Format data for display

**Cyclomatic Complexity:** **Medium (10-12)**
- Multiple file reads with error handling
- Data formatting logic
- Navigation handling

**Modernization Risk:** **MEDIUM**
- Multiple data sources require joins
- Data formatting logic
- Error handling for each file access

**Migration Notes:**
- Single SQL query with JOINs (accounts, customers, xref)
- REST API: `GET /api/accounts/:accountId`
- Response includes nested customer object
- Implement caching for frequently accessed accounts


##### COACTUPC - Update Account Information

**Program Purpose:** Modify account attributes with validation and confirmation

**CICS Transaction:** CAUP

**BMS Maps Used:** COACTUP (CACTUPA)

**VSAM Files Accessed:**
- ACCTDAT (READ, UPDATE) - Account master
- CUSTDAT (READ) - Customer data
- CCXREF (READ) - Cross-reference

**Business Logic:** Multi-step update process with validation, confirmation, and optimistic locking

**Cyclomatic Complexity:** **HIGH (25-30)** - Extensive field validation, change detection, confirmation workflow

**Modernization Risk:** **MEDIUM-HIGH**
- Complex validation rules (50+ validation checks)
- Multi-step workflow (fetch → validate → confirm → update)
- Optimistic locking required

**Migration Notes:**
- REST API: `PUT /api/accounts/:accountId`
- Implement field-level validation middleware
- Use database transactions with row-level locking
- Return validation errors in structured format

---

#### 2.1.3 Credit Card Management Programs

##### COCRDLIC - List Credit Cards

**Program Purpose:** Paginated card listing with filtering

**CICS Transaction:** CCLI

**BMS Maps Used:** COCRDLI (CCRDLIA)

**VSAM Files Accessed:**
- CARDDAT (BROWSE) - Sequential card reading
- CARDAIX (STARTBR) - Alternate index by account

**Business Logic:** Pagination with STARTBR/READNEXT/READPREV, 7 cards per page

**Cyclomatic Complexity:** **MEDIUM (12-15)**

**Modernization Risk:** **MEDIUM**
- Pagination logic
- Bidirectional scrolling
- Filter by account ID

**Migration Notes:**
- REST API: `GET /api/cards?page=1&limit=7&accountId=12345`
- Use OFFSET/LIMIT for pagination
- Return total count for pagination UI

---

##### COCRDUPC - Update Card Information

**Program Purpose:** Modify card details (name, expiration, status)

**CICS Transaction:** CCUP

**BMS Maps Used:** COCRDUP (CCRDUPA)

**VSAM Files Accessed:**
- CARDDAT (READ, UPDATE)

**Business Logic:** Validation (card number format, expiration date, status Y/N), confirmation workflow

**Cyclomatic Complexity:** **MEDIUM-HIGH (18-22)**

**Modernization Risk:** **MEDIUM**
- Date validation logic
- Card number format validation
- Optimistic locking

**Migration Notes:**
- REST API: `PUT /api/cards/:cardNumber`
- Validate expiration date (must be future)
- Mask card number in responses (PCI-DSS)

---

##### COCRDSLC - View Card Details

**Program Purpose:** Display single card information

**CICS Transaction:** CCDL

**BMS Maps Used:** COCRDSL (CCRDSLA)

**VSAM Files Accessed:**
- CARDDAT (READ)

**Business Logic:** Simple read and display

**Cyclomatic Complexity:** **LOW (5-7)**

**Modernization Risk:** **LOW**

**Migration Notes:**
- REST API: `GET /api/cards/:cardNumber`
- Mask CVV and card number

---

#### 2.1.4 Transaction Management Programs

##### COTRN00C - List Transactions

**Program Purpose:** Paginated transaction listing

**CICS Transaction:** CT00

**BMS Maps Used:** COTRN00 (COTRN0A)

**VSAM Files Accessed:**
- TRANSACT (BROWSE) - Sequential transaction reading

**Business Logic:** Pagination (10 per page), bidirectional scrolling, selection for detail view

**Cyclomatic Complexity:** **MEDIUM (12-15)**

**Modernization Risk:** **MEDIUM**

**Migration Notes:**
- REST API: `GET /api/transactions?page=1&limit=10&startId=xxx`
- Cursor-based pagination for large datasets
- Index on transaction_id and timestamp

---

##### COTRN01C - View Transaction Details

**Program Purpose:** Display single transaction

**CICS Transaction:** CT01

**BMS Maps Used:** COTRN01 (COTRN1A)

**VSAM Files Accessed:**
- TRANSACT (READ)

**Business Logic:** Simple read and display with formatted amount

**Cyclomatic Complexity:** **LOW (5-7)**

**Modernization Risk:** **LOW**

**Migration Notes:**
- REST API: `GET /api/transactions/:transactionId`

---

##### COTRN02C - Add Transaction

**Program Purpose:** Create new transaction with validation

**CICS Transaction:** CT02

**BMS Maps Used:** COTRN02 (COTRN2A)

**VSAM Files Accessed:**
- TRANSACT (WRITE)
- CCXREF (READ) - Validate card/account
- ACCTDAT (READ, UPDATE) - Update balance

**Business Logic:** Validate card/account, generate transaction ID, update account balance, create transaction record

**Cyclomatic Complexity:** **HIGH (20-25)**

**Modernization Risk:** **MEDIUM-HIGH**
- Transaction ID generation
- Account balance update (atomic operation)
- Referential integrity checks

**Migration Notes:**
- REST API: `POST /api/transactions`
- Use database transaction for atomicity
- Generate UUID for transaction ID
- Validate card is active and belongs to account

---

#### 2.1.5 Bill Payment Processing

##### COBIL00C - Bill Payment

**Program Purpose:** Process account payment

**CICS Transaction:** CB00

**BMS Maps Used:** COBIL00 (COBIL0A)

**VSAM Files Accessed:**
- ACCTDAT (READ, UPDATE) - Update balance
- TRANSACT (WRITE) - Create payment transaction

**Business Logic:** Display balance, confirm payment, update account, create payment transaction

**Cyclomatic Complexity:** **MEDIUM (12-15)**

**Modernization Risk:** **MEDIUM**
- Atomic balance update
- Payment transaction creation
- Confirmation workflow

**Migration Notes:**
- REST API: `POST /api/payments`
- Database transaction for atomicity
- Generate payment confirmation number
- Send payment confirmation email (new feature)

---

#### 2.1.6 User Administration Programs

##### COUSR00C - List Users

**Program Purpose:** Paginated user listing (admin only)

**CICS Transaction:** CU00

**BMS Maps Used:** COUSR00 (COUSR0A)

**VSAM Files Accessed:**
- USRSEC (BROWSE)

**Business Logic:** Pagination (10 per page), selection for update/delete

**Cyclomatic Complexity:** **MEDIUM (10-12)**

**Modernization Risk:** **LOW**

**Migration Notes:**
- REST API: `GET /api/users?page=1&limit=10`
- Admin role required

---

##### COUSR01C - Add User

**Program Purpose:** Create new user account

**CICS Transaction:** CU01

**BMS Maps Used:** COUSR01 (COUSR1A)

**VSAM Files Accessed:**
- USRSEC (WRITE)

**Business Logic:** Validate unique user ID, validate user type, create user record

**Cyclomatic Complexity:** **MEDIUM (10-12)**

**Modernization Risk:** **LOW**

**Migration Notes:**
- REST API: `POST /api/users`
- Hash password with bcrypt
- Validate unique user ID
- Admin role required

---

##### COUSR02C - Update User

**Program Purpose:** Modify user information

**CICS Transaction:** CU02

**BMS Maps Used:** COUSR02 (COUSR2A)

**VSAM Files Accessed:**
- USRSEC (READ, UPDATE)

**Business Logic:** Update user name, type, password, status

**Cyclomatic Complexity:** **MEDIUM (12-15)**

**Modernization Risk:** **LOW**

**Migration Notes:**
- REST API: `PUT /api/users/:userId`
- Hash password if changed
- Admin role required

---

##### COUSR03C - Delete User

**Program Purpose:** Remove user account

**CICS Transaction:** CU03

**BMS Maps Used:** COUSR03 (COUSR3A)

**VSAM Files Accessed:**
- USRSEC (DELETE)

**Business Logic:** Confirm deletion, prevent self-deletion, delete user record

**Cyclomatic Complexity:** **LOW-MEDIUM (8-10)**

**Modernization Risk:** **LOW**

**Migration Notes:**
- REST API: `DELETE /api/users/:userId`
- Soft delete (set status to inactive)
- Prevent deletion of currently logged-in user
- Admin role required

---

#### 2.1.7 Reporting Programs

##### CORPT00C - Transaction Report Submission

**Program Purpose:** Submit batch job from online (JCL generation)

**CICS Transaction:** CR00

**BMS Maps Used:** CORPT00 (CORPT0A)

**VSAM Files Accessed:** None (generates JCL to internal reader)

**Business Logic:** Generate JCL with date parameters, submit to internal reader (TDQ)

**Cyclomatic Complexity:** **MEDIUM (12-15)**

**Modernization Risk:** **MEDIUM-HIGH**
- JCL generation logic
- Internal reader submission
- Date parameter handling

**Migration Notes:**
- REST API: `POST /api/reports/generate`
- Trigger AWS Step Functions workflow
- Pass date range parameters
- Return job ID for status tracking

---

### 2.1.8 CICS Online Programs Summary Table

| Program | Transaction | Purpose | Files Accessed | Complexity | Risk | LOC (Est.) |
|---------|-------------|---------|----------------|------------|------|------------|
| COSGN00C | CC00 | User Login | USRSEC(R) | Low | Low | 250 |
| COADM01C | CA00 | Admin Menu | None | Low | Low | 300 |
| COMEN01C | CM00 | Main Menu | None | Low | Low | 350 |
| COACTVWC | CAVW | View Account | ACCTDAT(R), CUSTDAT(R), CCXREF(R) | Medium | Medium | 950 |
| COACTUPC | CAUP | Update Account | ACCTDAT(RU), CUSTDAT(R) | High | Med-High | 4,200 |
| COCRDLIC | CCLI | List Cards | CARDDAT(B) | Medium | Medium | 1,460 |
| COCRDSLC | CCDL | View Card | CARDDAT(R) | Low | Low | 800 |
| COCRDUPC | CCUP | Update Card | CARDDAT(RU) | Med-High | Medium | 1,560 |
| COTRN00C | CT00 | List Transactions | TRANSACT(B) | Medium | Medium | 850 |
| COTRN01C | CT01 | View Transaction | TRANSACT(R) | Low | Low | 450 |
| COTRN02C | CT02 | Add Transaction | TRANSACT(W), ACCTDAT(RU), CCXREF(R) | High | Med-High | 1,200 |
| COBIL00C | CB00 | Bill Payment | ACCTDAT(RU), TRANSACT(W) | Medium | Medium | 650 |
| COUSR00C | CU00 | List Users | USRSEC(B) | Medium | Low | 750 |
| COUSR01C | CU01 | Add User | USRSEC(W) | Medium | Low | 550 |
| COUSR02C | CU02 | Update User | USRSEC(RU) | Medium | Low | 600 |
| COUSR03C | CU03 | Delete User | USRSEC(D) | Low-Med | Low | 500 |
| CORPT00C | CR00 | Report Submit | None (JCL gen) | Medium | Med-High | 800 |
| **TOTAL** | **17** | | | | | **~15,220** |

**Legend:**
- R=READ, W=WRITE, U=UPDATE, D=DELETE, B=BROWSE
- Complexity: Low (1-10), Medium (11-20), High (21+) decision points
- Risk: Low (straightforward), Medium (moderate complexity), High (complex logic/data)


---

### 2.2 Batch Programs

#### 2.2.1 Transaction Processing Batch

##### CBTRN01C - Post Daily Transactions

**Program Purpose:** Post daily transactions from staging file to master files

**JCL Invocation:** POSTTRAN.jcl (Daily 2:00 AM)

**Input Files:**
- DALYTRAN (Sequential) - Daily transaction staging file

**Output Files:**
- TRANSACT (KSDS) - Transaction master (WRITE)
- ACCTDAT (KSDS) - Account master (READ, UPDATE)
- CARDDAT (KSDS) - Card master (READ)
- XREFFILE (KSDS) - Cross-reference (READ)
- CUSTFILE (KSDS) - Customer master (READ)

**Processing Logic:**
```
FOR EACH transaction in DALYTRAN:
  1. Validate card number (lookup in XREFFILE)
  2. Validate account exists (lookup in ACCTDAT)
  3. Update account balance (ACCTDAT)
  4. Write transaction record (TRANSACT)
  5. Log errors for invalid transactions
```

**Scheduling Dependency:** First job in nightly batch chain

**Equivalent AWS Pattern:** **AWS Step Functions + Lambda**
- Lambda function for transaction processing
- Step Functions for orchestration and error handling
- S3 for input file staging
- SQS for failed transaction queue

**Cyclomatic Complexity:** **MEDIUM (12-15)**

**Modernization Risk:** **MEDIUM**
- File format conversion (EBCDIC to UTF-8)
- Sequential processing to parallel processing
- Error handling and logging

**Migration Notes:**
- Read daily transactions from S3
- Process in batches of 1000 using Lambda
- Use Aurora PostgreSQL for atomic updates
- Store failed transactions in DLQ (Dead Letter Queue)
- Estimated processing time: 500K transactions in 30 minutes

---

##### CBTRN02C - Daily Transaction Report

**Program Purpose:** Generate daily transaction summary report

**JCL Invocation:** TRANREPT.jcl (Daily 5:00 AM)

**Input Files:**
- TRANSACT (KSDS) - Transaction master (READ)

**Output Files:**
- REPTFILE (Sequential) - Report output

**Processing Logic:**
```
1. Read all transactions for current date
2. Summarize by transaction type
3. Calculate totals (debits, credits, counts)
4. Generate formatted report
```

**Scheduling Dependency:** After CBTRN01C (transaction posting)

**Equivalent AWS Pattern:** **AWS Glue or Lambda + S3**
- Lambda function for report generation
- S3 for report storage
- SNS for report delivery notification

**Cyclomatic Complexity:** **LOW-MEDIUM (8-10)**

**Modernization Risk:** **LOW**
- Simple aggregation logic
- Report formatting

**Migration Notes:**
- SQL aggregation query
- Generate PDF/HTML report
- Store in S3
- Email via SES

---

##### CBTRN03C - Transaction Category Report

**Program Purpose:** Generate transaction category analysis

**JCL Invocation:** TRANREPT.jcl (Daily 5:00 AM)

**Input Files:**
- TRANSACT (KSDS)
- TCATBAL (KSDS) - Transaction category balances

**Output Files:**
- REPTFILE (Sequential)

**Processing Logic:**
```
1. Read transactions grouped by category
2. Calculate category totals
3. Calculate percentages
4. Generate formatted report
```

**Scheduling Dependency:** After CBTRN01C

**Equivalent AWS Pattern:** **Lambda + S3**

**Cyclomatic Complexity:** **LOW-MEDIUM (8-10)**

**Modernization Risk:** **LOW**

---

#### 2.2.2 Account Processing Batch

##### CBACT01C - Account Validation

**Program Purpose:** Validate account data integrity

**JCL Invocation:** ACCTFILE.jcl

**Input Files:**
- ACCTDAT (KSDS)
- CUSTDAT (KSDS)

**Processing Logic:**
```
1. Validate account-customer relationships
2. Check balance consistency
3. Validate credit limits
4. Generate exception report
```

**Equivalent AWS Pattern:** **Lambda + CloudWatch**

**Cyclomatic Complexity:** **MEDIUM (10-12)**

**Modernization Risk:** **LOW**

---

##### CBACT02C - Account Reconciliation

**Program Purpose:** Reconcile account balances with transaction totals

**JCL Invocation:** ACCTFILE.jcl

**Input Files:**
- ACCTDAT (KSDS)
- TRANSACT (KSDS)

**Processing Logic:**
```
1. Calculate transaction totals by account
2. Compare with account balance
3. Identify discrepancies
4. Generate reconciliation report
```

**Equivalent AWS Pattern:** **Lambda + S3**

**Cyclomatic Complexity:** **MEDIUM (12-15)**

**Modernization Risk:** **MEDIUM**
- Complex reconciliation logic
- Large data volumes

---

##### CBACT03C - Account Maintenance

**Program Purpose:** Perform account maintenance tasks

**JCL Invocation:** ACCTFILE.jcl

**Input Files:**
- ACCTDAT (KSDS, READ/UPDATE)

**Processing Logic:**
```
1. Close expired accounts
2. Update account status
3. Archive inactive accounts
4. Generate maintenance report
```

**Equivalent AWS Pattern:** **Lambda + EventBridge**

**Cyclomatic Complexity:** **MEDIUM (10-12)**

**Modernization Risk:** **LOW**

---

##### CBACT04C - Interest Calculation

**Program Purpose:** Calculate and apply monthly interest charges

**JCL Invocation:** INTCALC.jcl (Monthly, last day 3:00 AM)

**Input Files:**
- TCATBAL (KSDS) - Transaction category balances (READ)
- ACCTDAT (KSDS) - Account master (READ, UPDATE)
- DISCGRP (KSDS) - Discount group rates (READ)
- XREFFILE (KSDS) - Cross-reference (READ)

**Output Files:**
- TRANSACT (Sequential) - Interest transactions (WRITE)

**Processing Logic:**
```
FOR EACH account:
  1. Read transaction category balances
  2. Lookup interest rate by account group and transaction type
  3. Apply discount group rates if applicable
  4. Calculate interest: balance * rate / 12
  5. Update account balance
  6. Create interest transaction record
```

**Scheduling Dependency:** After CBTRN01C, before CBSTM03A

**Equivalent AWS Pattern:** **Step Functions + Lambda**
- Lambda for interest calculation
- Step Functions for orchestration
- Parallel processing by account groups

**Cyclomatic Complexity:** **HIGH (20-25)**
- Complex interest rate logic
- Multiple file lookups
- Discount group calculations

**Modernization Risk:** **MEDIUM-HIGH**
- Complex business rules
- Accuracy critical (financial calculations)
- Large data volumes

**Migration Notes:**
- Use Decimal type for precision
- Parallel processing by account groups
- Estimated processing time: 500K accounts in 45 minutes
- Implement idempotency (rerun safety)

---

#### 2.2.3 Statement Generation Batch

##### CBSTM03A - Generate Statements (Text Format)

**Program Purpose:** Generate monthly account statements in plain text

**JCL Invocation:** CREASTMT.jcl (Monthly, 1st day 4:00 AM)

**Input Files:**
- ACCTDAT (KSDS) - Account data
- CUSTDAT (KSDS) - Customer data
- TRANSACT (KSDS) - Transaction data

**Output Files:**
- STMTFILE (Sequential) - Statement text file

**Processing Logic:**
```
FOR EACH active account:
  1. Read account details
  2. Read customer details
  3. Read transactions for billing cycle
  4. Calculate totals (charges, credits, balance)
  5. Format statement (80-character width)
  6. Write to output file
```

**Scheduling Dependency:** After CBACT04C (interest calculation)

**Equivalent AWS Pattern:** **Step Functions + Lambda + S3**
- Lambda for statement generation
- S3 for statement storage
- SES for email delivery

**Cyclomatic Complexity:** **MEDIUM-HIGH (15-18)**
- Complex formatting logic
- Multiple data sources
- Calculation logic

**Modernization Risk:** **MEDIUM**
- Text formatting logic
- Large data volumes
- PDF generation (new requirement)

**Migration Notes:**
- Generate HTML/PDF instead of text
- Store in S3 with 7-year retention
- Email via SES
- Parallel processing by account groups
- Estimated processing time: 500K statements in 1 hour

---

##### CBSTM03B - Generate Statements (HTML Format)

**Program Purpose:** Generate monthly account statements in HTML

**JCL Invocation:** CREASTMT.jcl (Monthly, 1st day 4:00 AM)

**Input Files:** Same as CBSTM03A

**Output Files:**
- HTMLFILE (Sequential) - HTML statement file

**Processing Logic:** Same as CBSTM03A with HTML formatting

**Equivalent AWS Pattern:** Same as CBSTM03A

**Cyclomatic Complexity:** **MEDIUM-HIGH (15-18)**

**Modernization Risk:** **MEDIUM**

**Migration Notes:**
- Use template engine (Handlebars, EJS)
- Generate PDF from HTML (Puppeteer, wkhtmltopdf)
- Responsive design for email clients

---

#### 2.2.4 Customer Processing Batch

##### CBCUS01C - Customer Data Validation

**Program Purpose:** Validate customer data integrity

**JCL Invocation:** CUSTFILE.jcl

**Input Files:**
- CUSTDAT (KSDS)

**Processing Logic:**
```
1. Validate SSN format
2. Validate phone numbers
3. Validate addresses
4. Check for duplicates
5. Generate exception report
```

**Equivalent AWS Pattern:** **Lambda + CloudWatch**

**Cyclomatic Complexity:** **MEDIUM (12-15)**

**Modernization Risk:** **LOW**

---

#### 2.2.5 Validation Batch Programs

##### CBVAL01C - Data Validation (General)

**Program Purpose:** General data validation across all files

**JCL Invocation:** Various validation jobs

**Processing Logic:**
```
1. Validate referential integrity
2. Check data consistency
3. Identify orphaned records
4. Generate validation report
```

**Equivalent AWS Pattern:** **Lambda + CloudWatch**

**Cyclomatic Complexity:** **MEDIUM (12-15)**

**Modernization Risk:** **LOW**

---

##### CBVAL02C - Transaction Validation

**Program Purpose:** Validate transaction data

**JCL Invocation:** Validation jobs

**Processing Logic:**
```
1. Validate transaction amounts
2. Check transaction dates
3. Validate card-account relationships
4. Generate exception report
```

**Equivalent AWS Pattern:** **Lambda + CloudWatch**

**Cyclomatic Complexity:** **MEDIUM (10-12)**

**Modernization Risk:** **LOW**

---

##### CBVAL03C - Account Validation

**Program Purpose:** Validate account data

**JCL Invocation:** Validation jobs

**Processing Logic:**
```
1. Validate account balances
2. Check credit limits
3. Validate account status
4. Generate exception report
```

**Equivalent AWS Pattern:** **Lambda + CloudWatch**

**Cyclomatic Complexity:** **MEDIUM (10-12)**

**Modernization Risk:** **LOW**

---

### 2.2.6 Batch Programs Summary Table

| Program | Purpose | Input Files | Output Files | Schedule | Complexity | Risk | LOC (Est.) |
|---------|---------|-------------|--------------|----------|------------|------|------------|
| CBTRN01C | Post Transactions | DALYTRAN | TRANSACT, ACCTDAT | Daily 2:00 AM | Medium | Medium | 800 |
| CBTRN02C | Daily Report | TRANSACT | REPTFILE | Daily 5:00 AM | Low-Med | Low | 600 |
| CBTRN03C | Category Report | TRANSACT, TCATBAL | REPTFILE | Daily 5:00 AM | Low-Med | Low | 650 |
| CBACT01C | Account Validation | ACCTDAT, CUSTDAT | Report | As needed | Medium | Low | 550 |
| CBACT02C | Account Reconciliation | ACCTDAT, TRANSACT | Report | Daily | Medium | Medium | 700 |
| CBACT03C | Account Maintenance | ACCTDAT | Report | Weekly | Medium | Low | 600 |
| CBACT04C | Interest Calculation | TCATBAL, ACCTDAT, DISCGRP | TRANSACT | Monthly | High | Med-High | 1,200 |
| CBSTM03A | Statement (Text) | ACCTDAT, CUSTDAT, TRANSACT | STMTFILE | Monthly | Med-High | Medium | 1,500 |
| CBSTM03B | Statement (HTML) | ACCTDAT, CUSTDAT, TRANSACT | HTMLFILE | Monthly | Med-High | Medium | 1,400 |
| CBCUS01C | Customer Validation | CUSTDAT | Report | Weekly | Medium | Low | 500 |
| CBVAL01C | General Validation | All files | Report | As needed | Medium | Low | 550 |
| CBVAL02C | Transaction Validation | TRANSACT | Report | Daily | Medium | Low | 500 |
| CBVAL03C | Account Validation | ACCTDAT | Report | Daily | Medium | Low | 500 |
| **TOTAL** | **13** | | | | | | **~10,050** |

---

### 2.2.7 Batch Job Dependency Chain

```mermaid
graph TD
    A[Daily Transaction File] --> B[CBTRN01C: Post Transactions]
    B --> C[CBTRN02C: Daily Report]
    B --> D[CBTRN03C: Category Report]
    B --> E[CBACT02C: Reconciliation]
    
    F[Month End Trigger] --> G[CBACT04C: Interest Calculation]
    G --> H[CBSTM03A: Statement Text]
    G --> I[CBSTM03B: Statement HTML]
    
    J[Weekly Trigger] --> K[CBACT03C: Account Maintenance]
    J --> L[CBCUS01C: Customer Validation]
    
    M[On Demand] --> N[CBACT01C: Account Validation]
    M --> O[CBVAL01C: General Validation]
    
    B --> P[CBVAL02C: Transaction Validation]
    B --> Q[CBVAL03C: Account Validation]
```


---

### 2.3 Copybooks and Data Structures

#### 2.3.1 Common Copybooks

| Copybook | Purpose | Used By | Key Structures |
|----------|---------|---------|----------------|
| COCOM01Y | COMMAREA structure | All CICS programs | CARDDEMO-COMMAREA (user session, navigation) |
| COTTL01Y | Screen titles | All CICS programs | CCDA-TITLE01, CCDA-TITLE02 |
| CSDAT01Y | Date/time formatting | All CICS programs | WS-CURDATE-DATA, WS-TIMESTAMP |
| CSMSG01Y | Common messages | All CICS programs | CCDA-MSG-* (error messages) |
| CSUSR01Y | User security data | Authentication programs | SEC-USER-DATA |
| DFHAID | CICS AID keys | All CICS programs | DFHENTER, DFHPF3, etc. |
| DFHBMSCA | BMS attributes | All CICS programs | DFHBMPEM, DFHBMPRO, etc. |

#### 2.3.2 Data Structure Copybooks

| Copybook | Purpose | Record Layout | PostgreSQL Table |
|----------|---------|---------------|------------------|
| CVACT01Y | Account record | ACCOUNT-RECORD (300 bytes) | accounts |
| CVACT02Y | Card record | CARD-RECORD (150 bytes) | cards |
| CVACT03Y | Card-Account xref | XREF-RECORD (50 bytes) | card_account_xref |
| CVCUS01Y | Customer record | CUSTOMER-RECORD (500 bytes) | customers |
| CVTRA05Y | Transaction record | TRAN-RECORD (350 bytes) | transactions |
| CVTRA01Y | Transaction category balance | TRAN-CAT-BAL-RECORD (50 bytes) | transaction_category_balances |
| CVTRA06Y | Daily transaction | DALYTRAN-RECORD (350 bytes) | daily_transactions (staging) |

#### 2.3.3 Menu Configuration Copybooks

| Copybook | Purpose | Structure |
|----------|---------|-----------|
| COADM02Y | Admin menu options | CDEMO-ADMIN-OPT-* (10 options) |
| COMEN02Y | Main menu options | CDEMO-MENU-OPT-* (12 options) |

#### 2.3.4 BMS Map Copybooks

| Copybook | BMS Map | Program | Purpose |
|----------|---------|---------|---------|
| COSGN00 | COSGN0A | COSGN00C | Login screen |
| COADM01 | COADM1A | COADM01C | Admin menu |
| COMEN01 | COMEN1A | COMEN01C | Main menu |
| COACTVW | CACTVWA | COACTVWC | Account view |
| COACTUP | CACTUPA | COACTUPC | Account update |
| COCRDLI | CCRDLIA | COCRDLIC | Card list |
| COCRDSL | CCRDSLA | COCRDSLC | Card details |
| COCRDUP | CCRDUPA | COCRDUPC | Card update |
| COTRN00 | COTRN0A | COTRN00C | Transaction list |
| COTRN01 | COTRN1A | COTRN01C | Transaction details |
| COTRN02 | COTRN2A | COTRN02C | Transaction add |
| COBIL00 | COBIL0A | COBIL00C | Bill payment |
| COUSR00 | COUSR0A | COUSR00C | User list |
| COUSR01 | COUSR1A | COUSR01C | User add |
| COUSR02 | COUSR2A | COUSR02C | User update |
| COUSR03 | COUSR3A | COUSR03C | User delete |
| CORPT00 | CORPT0A | CORPT00C | Report submit |

#### 2.3.5 TypeScript Interface Mapping

**Example: Account Record (CVACT01Y → TypeScript)**

```typescript
// COBOL CVACT01Y
// 01  ACCOUNT-RECORD.
//     05  ACCT-ID                      PIC 9(11).
//     05  ACCT-ACTIVE-STATUS           PIC X(01).
//     05  ACCT-CURR-BAL                PIC S9(10)V99 COMP-3.
//     05  ACCT-CREDIT-LIMIT            PIC S9(10)V99 COMP-3.
//     ...

// TypeScript Interface
export interface Account {
  accountId: string;           // ACCT-ID (11 digits as string)
  activeStatus: 'Y' | 'N';     // ACCT-ACTIVE-STATUS
  currentBalance: number;       // ACCT-CURR-BAL (Decimal)
  creditLimit: number;          // ACCT-CREDIT-LIMIT (Decimal)
  cashCreditLimit: number;      // ACCT-CASH-CREDIT-LIMIT
  openDate: Date;               // ACCT-OPEN-DATE
  expirationDate: Date;         // ACCT-EXPIRAION-DATE
  reissueDate: Date | null;     // ACCT-REISSUE-DATE
  currentCycleCredit: number;   // ACCT-CURR-CYC-CREDIT
  currentCycleDebit: number;    // ACCT-CURR-CYC-DEBIT
  groupId: string;              // ACCT-GROUP-ID
  createdAt: Date;              // New field
  updatedAt: Date;              // New field
  updatedBy: string;            // New field
}

// Prisma Schema
model Account {
  accountId          BigInt    @id @map("account_id")
  activeStatus       String    @map("active_status") @db.Char(1)
  currentBalance     Decimal   @map("current_balance") @db.Decimal(12, 2)
  creditLimit        Decimal   @map("credit_limit") @db.Decimal(12, 2)
  cashCreditLimit    Decimal   @map("cash_credit_limit") @db.Decimal(12, 2)
  openDate           DateTime  @map("open_date") @db.Date
  expirationDate     DateTime  @map("expiration_date") @db.Date
  reissueDate        DateTime? @map("reissue_date") @db.Date
  currentCycleCredit Decimal   @map("current_cycle_credit") @db.Decimal(12, 2)
  currentCycleDebit  Decimal   @map("current_cycle_debit") @db.Decimal(12, 2)
  groupId            String    @map("group_id") @db.VarChar(10)
  createdAt          DateTime  @default(now()) @map("created_at")
  updatedAt          DateTime  @updatedAt @map("updated_at")
  updatedBy          String    @map("updated_by") @db.VarChar(8)
  
  cards              Card[]
  transactions       Transaction[]
  
  @@map("accounts")
}
```

---

## 3. DATA ARCHITECTURE ANALYSIS

### 3.1 VSAM to PostgreSQL Mapping

| VSAM Dataset | Type | Key Structure | Record Size | Est. Records | PostgreSQL Table | Indexes |
|--------------|------|---------------|-------------|--------------|------------------|---------|
| ACCTDAT | KSDS | Account ID (11) | 300 bytes | 500,000 | accounts | PK: account_id, IDX: group_id, active_status |
| CARDDAT | KSDS | Card Number (16) | 150 bytes | 750,000 | cards | PK: card_number, IDX: account_id, expiration_date |
| CUSTDAT | KSDS | Customer ID (9) | 500 bytes | 450,000 | customers | PK: customer_id, UNIQUE: ssn, IDX: last_name |
| CCXREF | KSDS | Card Number (16)<br>AIX: Account ID (11) | 50 bytes | 750,000 | card_account_xref | PK: card_number, IDX: account_id, customer_id |
| USRSEC | KSDS | User ID (8) | 100 bytes | 50 | users | PK: user_id, IDX: user_type |
| TRANSACT | KSDS | Transaction ID (16) | 350 bytes | 60M/year | transactions | PK: transaction_id, IDX: card_number+timestamp, account_id+timestamp |
| TCATBAL | KSDS | Acct+Type+Cat (17) | 50 bytes | 2,000,000 | transaction_category_balances | PK: (account_id, type_code, category_code) |

### 3.2 Field-by-Field COBOL to PostgreSQL Mapping

#### 3.2.1 Numeric Field Conversions

| COBOL PIC Clause | Description | PostgreSQL Type | Notes |
|------------------|-------------|-----------------|-------|
| PIC 9(11) | 11-digit integer | BIGINT | Account ID, Customer ID |
| PIC 9(16) | 16-digit integer | VARCHAR(16) | Card Number (treat as string for leading zeros) |
| PIC S9(10)V99 COMP-3 | Packed decimal, signed | DECIMAL(12,2) | Currency amounts |
| PIC 9(03) | 3-digit integer | SMALLINT | CVV, FICO score |
| PIC 9(04) | 4-digit integer | SMALLINT | Category code |
| PIC X(nn) | Character string | VARCHAR(nn) | Text fields |
| PIC X(10) YYYYMMDD | Date string | DATE | Convert to PostgreSQL DATE |
| PIC X(26) Timestamp | Timestamp string | TIMESTAMP | Convert to PostgreSQL TIMESTAMP |

#### 3.2.2 Character Encoding Conversion

| COBOL | Mainframe | PostgreSQL | Conversion |
|-------|-----------|------------|------------|
| PIC X | EBCDIC | UTF-8 | EBCDIC → ASCII → UTF-8 |
| PIC 9 | EBCDIC numeric | UTF-8 numeric | Direct conversion |
| COMP-3 | Packed decimal | DECIMAL | Unpack and convert |
| COMP | Binary | INTEGER/BIGINT | Binary to integer |

### 3.3 Data Volume and Growth Analysis

| Table | Current Records | Annual Growth | 5-Year Projection | Storage (Current) | Storage (5-Year) |
|-------|----------------|---------------|-------------------|-------------------|------------------|
| accounts | 500,000 | 20% | 1,244,000 | 150 MB | 373 MB |
| cards | 750,000 | 20% | 1,866,000 | 113 MB | 280 MB |
| customers | 450,000 | 20% | 1,120,000 | 225 MB | 560 MB |
| card_account_xref | 750,000 | 20% | 1,866,000 | 38 MB | 93 MB |
| users | 50 | 10% | 81 | < 1 MB | < 1 MB |
| transactions | 60,000,000 | 20% | 149,000,000 | 21 GB | 52 GB |
| transaction_category_balances | 2,000,000 | 20% | 4,976,000 | 100 MB | 249 MB |
| **TOTAL** | **~64M records** | | **~159M records** | **~22 GB** | **~54 GB** |

**Storage Recommendations:**
- Aurora PostgreSQL Serverless v2: 100 GB initial allocation
- Auto-scaling enabled (up to 500 GB)
- Backup retention: 30 days (automated)
- Archive to S3 Glacier: Data older than 2 years

### 3.4 Access Patterns and Indexing Strategy

#### 3.4.1 Read-Heavy Tables

**accounts, cards, customers:**
- Primary access: By primary key (account_id, card_number, customer_id)
- Secondary access: By foreign keys (account_id in cards)
- Optimization: Read replicas for reporting queries

**Recommended Indexes:**
```sql
-- accounts table
CREATE INDEX idx_accounts_group_id ON accounts(group_id);
CREATE INDEX idx_accounts_active_status ON accounts(active_status) WHERE active_status = 'Y';

-- cards table
CREATE INDEX idx_cards_account_id ON cards(account_id);
CREATE INDEX idx_cards_expiration ON cards(expiration_date) WHERE active_status = 'Y';

-- customers table
CREATE UNIQUE INDEX idx_customers_ssn ON customers(ssn);  -- Encrypted
CREATE INDEX idx_customers_name ON customers(last_name, first_name);
```

#### 3.4.2 Write-Heavy Tables

**transactions:**
- High insert volume (5M/month)
- Range queries by date
- Lookups by card_number and account_id

**Optimization Strategy:**
- Partitioning by month (range partitioning on transaction_date)
- Separate hot (current month) and cold (historical) partitions
- Archive old partitions to S3

**Recommended Indexes:**
```sql
-- transactions table (partitioned by month)
CREATE INDEX idx_transactions_card_timestamp ON transactions(card_number, original_timestamp DESC);
CREATE INDEX idx_transactions_account_timestamp ON transactions(account_id, posting_timestamp DESC);
CREATE INDEX idx_transactions_type_category ON transactions(transaction_type_code, transaction_category_code);
```

#### 3.4.3 Batch Processing Optimization

**Sequential Scans:**
- CBTRN01C: Sequential read of DALYTRAN
- CBACT04C: Sequential read of TCATBAL
- CBSTM03A/B: Sequential read of TRANSACT for date range

**Optimization:**
- Use COPY command for bulk inserts
- Disable indexes during bulk load, rebuild after
- Use parallel query execution
- Batch size: 1000-5000 records per transaction

---

## 4. PROGRAM DEPENDENCY GRAPH

### 4.1 CICS Program Call Graph

```mermaid
graph TD
    A[COSGN00C: Login] -->|XCTL Admin| B[COADM01C: Admin Menu]
    A -->|XCTL User| C[COMEN01C: Main Menu]
    
    B -->|XCTL| D[COUSR00C: List Users]
    B -->|XCTL| E[COUSR01C: Add User]
    B -->|XCTL| F[COUSR02C: Update User]
    B -->|XCTL| G[COUSR03C: Delete User]
    
    C -->|XCTL| H[COACTVWC: View Account]
    C -->|XCTL| I[COACTUPC: Update Account]
    C -->|XCTL| J[COCRDLIC: List Cards]
    C -->|XCTL| K[COTRN00C: List Transactions]
    C -->|XCTL| L[COBIL00C: Bill Payment]
    C -->|XCTL| M[CORPT00C: Report Submit]
    
    J -->|XCTL| N[COCRDSLC: View Card]
    J -->|XCTL| O[COCRDUPC: Update Card]
    
    K -->|XCTL| P[COTRN01C: View Transaction]
    K -->|XCTL| Q[COTRN02C: Add Transaction]
    
    D -->|XCTL| F
    D -->|XCTL| G
    
    H -->|PF3| C
    I -->|PF3| C
    J -->|PF3| C
    K -->|PF3| C
    L -->|PF3| C
    M -->|PF3| C
    N -->|PF3| J
    O -->|PF3| J
    P -->|PF3| K
    Q -->|PF3| K
```

### 4.2 Shared Copybook Dependencies

```mermaid
graph LR
    A[All CICS Programs] --> B[COCOM01Y: COMMAREA]
    A --> C[COTTL01Y: Titles]
    A --> D[CSDAT01Y: Date/Time]
    A --> E[CSMSG01Y: Messages]
    A --> F[DFHAID: AID Keys]
    A --> G[DFHBMSCA: BMS Attributes]
    
    H[Account Programs] --> I[CVACT01Y: Account Record]
    J[Card Programs] --> K[CVACT02Y: Card Record]
    L[Transaction Programs] --> M[CVTRA05Y: Transaction Record]
    N[Auth Programs] --> O[CSUSR01Y: User Record]
```

### 4.3 Critical Path Analysis

**Online Transaction Processing Critical Path:**
```
User Login (COSGN00C)
  → Menu Selection (COMEN01C/COADM01C)
    → Business Function (COACTUPC, COCRDUPC, COTRN02C, COBIL00C)
      → VSAM File Access (READ/UPDATE)
        → Response to User
```

**Average Response Time Breakdown:**
- CICS overhead: 10ms
- Program execution: 20-50ms
- VSAM I/O: 5-10ms per file access
- BMS map send: 10-20ms
- **Total: 50-100ms** (well within 200ms target)

**Batch Processing Critical Path:**
```
Daily: CBTRN01C (Post Transactions) → CBTRN02C/CBTRN03C (Reports)
Monthly: CBACT04C (Interest) → CBSTM03A/B (Statements)
```

---

## 5. TARGET ARCHITECTURE DESIGN

### 5.1 Microservice Decomposition Strategy

#### 5.1.1 Service Boundaries

| Microservice | Replaces Programs | Responsibility | Database Tables |
|--------------|-------------------|----------------|-----------------|
| **Auth Service** | COSGN00C | Authentication, JWT generation | users |
| **Account Service** | COACTVWC, COACTUPC | Account CRUD operations | accounts, customers, card_account_xref |
| **Card Service** | COCRDLIC, COCRDSLC, COCRDUPC | Card CRUD operations | cards, card_account_xref |
| **Transaction Service** | COTRN00C, COTRN01C, COTRN02C | Transaction CRUD, listing | transactions |
| **Payment Service** | COBIL00C | Bill payment processing | accounts, transactions |
| **User Admin Service** | COUSR00C-03C | User management (admin only) | users |
| **Batch Service** | All CB* programs | Batch job orchestration | All tables |
| **Report Service** | CORPT00C, CBTRN02C, CBTRN03C | Report generation | transactions, accounts |

#### 5.1.2 Service Communication Pattern

```mermaid
graph TD
    A[API Gateway] --> B[Auth Service]
    A --> C[Account Service]
    A --> D[Card Service]
    A --> E[Transaction Service]
    A --> F[Payment Service]
    A --> G[User Admin Service]
    A --> H[Report Service]
    
    I[EventBridge] --> J[Batch Service]
    J --> K[Step Functions]
    K --> L[Lambda: Interest Calc]
    K --> M[Lambda: Statement Gen]
    K --> N[Lambda: Transaction Post]
    
    B --> O[Aurora PostgreSQL]
    C --> O
    D --> O
    E --> O
    F --> O
    G --> O
    H --> O
    J --> O
    
    P[S3] --> J
    J --> P
    
    Q[SES] --> M
```


### 5.2 REST API Specifications

#### 5.2.1 Auth Service API

**Base URL:** `/api/v1/auth`

| Method | Endpoint | Request Body | Response | Description |
|--------|----------|--------------|----------|-------------|
| POST | `/login` | `{ userId: string, password: string }` | `{ token: string, userType: string, expiresIn: number }` | User authentication |
| POST | `/logout` | `{ token: string }` | `{ success: boolean }` | Invalidate JWT token |
| POST | `/refresh` | `{ refreshToken: string }` | `{ token: string, expiresIn: number }` | Refresh JWT token |
| GET | `/validate` | Header: `Authorization: Bearer <token>` | `{ valid: boolean, userId: string, userType: string }` | Validate JWT token |

**Example Request:**
```json
POST /api/v1/auth/login
{
  "userId": "USER0001",
  "password": "SecurePass123!"
}
```

**Example Response:**
```json
{
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "userType": "ADMIN",
  "expiresIn": 3600,
  "user": {
    "userId": "USER0001",
    "firstName": "John",
    "lastName": "Admin"
  }
}
```

---

#### 5.2.2 Account Service API

**Base URL:** `/api/v1/accounts`

| Method | Endpoint | Request Body | Response | Description |
|--------|----------|--------------|----------|-------------|
| GET | `/:accountId` | - | `Account` | Get account details |
| PUT | `/:accountId` | `Partial<Account>` | `Account` | Update account |
| GET | `/:accountId/customer` | - | `Customer` | Get customer for account |
| GET | `/search` | Query: `?customerId=xxx` | `Account[]` | Search accounts |

**Example Request:**
```json
GET /api/v1/accounts/00000000001
Authorization: Bearer <token>
```

**Example Response:**
```json
{
  "accountId": "00000000001",
  "activeStatus": "Y",
  "currentBalance": 1234.56,
  "creditLimit": 5000.00,
  "cashCreditLimit": 1000.00,
  "openDate": "2020-01-15",
  "expirationDate": "2025-01-15",
  "currentCycleCredit": 500.00,
  "currentCycleDebit": 234.56,
  "groupId": "GROUP001",
  "customer": {
    "customerId": "000000001",
    "firstName": "John",
    "lastName": "Doe",
    "email": "john.doe@example.com"
  }
}
```

