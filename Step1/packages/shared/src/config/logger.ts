/**
 * Winston logger configuration
 * Structured JSON logging for CloudWatch
 * @cobolSource Replaces CICS WRITEQ TD (transient data) logging
 */

import winston from 'winston';

/**
 * Log levels
 */
const levels = {
  error: 0,
  warn: 1,
  info: 2,
  http: 3,
  debug: 4,
};

/**
 * Determine log level based on environment
 */
const level = (): string => {
  const env = process.env.NODE_ENV || 'development';
  const isDevelopment = env === 'development';
  return isDevelopment ? 'debug' : 'info';
};

/**
 * Define log colors for console output
 */
const colors = {
  error: 'red',
  warn: 'yellow',
  info: 'green',
  http: 'magenta',
  debug: 'blue',
};

winston.addColors(colors);

/**
 * Console format for development
 */
const consoleFormat = winston.format.combine(
  winston.format.timestamp({ format: 'YYYY-MM-DD HH:mm:ss:ms' }),
  winston.format.colorize({ all: true }),
  winston.format.printf((info) => {
    const { timestamp, level, message, ...meta } = info;
    const metaString = Object.keys(meta).length ? JSON.stringify(meta, null, 2) : '';
    return `${timestamp} [${level}]: ${message} ${metaString}`;
  })
);

/**
 * JSON format for production (CloudWatch)
 */
const jsonFormat = winston.format.combine(
  winston.format.timestamp(),
  winston.format.errors({ stack: true }),
  winston.format.json()
);

/**
 * Transports configuration
 */
const transports: winston.transport[] = [
  // Console transport
  new winston.transports.Console({
    format: process.env.NODE_ENV === 'production' ? jsonFormat : consoleFormat,
  }),
];

// Add file transports in development
if (process.env.NODE_ENV !== 'production') {
  transports.push(
    new winston.transports.File({
      filename: 'logs/error.log',
      level: 'error',
      format: jsonFormat,
    }),
    new winston.transports.File({
      filename: 'logs/combined.log',
      format: jsonFormat,
    })
  );
}

/**
 * Create Winston logger instance
 * @cobolSource Replaces CICS WRITEQ TD and EXEC CICS WRITE OPERATOR
 */
export const logger = winston.createLogger({
  level: level(),
  levels,
  transports,
  exitOnError: false,
});

/**
 * Log with correlation ID
 * @cobolSource Not in COBOL - new functionality for distributed tracing
 */
export const logWithCorrelation = (
  level: string,
  message: string,
  correlationId: string,
  meta?: Record<string, unknown>
): void => {
  logger.log(level, message, {
    correlationId,
    ...meta,
  });
};

/**
 * Log COBOL program execution (for migration tracking)
 * @cobolSource Tracks execution of modernized COBOL programs
 */
export const logCobolProgram = (
  programName: string,
  operation: string,
  meta?: Record<string, unknown>
): void => {
  logger.info('COBOL program execution', {
    cobolProgram: programName,
    operation,
    ...meta,
  });
};

/**
 * Log database operation
 * @cobolSource Replaces CICS file control logging
 */
export const logDatabaseOperation = (
  operation: string,
  table: string,
  duration?: number,
  meta?: Record<string, unknown>
): void => {
  logger.debug('Database operation', {
    operation,
    table,
    duration,
    ...meta,
  });
};

/**
 * Log authentication event
 * @cobolSource Replaces COBOL security logging
 */
export const logAuthEvent = (
  event: string,
  userId: string,
  success: boolean,
  meta?: Record<string, unknown>
): void => {
  logger.info('Authentication event', {
    event,
    userId,
    success,
    ...meta,
  });
};

/**
 * Log business transaction
 * @cobolSource Replaces COBOL transaction logging
 */
export const logBusinessTransaction = (
  transactionType: string,
  amount: string,
  accountId: string,
  meta?: Record<string, unknown>
): void => {
  logger.info('Business transaction', {
    transactionType,
    amount,
    accountId,
    ...meta,
  });
};

/**
 * Create child logger with default metadata
 */
export const createChildLogger = (defaultMeta: Record<string, unknown>): winston.Logger => {
  return logger.child(defaultMeta);
};

// Export default logger
export default logger;
