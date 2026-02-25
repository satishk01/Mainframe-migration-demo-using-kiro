/**
 * COBOL date format conversion utilities
 * Converts between COBOL YYYYMMDD format and ISO 8601
 * @cobolSource Handles COBOL date fields like ACCT-OPEN-DATE PIC X(10)
 */

/**
 * Convert COBOL date string (YYYY-MM-DD) to ISO 8601 Date object
 * @cobolSource COBOL dates stored as PIC X(10) in format "YYYY-MM-DD"
 * @example cobolDateToISO('2024-01-15') => Date('2024-01-15T00:00:00.000Z')
 */
export const cobolDateToISO = (cobolDate: string): Date => {
  if (!cobolDate || cobolDate.trim() === '') {
    throw new Error('COBOL date cannot be empty');
  }

  // Handle COBOL format: YYYY-MM-DD
  const match = cobolDate.match(/^(\d{4})-(\d{2})-(\d{2})$/);
  if (!match) {
    throw new Error(`Invalid COBOL date format: ${cobolDate}. Expected YYYY-MM-DD`);
  }

  const [, year, month, day] = match;
  const date = new Date(`${year}-${month}-${day}T00:00:00.000Z`);

  if (isNaN(date.getTime())) {
    throw new Error(`Invalid date values: ${cobolDate}`);
  }

  return date;
};

/**
 * Convert ISO 8601 Date to COBOL date string (YYYY-MM-DD)
 * @cobolSource Converts to COBOL PIC X(10) format
 * @example isoToCobolDate(new Date('2024-01-15')) => '2024-01-15'
 */
export const isoToCobolDate = (date: Date): string => {
  if (!(date instanceof Date) || isNaN(date.getTime())) {
    throw new Error('Invalid Date object');
  }

  const year = date.getUTCFullYear();
  const month = String(date.getUTCMonth() + 1).padStart(2, '0');
  const day = String(date.getUTCDate()).padStart(2, '0');

  return `${year}-${month}-${day}`;
};

/**
 * Convert COBOL timestamp (YYYY-MM-DD-HH.MM.SS.MMMMMM) to ISO 8601
 * @cobolSource TRAN-ORIG-TS PIC X(26) format
 * @example cobolTimestampToISO('2024-01-15-14.30.45.123456') => Date
 */
export const cobolTimestampToISO = (cobolTimestamp: string): Date => {
  if (!cobolTimestamp || cobolTimestamp.trim() === '') {
    throw new Error('COBOL timestamp cannot be empty');
  }

  // Handle COBOL format: YYYY-MM-DD-HH.MM.SS.MMMMMM
  const match = cobolTimestamp.match(/^(\d{4})-(\d{2})-(\d{2})-(\d{2})\.(\d{2})\.(\d{2})\.(\d{6})$/);
  if (!match) {
    throw new Error(`Invalid COBOL timestamp format: ${cobolTimestamp}`);
  }

  const [, year, month, day, hour, minute, second, microsecond] = match;
  const millisecond = microsecond.substring(0, 3); // Convert microseconds to milliseconds

  const isoString = `${year}-${month}-${day}T${hour}:${minute}:${second}.${millisecond}Z`;
  const date = new Date(isoString);

  if (isNaN(date.getTime())) {
    throw new Error(`Invalid timestamp values: ${cobolTimestamp}`);
  }

  return date;
};

/**
 * Convert ISO 8601 Date to COBOL timestamp (YYYY-MM-DD-HH.MM.SS.MMMMMM)
 * @cobolSource Converts to COBOL PIC X(26) format
 */
export const isoToCobolTimestamp = (date: Date): string => {
  if (!(date instanceof Date) || isNaN(date.getTime())) {
    throw new Error('Invalid Date object');
  }

  const year = date.getUTCFullYear();
  const month = String(date.getUTCMonth() + 1).padStart(2, '0');
  const day = String(date.getUTCDate()).padStart(2, '0');
  const hour = String(date.getUTCHours()).padStart(2, '0');
  const minute = String(date.getUTCMinutes()).padStart(2, '0');
  const second = String(date.getUTCSeconds()).padStart(2, '0');
  const millisecond = String(date.getUTCMilliseconds()).padStart(3, '0');
  const microsecond = millisecond + '000'; // Pad to 6 digits

  return `${year}-${month}-${day}-${hour}.${minute}.${second}.${microsecond}`;
};

/**
 * Validate COBOL date format
 * @cobolSource Validates COBOL PIC X(10) date fields
 */
export const isValidCobolDate = (cobolDate: string): boolean => {
  try {
    cobolDateToISO(cobolDate);
    return true;
  } catch {
    return false;
  }
};

/**
 * Validate COBOL timestamp format
 * @cobolSource Validates COBOL PIC X(26) timestamp fields
 */
export const isValidCobolTimestamp = (cobolTimestamp: string): boolean => {
  try {
    cobolTimestampToISO(cobolTimestamp);
    return true;
  } catch {
    return false;
  }
};

/**
 * Get current date in COBOL format
 * @cobolSource Replaces COBOL CURRENT-DATE function
 */
export const getCurrentCobolDate = (): string => {
  return isoToCobolDate(new Date());
};

/**
 * Get current timestamp in COBOL format
 * @cobolSource Replaces COBOL CURRENT-DATE function
 */
export const getCurrentCobolTimestamp = (): string => {
  return isoToCobolTimestamp(new Date());
};

/**
 * Add days to COBOL date
 * @cobolSource Replaces COBOL date arithmetic
 */
export const addDaysToCobolDate = (cobolDate: string, days: number): string => {
  const date = cobolDateToISO(cobolDate);
  date.setUTCDate(date.getUTCDate() + days);
  return isoToCobolDate(date);
};

/**
 * Calculate days between two COBOL dates
 * @cobolSource Replaces COBOL date arithmetic
 */
export const daysBetweenCobolDates = (startDate: string, endDate: string): number => {
  const start = cobolDateToISO(startDate);
  const end = cobolDateToISO(endDate);
  const diffTime = end.getTime() - start.getTime();
  return Math.floor(diffTime / (1000 * 60 * 60 * 24));
};
