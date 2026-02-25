/**
 * TypeScript interfaces for CardDemo entities
 * Mapped from COBOL copybooks to PostgreSQL schema
 */

/**
 * User entity for authentication and authorization
 * @cobolSource USRSECDT VSAM file, CSUSR01Y copybook (SEC-USER-DATA)
 */
export interface IUser {
  /**
   * Surrogate primary key (not in COBOL)
   */
  id: number;

  /**
   * Natural key from mainframe
   * @cobolSource SEC-USR-ID PIC X(08)
   */
  userId: string;

  /**
   * @cobolSource SEC-USR-FNAME PIC X(20)
   */
  firstName: string;

  /**
   * @cobolSource SEC-USR-LNAME PIC X(20)
   */
  lastName: string;

  /**
   * bcrypt hash (mainframe stored plain text in SEC-USR-PWD PIC X(08))
   */
  passwordHash: string;

  /**
   * User type: 'A' = Admin, 'U' = User
   * @cobolSource SEC-USR-TYPE PIC X(01)
   */
  userType: 'A' | 'U';

  /**
   * Active status (not in COBOL)
   */
  isActive: boolean;

  /**
   * Last login timestamp (not in COBOL)
   */
  lastLoginAt: Date | null;

  /**
   * Failed login attempts counter (not in COBOL)
   */
  failedLoginAttempts: number;

  /**
   * Account locked until timestamp (not in COBOL)
   */
  lockedUntil: Date | null;

  /**
   * Audit fields (not in COBOL)
   */
  createdAt: Date;
  updatedAt: Date;
  createdBy: string | null;
}

/**
 * Customer master data
 * @cobolSource CUSTDAT VSAM file, CVCUS01Y copybook (CUSTOMER-RECORD)
 * Record Length: 500 bytes
 */
export interface ICustomer {
  /**
   * @cobolSource CUST-ID PIC 9(09)
   */
  customerId: number;

  /**
   * @cobolSource CUST-FIRST-NAME PIC X(25)
   */
  firstName: string;

  /**
   * @cobolSource CUST-MIDDLE-NAME PIC X(25)
   */
  middleName: string | null;

  /**
   * @cobolSource CUST-LAST-NAME PIC X(25)
   */
  lastName: string;

  /**
   * @cobolSource CUST-ADDR-LINE-1 PIC X(50)
   */
  addressLine1: string;

  /**
   * @cobolSource CUST-ADDR-LINE-2 PIC X(50)
   */
  addressLine2: string | null;

  /**
   * @cobolSource CUST-ADDR-LINE-3 PIC X(50)
   */
  addressLine3: string | null;

  /**
   * @cobolSource CUST-ADDR-STATE-CD PIC X(02)
   */
  stateCode: string;

  /**
   * @cobolSource CUST-ADDR-COUNTRY-CD PIC X(03)
   */
  countryCode: string;

  /**
   * @cobolSource CUST-ADDR-ZIP PIC X(10)
   */
  zipCode: string;

  /**
   * @cobolSource CUST-PHONE-NUM-1 PIC X(15)
   */
  phoneNumber1: string;

  /**
   * @cobolSource CUST-PHONE-NUM-2 PIC X(15)
   */
  phoneNumber2: string | null;

  /**
   * Encrypted at rest via AWS KMS
   * @cobolSource CUST-SSN PIC 9(09)
   */
  ssn: string;

  /**
   * @cobolSource CUST-GOVT-ISSUED-ID PIC X(20)
   */
  govtIssuedId: string | null;

  /**
   * @cobolSource CUST-DOB-YYYY-MM-DD PIC X(10)
   */
  dateOfBirth: Date;

  /**
   * @cobolSource CUST-EFT-ACCOUNT-ID PIC X(10)
   */
  eftAccountId: string | null;

  /**
   * @cobolSource CUST-PRI-CARD-HOLDER-IND PIC X(01)
   */
  primaryCardholderInd: 'Y' | 'N';

  /**
   * FICO score 300-850
   * @cobolSource CUST-FICO-CREDIT-SCORE PIC 9(03)
   */
  ficoCreditScore: number | null;

  /**
   * Audit fields (not in COBOL)
   */
  createdAt: Date;
  updatedAt: Date;
  createdBy: string | null;
}

/**
 * Account master data
 * @cobolSource ACCTDAT VSAM file, CVACT01Y copybook (ACCOUNT-RECORD)
 * Record Length: 300 bytes
 */
export interface IAccount {
  /**
   * @cobolSource ACCT-ID PIC 9(11)
   */
  accountId: string; // bigint as string

  /**
   * Foreign key to customers (not explicit in COBOL)
   */
  customerId: number;

  /**
   * @cobolSource ACCT-ACTIVE-STATUS PIC X(01)
   */
  accountStatus: 'Y' | 'N';

  /**
   * Monetary value as string (never float)
   * @cobolSource ACCT-CURR-BAL PIC S9(10)V99 COMP-3
   */
  currentBalance: string;

