/**
 * Card number masking and tokenization utilities
 * PCI-DSS compliance: Never store or log full card numbers
 * @cobolSource Replaces COBOL card number handling in CARDDAT/CVCRD01Y
 */

import { v4 as uuidv4 } from 'uuid';
import crypto from 'crypto';

/**
 * Mask card number for display (PCI-DSS requirement)
 * Shows first 6 digits (BIN) and last 4 digits
 * @cobolSource Replaces COBOL CARD-NUM PIC X(16) display logic
 * @example maskCardNumber('4000123456789012') => '4000XXXXXX9012'
 */
export const maskCardNumber = (cardNumber: string): string => {
  if (!cardNumber || cardNumber.length < 10) {
    throw new Error('Invalid card number length');
  }

  const first6 = cardNumber.substring(0, 6);
  const last4 = cardNumber.substring(cardNumber.length - 4);
  const maskedMiddle = 'X'.repeat(cardNumber.length - 10);

  return `${first6}${maskedMiddle}${last4}`;
};

/**
 * Generate UUID token for card number (PCI-DSS tokenization)
 * Store token in database instead of actual card number
 * @cobolSource Replaces COBOL CARD-NUM storage in CARDDAT
 */
export const tokenizeCardNumber = (cardNumber: string): string => {
  // In production, use a proper tokenization service (e.g., AWS Payment Cryptography)
  // This is a simplified implementation
  return uuidv4();
};

/**
 * Detokenize card number (requires secure token vault)
 * In production, this would call a tokenization service
 * @cobolSource Replaces COBOL CARD-NUM retrieval from CARDDAT
 */
export const detokenizeCardNumber = async (token: string): Promise<string> => {
  // In production, call tokenization service API
  // This is a placeholder implementation
  throw new Error('Detokenization requires secure token vault integration');
};

/**
 * Extract first 6 digits (BIN) for routing
 * @cobolSource Not in COBOL - new functionality for card network routing
 */
export const extractBin = (cardNumber: string): string => {
  if (!cardNumber || cardNumber.length < 6) {
    throw new Error('Invalid card number length');
  }
  return cardNumber.substring(0, 6);
};

/**
 * Extract last 4 digits for display
 * @cobolSource Not in COBOL - new functionality for PCI-DSS compliance
 */
export const extractLast4 = (cardNumber: string): string => {
  if (!cardNumber || cardNumber.length < 4) {
    throw new Error('Invalid card number length');
  }
  return cardNumber.substring(cardNumber.length - 4);
};

/**
 * Validate card number using Luhn algorithm
 * @cobolSource Replaces COBOL card number validation logic
 */
export const validateCardNumber = (cardNumber: string): boolean => {
  // Remove spaces and dashes
  const cleaned = cardNumber.replace(/[\s-]/g, '');

  // Check if numeric
  if (!/^\d+$/.test(cleaned)) {
    return false;
  }

  // Check length (13-19 digits)
  if (cleaned.length < 13 || cleaned.length > 19) {
    return false;
  }

  // Luhn algorithm
  let sum = 0;
  let isEven = false;

  for (let i = cleaned.length - 1; i >= 0; i--) {
    let digit = parseInt(cleaned.charAt(i), 10);

    if (isEven) {
      digit *= 2;
      if (digit > 9) {
        digit -= 9;
      }
    }

    sum += digit;
    isEven = !isEven;
  }

  return sum % 10 === 0;
};

/**
 * Hash CVV for secure storage (never store plain text)
 * @cobolSource Replaces COBOL CARD-CVV-CD PIC 9(03) storage
 */
export const hashCvv = (cvv: string): string => {
  // Use SHA-256 for one-way hashing
  return crypto.createHash('sha256').update(cvv).digest('hex');
};

/**
 * Verify CVV against stored hash
 * @cobolSource Replaces COBOL CVV comparison logic
 */
export const verifyCvv = (cvv: string, hash: string): boolean => {
  const cvvHash = hashCvv(cvv);
  return cvvHash === hash;
};

/**
 * Identify card brand from BIN
 * @cobolSource Not in COBOL - new functionality
 */
export const identifyCardBrand = (cardNumber: string): string | null => {
  const cleaned = cardNumber.replace(/[\s-]/g, '');

  if (/^4/.test(cleaned)) {
    return 'VISA';
  } else if (/^5[1-5]/.test(cleaned)) {
    return 'MASTERCARD';
  } else if (/^3[47]/.test(cleaned)) {
    return 'AMEX';
  } else if (/^6(?:011|5)/.test(cleaned)) {
    return 'DISCOVER';
  } else if (/^35/.test(cleaned)) {
    return 'JCB';
  } else if (/^30[0-5]/.test(cleaned)) {
    return 'DINERS';
  }

  return null;
};

/**
 * Format card number with spaces for display
 * @example formatCardNumber('4000123456789012') => '4000 1234 5678 9012'
 */
export const formatCardNumber = (cardNumber: string): string => {
  const cleaned = cardNumber.replace(/[\s-]/g, '');
  const groups = cleaned.match(/.{1,4}/g);
  return groups ? groups.join(' ') : cleaned;
};
