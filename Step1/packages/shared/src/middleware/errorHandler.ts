/**
 * Global Express error handler
 * Returns RFC 7807 Problem Details format
 * @cobolSource Replaces COBOL error handling paragraphs (e.g., SEND-PLAIN-TEXT, SEND-LONG-TEXT)
 */

import { Request, Response, NextFunction } from 'express';
import { AppError } from '../errors/AppError';
import { logger } from '../config/logger';

/**
 * RFC 7807 Problem Details response structure
 */
interface ProblemDetails {
  type: string;
  title: string;
  status: number;
  detail: string;
  instance?: string;
  [key: string]: unknown;
}

/**
 * Global error handler middleware
 * Must be registered last in Express middleware chain
 */
export const errorHandler = (
  err: Error,
  req: Request,
  res: Response,
  // eslint-disable-next-line @typescript-eslint/no-unused-vars
  next: NextFunction
): void => {
  // Log error with correlation ID
  const correlationId = req.headers['x-correlation-id'] as string || 'unknown';
  
  logger.error('Request error', {
    correlationId,
    error: {
      name: err.name,
      message: err.message,
      stack: err.stack,
    },
    request: {
      method: req.method,
      url: req.url,
      headers: req.headers,
      body: req.body,
      user: req.user,
    },
  });

  // Handle AppError instances (known errors)
  if (err instanceof AppError) {
    const problemDetails: ProblemDetails = {
      type: err.type,
      title: err.title,
      status: err.statusCode,
      detail: err.detail,
      instance: err.instance || req.url,
      correlationId,
    };

    // Add any extensions
    if (err.extensions) {
      Object.assign(problemDetails, err.extensions);
    }

    res.status(err.statusCode).json(problemDetails);
    return;
  }

  // Handle Prisma errors
  if (err.name === 'PrismaClientKnownRequestError') {
    const prismaError = err as any;
    
    if (prismaError.code === 'P2002') {
      // Unique constraint violation
      const problemDetails: ProblemDetails = {
        type: 'https://carddemo.example.com/errors/conflict',
        title: 'Resource Conflict',
        status: 409,
        detail: 'A resource with this identifier already exists',
        instance: req.url,
        correlationId,
        prismaCode: prismaError.code,
      };
      res.status(409).json(problemDetails);
      return;
    }

    if (prismaError.code === 'P2025') {
      // Record not found
      const problemDetails: ProblemDetails = {
        type: 'https://carddemo.example.com/errors/not-found',
        title: 'Resource Not Found',
        status: 404,
        detail: 'The requested resource was not found',
        instance: req.url,
        correlationId,
        prismaCode: prismaError.code,
      };
      res.status(404).json(problemDetails);
      return;
    }
  }

  // Handle validation errors from Zod
  if (err.name === 'ZodError') {
    const zodError = err as any;
    const problemDetails: ProblemDetails = {
      type: 'https://carddemo.example.com/errors/validation-error',
      title: 'Validation Error',
      status: 400,
      detail: 'Request validation failed',
      instance: req.url,
      correlationId,
      validationErrors: zodError.errors,
    };
    res.status(400).json(problemDetails);
    return;
  }

  // Handle unknown errors (500 Internal Server Error)
  const problemDetails: ProblemDetails = {
    type: 'https://carddemo.example.com/errors/internal-server-error',
    title: 'Internal Server Error',
    status: 500,
    detail: process.env.NODE_ENV === 'production' 
      ? 'An unexpected error occurred' 
      : err.message,
    instance: req.url,
    correlationId,
  };

  // Include stack trace in development
  if (process.env.NODE_ENV !== 'production') {
    problemDetails.stack = err.stack;
  }

  res.status(500).json(problemDetails);
};

/**
 * 404 Not Found handler for unmatched routes
 */
export const notFoundHandler = (req: Request, res: Response): void => {
  const correlationId = req.headers['x-correlation-id'] as string || 'unknown';
  
  const problemDetails: ProblemDetails = {
    type: 'https://carddemo.example.com/errors/not-found',
    title: 'Route Not Found',
    status: 404,
    detail: `Route ${req.method} ${req.url} not found`,
    instance: req.url,
    correlationId,
  };

  res.status(404).json(problemDetails);
};