  /**
   * @cobolSource ACCT-CREDIT-LIMIT PIC S9(10)V99 COMP-3
   */
  creditLimit: string;

  /**
   * @cobolSource ACCT-CASH-CREDIT-LIMIT PIC S9(10)V99 COMP-3
   */
  cashCreditLimit: string;

  /**
   * Calculated: creditLimit - currentBalance
   */
  availableCredit: string;

  /**
   * @cobolSource ACCT-OPEN-DATE PIC X(10)
   */
  openDate: Date;

  /**
   * @cobolSource ACCT-EXPIRAION-DATE PIC X(10) [sic - typo in COBOL]
   */
  expirationDate: Date;

  /**
   * @cobolSource ACCT-REISSUE-DATE PIC X(10)
   */
  reissueDate: Date | null;

  /**
   * @cobolSource ACCT-CURR-CYC-CREDIT PIC S9(10)V99 COMP-3
   */
  currentCycleCredit: string;

  /**
   * @cobolSource ACCT-CURR-CYC-DEBIT PIC S9(10)V99 COMP-3
   */
  currentCycleDebit: string;

  /**
   * @cobolSource ACCT-ADDR-ZIP PIC X(10)
   */
  billingZipCode: string | null;

  /**
   * Used for interest rate calculation (CBACT04C batch)
   * @cobolSource ACCT-GROUP-ID PIC X(10)
   */
  groupId: string;

  /**
   * Interest rate (not in COBOL, looked up by groupId)
   */
  interestRate: string;

  /**
   * Audit fields (not in COBOL)
   */
  createdAt: Date;
  updatedAt: Date;
  createdBy: string | null;
}

/**
 * Credit card master data
 * @cobolSource CARDDAT VSAM file, CVACT02Y copybook (CARD-RECORD)
 * Record Length: 150 bytes
 * PCI-DSS Compliance: Card numbers tokenized, CVV not stored
 */
export interface ICreditCard {
  /**
   * UUID token for PCI-DSS compliance (not in COBOL)
   */
  cardNumberToken: string;

  /**
   * Masked version: "4000XXXXXX001234"
   * @cobolSource CARD-NUM PIC X(16)
   */
  cardNumberMasked: string;

  /**
   * First 6 digits for BIN routing (not in COBOL)
   */
  cardNumberFirst6: string;

  /**
   * Last 4 digits for display (not in COBOL)
   */
  cardNumberLast4: string;

  /**
   * @cobolSource CARD-ACCT-ID PIC 9(11)
   */
  accountId: string; // bigint as string

  /**
   * SHA-256 hash only (mainframe stored plain CVV)
   * @cobolSource CARD-CVV-CD PIC 9(03) - DO NOT STORE PLAIN TEXT
   */
  cvvHash: string | null;

  /**
   * @cobolSource CARD-EMBOSSED-NAME PIC X(50)
   */
  cardholderName: string;

  /**
   * @cobolSource CARD-EXPIRAION-DATE PIC X(10) [sic - typo in COBOL]
   */
  expiryDate: Date;

  /**
   * @cobolSource CARD-ACTIVE-STATUS PIC X(01)
   */
  cardStatus: 'Y' | 'N';

  /**
   * Card type (not in COBOL, derived from BIN)
   */
  cardType: string | null;

  /**
   * Card brand (not in COBOL, derived from BIN)
   */
  cardBrand: string | null;

  /**
   * PIN hash (not in COBOL)
   */
  pinHash: string | null;

  /**
   * Audit fields (not in COBOL)
   */
  createdAt: Date;
  updatedAt: Date;
  createdBy: string | null;
}

/**
 * Transaction record
 * @cobolSource TRANSACT VSAM file, CVTRA05Y copybook (TRAN-RECORD)
 * Record Length: 350 bytes
 * Table is partitioned by month
 */
export interface ITransaction {
  /**
   * @cobolSource TRAN-ID PIC X(16)
   */
  transactionId: string;

  /**
   * UUID token instead of plain card number (PCI-DSS)
   * @cobolSource TRAN-CARD-NUM PIC X(16)
   */
  cardNumberToken: string;

  /**
   * Denormalized for query performance (not in COBOL)
   */
  accountId: string; // bigint as string

  /**
   * Examples: '01'=Purchase, '02'=Cash Advance, '03'=Payment, '04'=Interest
   * @cobolSource TRAN-TYPE-CD PIC X(02)
   */
  transactionTypeCode: string;

  /**
   * Merchant Category Code (MCC)
   * @cobolSource TRAN-CAT-CD PIC 9(04)
   */
  transactionCategoryCode: number;

  /**
   * Examples: 'POS', 'ATM', 'ONLINE', 'PHONE'
   * @cobolSource TRAN-SOURCE PIC X(10)
   */
  transactionSource: string;

  /**
   * @cobolSource TRAN-DESC PIC X(100)
   */
  transactionDesc: string | null;

  /**
   * Monetary value as string (never float)
   * @cobolSource TRAN-AMT PIC S9(09)V99 COMP-3
   */
  transactionAmount: string;

