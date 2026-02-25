/**
 * Request logging middleware with correlation ID
 * @cobolSource Replaces CICS transaction logging and CEDF debugging
 */

import { Request, Response, NextFunction } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { logger } from '../config/logger';

/**
 * Generate or extract correlation ID for request tracing
 */
export const correlationId = (req: Request, res: Response, next: NextFunction): void => {
  const existingId = req.headers['x-correlation-id'] as string;
  const id = existingId || uuidv4();
  
  req.headers['x-correlation-id'] = id;
  res.setHeader('X-Correlation-ID', id);
  
  next();
};

/**
 * Log incoming requests
 */
export const requestLogger = (req: Request, res: Response, next: NextFunction): void => {
  const startTime = Date.now();
  const correlationId = req.headers['x-correlation-id'] as string;

  // Log request
  logger.info('Incoming request', {
    correlationId,
    request: {
      method: req.method,
      url: req.url,
      path: req.path,
      query: req.query,
      headers: {
        'user-agent': req.headers['user-agent'],
        'content-type': req.headers['content-type'],
        'accept': req.headers['accept'],
      },
      ip: req.ip,
      user: req.user?.userId,
    },
  });

  // Capture response
  const originalSend = res.send;
  res.send = function (data): Response {
    const duration = Date.now() - startTime;

    logger.info('Outgoing response', {
      correlationId,
      response: {
        statusCode: res.statusCode,
        duration,
        contentType: res.getHeader('content-type'),
      },
      request: {
        method: req.method,
        url: req.url,
        user: req.user?.userId,
      },
    });

    return originalSend.call(this, data);
  };

  next();
};

/**
 * Log slow requests (> 1 second)
 */
export const slowRequestLogger = (req: Request, res: Response, next: NextFunction): void => {
  const startTime = Date.now();
  const correlationId = req.headers['x-correlation-id'] as string;

  res.on('finish', () => {
    const duration = Date.now() - startTime;
    
    if (duration > 1000) {
      logger.warn('Slow request detected', {
        correlationId,
        duration,
        request: {
          method: req.method,
          url: req.url,
          user: req.user?.userId,
        },
        response: {
          statusCode: res.statusCode,
        },
      });
    }
  });

  next();
};
