/**
 * Prisma client singleton configuration
 * @cobolSource Replaces CICS file control and VSAM dataset connections
 */

import { PrismaClient } from '@prisma/client';
import { logger } from './logger';

/**
 * Prisma client instance
 */
let prisma: PrismaClient | null = null;

/**
 * Get Prisma client singleton
 * @cobolSource Replaces CICS file control table (FCT) initialization
 */
export const getPrismaClient = (): PrismaClient => {
  if (!prisma) {
    prisma = new PrismaClient({
      log: [
        { level: 'query', emit: 'event' },
        { level: 'error', emit: 'event' },
        { level: 'warn', emit: 'event' },
      ],
      errorFormat: 'pretty',
    });

    // Log queries in development
    if (process.env.NODE_ENV !== 'production') {
      prisma.$on('query' as never, (e: any) => {
        logger.debug('Prisma Query', {
          query: e.query,
          params: e.params,
          duration: e.duration,
        });
      });
    }

    // Log errors
    prisma.$on('error' as never, (e: any) => {
      logger.error('Prisma Error', {
        message: e.message,
        target: e.target,
      });
    });

    // Log warnings
    prisma.$on('warn' as never, (e: any) => {
      logger.warn('Prisma Warning', {
        message: e.message,
      });
    });

    logger.info('Prisma client initialized');
  }

  return prisma;
};

/**
 * Disconnect Prisma client
 * @cobolSource Replaces CICS file close operations
 */
export const disconnectPrisma = async (): Promise<void> => {
  if (prisma) {
    await prisma.$disconnect();
    prisma = null;
    logger.info('Prisma client disconnected');
  }
};

/**
 * Health check for database connection
 * @cobolSource Not in COBOL - new functionality for monitoring
 */
export const checkDatabaseHealth = async (): Promise<boolean> => {
  try {
    const client = getPrismaClient();
    await client.$queryRaw`SELECT 1`;
    return true;
  } catch (error) {
    logger.error('Database health check failed', { error });
    return false;
  }
};

/**
 * Execute in transaction
 * @cobolSource Replaces CICS SYNCPOINT logic
 */
export const executeInTransaction = async <T>(
  callback: (tx: PrismaClient) => Promise<T>
): Promise<T> => {
  const client = getPrismaClient();
  return client.$transaction(async (tx) => {
    return callback(tx as PrismaClient);
  });
};

// Export singleton instance
export const prismaClient = getPrismaClient();