  /**
   * @cobolSource TRAN-MERCHANT-ID PIC 9(09)
   */
  merchantId: number | null;

  /**
   * @cobolSource TRAN-MERCHANT-NAME PIC X(50)
   */
  merchantName: string | null;

  /**
   * @cobolSource TRAN-MERCHANT-CITY PIC X(50)
   */
  merchantCity: string | null;

  /**
   * @cobolSource TRAN-MERCHANT-ZIP PIC X(10)
   */
  merchantZip: string | null;

  /**
   * Mainframe format: "YYYY-MM-DD-HH.MM.SS.MMMMMM"
   * @cobolSource TRAN-ORIG-TS PIC X(26)
   */
  originalTimestamp: Date;

  /**
   * @cobolSource TRAN-PROC-TS PIC X(26)
   */
  processingTimestamp: Date;

  /**
   * Extracted from originalTimestamp for partitioning
   */
  transactionDate: Date;

  /**
   * For reversals/chargebacks (not in COBOL)
   */
  originalTransactionId: string | null;

  /**
   * 'APPROVED', 'DECLINED', 'PENDING', 'REVERSED', 'CHARGEBACK'
   */
  status: string;

  /**
   * Authorization code (not in COBOL)
   */
  authorizationCode: string | null;

  /**
   * Audit field (not in COBOL)
   */
  createdAt: Date;
}

/**
 * Transaction category balance
 * @cobolSource TCATBAL VSAM file, CVTRA01Y copybook (TRAN-CAT-BAL-RECORD)
 * Record Length: 50 bytes
 * Used by CBACT04C (interest calculation batch)
 */
export interface ICategoryBalance {
  /**
   * @cobolSource TRANCAT-ACCT-ID PIC 9(11)
   */
  accountId: string; // bigint as string

  /**
   * @cobolSource TRANCAT-TYPE-CD PIC X(02)
   */
  transactionTypeCode: string;

  /**
   * @cobolSource TRANCAT-CD PIC 9(04)
   */
  transactionCategoryCode: number;

  /**
   * Monetary value as string (never float)
   * @cobolSource TRAN-CAT-BAL PIC S9(09)V99 COMP-3
   */
  balanceAmount: string;

  /**
   * Month/year for this balance (not in COBOL)
   */
  monthYear: Date;

  /**
   * Audit field (not in COBOL)
   */
  updatedAt: Date;
}

/**
 * Card-Account-Customer cross-reference
 * @cobolSource CARDXREF VSAM file, CVACT03Y copybook (CARD-XREF-RECORD)
 * Record Length: 50 bytes
 */
export interface ICardAccountXref {
  /**
   * UUID token instead of plain card number (PCI-DSS)
   * @cobolSource XREF-CARD-NUM PIC X(16)
   */
  cardNumberToken: string;

  /**
   * @cobolSource XREF-ACCT-ID PIC 9(11)
   */
  accountId: string; // bigint as string

  /**
   * @cobolSource XREF-CUST-ID PIC 9(09)
   */
  customerId: number;

  /**
   * Audit fields (not in COBOL)
   */
  createdAt: Date;
  createdBy: string | null;
}

/**
 * Interest calculation audit trail
 * Not in COBOL - new table for CBACT04C batch audit
 */
export interface IInterestCalculation {
  id: string; // bigint as string
  accountId: string; // bigint as string
  calculationDate: Date;
  previousBalance: string;
  interestRate: string;
  interestAmount: string;
  newBalance: string;
  transactionId: string | null;
  batchRunId: string; // bigint as string
  createdAt: Date;
  createdBy: string | null;
}

/**
 * Batch job run tracking
 * Not in COBOL - new table for operational monitoring
 */
export interface IBatchJobRun {
  id: string; // bigint as string
  jobName: string;
  jobDescription: string | null;
  startTime: Date;
  endTime: Date | null;
  durationSeconds: number | null;
  status: 'RUNNING' | 'COMPLETED' | 'FAILED' | 'CANCELLED';
  recordsProcessed: string; // bigint as string
  recordsFailed: string; // bigint as string
  errorCount: number;
  errorMessage: string | null;
  logS3Path: string | null;
  executionArn: string | null;
  createdBy: string | null;
}

/**
 * Audit log for compliance
 * Not in COBOL - new table for PCI-DSS compliance
 */
export interface IAuditLog {
  id: string; // bigint as string
  timestamp: Date;
  userId: string;
  action: string;
  resource: string;
  ipAddress: string | null;
  userAgent: string | null;
  result: 'SUCCESS' | 'FAILURE' | 'DENIED';
  changes: Record<string, unknown> | null;
  errorMessage: string | null;
}

/**
 * JWT payload structure
 */
export interface IJwtPayload {
  userId: string;
  userType: 'A' | 'U';
  iat: number;
  exp: number;
}

/**
 * Express Request with authenticated user
 */
export interface IAuthenticatedRequest {
  user: IJwtPayload;
}
