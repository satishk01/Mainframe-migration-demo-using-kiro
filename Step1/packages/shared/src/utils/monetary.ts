/**
 * Monetary value utilities using string arithmetic
 * Never use floating point for financial calculations
 * @cobolSource Replaces COBOL COMP-3 packed decimal arithmetic (PIC S9(10)V99)
 */

import Decimal from 'decimal.js';

// Configure Decimal.js for financial precision
Decimal.set({
  precision: 20,
  rounding: Decimal.ROUND_HALF_UP,
  toExpNeg: -9,
  toExpPos: 9,
});

/**
 * Convert number or string to monetary string format (2 decimal places)
 * @cobolSource Replaces COBOL COMP-3 PIC S9(10)V99 format
 * @example toMonetaryString(1234.5) => '1234.50'
 * @example toMonetaryString('1234.567') => '1234.57'
 */
export const toMonetaryString = (value: number | string | Decimal): string => {
  const decimal = new Decimal(value);
  return decimal.toFixed(2);
};

/**
 * Add two monetary values
 * @cobolSource Replaces COBOL ADD statement with COMP-3 fields
 * @example addMonetary('100.50', '25.75') => '126.25'
 */
export const addMonetary = (a: string, b: string): string => {
  const decimalA = new Decimal(a);
  const decimalB = new Decimal(b);
  return decimalA.plus(decimalB).toFixed(2);
};

/**
 * Subtract two monetary values
 * @cobolSource Replaces COBOL SUBTRACT statement with COMP-3 fields
 * @example subtractMonetary('100.50', '25.75') => '74.75'
 */
export const subtractMonetary = (a: string, b: string): string => {
  const decimalA = new Decimal(a);
  const decimalB = new Decimal(b);
  return decimalA.minus(decimalB).toFixed(2);
};

/**
 * Multiply two monetary values
 * @cobolSource Replaces COBOL MULTIPLY statement with COMP-3 fields
 * @example multiplyMonetary('100.50', '1.5') => '150.75'
 */
export const multiplyMonetary = (a: string, b: string): string => {
  const decimalA = new Decimal(a);
  const decimalB = new Decimal(b);
  return decimalA.times(decimalB).toFixed(2);
};

/**
 * Divide two monetary values
 * @cobolSource Replaces COBOL DIVIDE statement with COMP-3 fields
 * @example divideMonetary('100.50', '2') => '50.25'
 */
export const divideMonetary = (a: string, b: string): string => {
  const decimalA = new Decimal(a);
  const decimalB = new Decimal(b);
  
  if (decimalB.isZero()) {
    throw new Error('Division by zero');
  }
  
  return decimalA.dividedBy(decimalB).toFixed(2);
};

/**
 * Calculate percentage of monetary value
 * @cobolSource Replaces COBOL interest calculation logic in CBACT04C
 * @example calculatePercentage('1000.00', '5.5') => '55.00'
 */
export const calculatePercentage = (amount: string, percentage: string): string => {
  const decimalAmount = new Decimal(amount);
  const decimalPercentage = new Decimal(percentage);
  return decimalAmount.times(decimalPercentage).dividedBy(100).toFixed(2);
};

/**
 * Calculate monthly interest
 * @cobolSource Replaces COBOL interest calculation in CBACT04C batch
 * @example calculateMonthlyInterest('1000.00', '18.00') => '15.00'
 */
export const calculateMonthlyInterest = (balance: string, annualRate: string): string => {
  const decimalBalance = new Decimal(balance);
  const decimalRate = new Decimal(annualRate);
  const monthlyRate = decimalRate.dividedBy(12).dividedBy(100);
  return decimalBalance.times(monthlyRate).toFixed(2);
};

/**
 * Compare two monetary values
 * @cobolSource Replaces COBOL IF statement comparisons with COMP-3 fields
 * @returns -1 if a < b, 0 if a === b, 1 if a > b
 */
export const compareMonetary = (a: string, b: string): number => {
  const decimalA = new Decimal(a);
  const decimalB = new Decimal(b);
  return decimalA.comparedTo(decimalB);
};

/**
 * Check if monetary value is zero
 * @cobolSource Replaces COBOL IF field = ZERO
 */
export const isZero = (value: string): boolean => {
  const decimal = new Decimal(value);
  return decimal.isZero();
};

/**
 * Check if monetary value is positive
 * @cobolSource Replaces COBOL IF field > ZERO
 */
export const isPositive = (value: string): boolean => {
  const decimal = new Decimal(value);
  return decimal.isPositive();
};

/**
 * Check if monetary value is negative
 * @cobolSource Replaces COBOL IF field < ZERO
 */
export const isNegative = (value: string): boolean => {
  const decimal = new Decimal(value);
  return decimal.isNegative();
};

/**
 * Get absolute value
 * @cobolSource Replaces COBOL FUNCTION ABS
 */
export const absoluteValue = (value: string): string => {
  const decimal = new Decimal(value);
  return decimal.abs().toFixed(2);
};

/**
 * Negate monetary value
 * @cobolSource Replaces COBOL COMPUTE field = field * -1
 */
export const negate = (value: string): string => {
  const decimal = new Decimal(value);
  return decimal.negated().toFixed(2);
};

/**
 * Round to nearest cent
 * @cobolSource Replaces COBOL ROUNDED clause
 */
export const roundToCent = (value: string): string => {
  const decimal = new Decimal(value);
  return decimal.toFixed(2, Decimal.ROUND_HALF_UP);
};

/**
 * Format monetary value for display with currency symbol
 * @example formatCurrency('1234.50', 'USD') => '$1,234.50'
 */
export const formatCurrency = (value: string, currency: string = 'USD'): string => {
  const decimal = new Decimal(value);
  const formatted = decimal.toFixed(2);
  
  // Add thousands separators
  const [dollars, cents] = formatted.split('.');
  const dollarsWithCommas = dollars.replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  
  // Add currency symbol
  const symbol = currency === 'USD' ? '$' : currency;
  const isNegative = decimal.isNegative();
  
  if (isNegative) {
    return `-${symbol}${dollarsWithCommas.substring(1)}.${cents}`;
  }
  
  return `${symbol}${dollarsWithCommas}.${cents}`;
};

/**
 * Parse monetary string to remove formatting
 * @example parseCurrency('$1,234.50') => '1234.50'
 */
export const parseCurrency = (value: string): string => {
  // Remove currency symbols, commas, and spaces
  const cleaned = value.replace(/[$,\s]/g, '');
  const decimal = new Decimal(cleaned);
  return decimal.toFixed(2);
};

/**
 * Validate monetary string format
 * @cobolSource Replaces COBOL numeric validation
 */
export const isValidMonetary = (value: string): boolean => {
  try {
    const decimal = new Decimal(value);
    return decimal.isFinite();
  } catch {
    return false;
  }
};

/**
 * Sum array of monetary values
 * @cobolSource Replaces COBOL accumulator logic
 */
export const sumMonetary = (values: string[]): string => {
  let sum = new Decimal(0);
  for (const value of values) {
    sum = sum.plus(new Decimal(value));
  }
  return sum.toFixed(2);
};

/**
 * Calculate average of monetary values
 * @cobolSource Replaces COBOL average calculation
 */
export const averageMonetary = (values: string[]): string => {
  if (values.length === 0) {
    return '0.00';
  }
  const sum = sumMonetary(values);
  return divideMonetary(sum, values.length.toString());
};
