/**
 * JWT authentication middleware
 * @cobolSource Replaces COBOL COMMAREA session management and COSGN00C authentication
 */

import { Request, Response, NextFunction } from 'express';
import jwt from 'jsonwebtoken';
import { AuthenticationError, AuthorizationError } from '../errors/AppError';
import { IJwtPayload } from '../types';

// Extend Express Request type
declare global {
  namespace Express {
    interface Request {
      user?: IJwtPayload;
    }
  }
}

/**
 * Verify JWT token and attach user to request
 * @cobolSource Replaces COBOL session validation in COMMAREA
 */
export const authenticate = (req: Request, res: Response, next: NextFunction): void => {
  try {
    // Extract token from Authorization header or httpOnly cookie
    const authHeader = req.headers.authorization;
    const cookieToken = req.cookies?.token;

    let token: string | undefined;

    if (authHeader && authHeader.startsWith('Bearer ')) {
      token = authHeader.substring(7);
    } else if (cookieToken) {
      token = cookieToken;
    }

    if (!token) {
      throw new AuthenticationError('No authentication token provided');
    }

    // Verify token
    const jwtSecret = process.env.JWT_SECRET;
    if (!jwtSecret) {
      throw new Error('JWT_SECRET environment variable not configured');
    }

    const decoded = jwt.verify(token, jwtSecret) as IJwtPayload;

    // Attach user to request
    req.user = decoded;

    next();
  } catch (error) {
    if (error instanceof jwt.TokenExpiredError) {
      next(new AuthenticationError('Token has expired'));
    } else if (error instanceof jwt.JsonWebTokenError) {
      next(new AuthenticationError('Invalid token'));
    } else {
      next(error);
    }
  }
};

/**
 * Require admin user type
 * @cobolSource Replaces COBOL user type check: IF SEC-USR-TYPE = 'A'
 */
export const requireAdmin = (req: Request, res: Response, next: NextFunction): void => {
  try {
    if (!req.user) {
      throw new AuthenticationError('Authentication required');
    }

    if (req.user.userType !== 'A') {
      throw new AuthorizationError('Admin privileges required');
    }

    next();
  } catch (error) {
    next(error);
  }
};

/**
 * Require regular user or admin
 * @cobolSource Replaces COBOL user type check: IF SEC-USR-TYPE = 'U' OR 'A'
 */
export const requireUser = (req: Request, res: Response, next: NextFunction): void => {
  try {
    if (!req.user) {
      throw new AuthenticationError('Authentication required');
    }

    if (req.user.userType !== 'U' && req.user.userType !== 'A') {
      throw new AuthorizationError('User privileges required');
    }

    next();
  } catch (error) {
    next(error);
  }
};

/**
 * Generate JWT token
 * @cobolSource Replaces COBOL session initialization in COMMAREA
 */
export const generateToken = (userId: string, userType: 'A' | 'U'): string => {
  const jwtSecret = process.env.JWT_SECRET;
  if (!jwtSecret) {
    throw new Error('JWT_SECRET environment variable not configured');
  }

  const expiresIn = process.env.JWT_EXPIRES_IN || '8h';

  const payload: Omit<IJwtPayload, 'iat' | 'exp'> = {
    userId,
    userType,
  };

  return jwt.sign(payload, jwtSecret, { expiresIn });
};

/**
 * Verify token without throwing (for optional authentication)
 */
export const optionalAuthenticate = (req: Request, res: Response, next: NextFunction): void => {
  try {
    const authHeader = req.headers.authorization;
    const cookieToken = req.cookies?.token;

    let token: string | undefined;

    if (authHeader && authHeader.startsWith('Bearer ')) {
      token = authHeader.substring(7);
    } else if (cookieToken) {
      token = cookieToken;
    }

    if (token) {
      const jwtSecret = process.env.JWT_SECRET;
      if (jwtSecret) {
        const decoded = jwt.verify(token, jwtSecret) as IJwtPayload;
        req.user = decoded;
      }
    }

    next();
  } catch (error) {
    // Ignore errors for optional authentication
    next();
  }
};
