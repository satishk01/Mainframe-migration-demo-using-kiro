/**
 * Custom error hierarchy for CardDemo application
 * RFC 7807 Problem Details for HTTP APIs
 * @cobolSource Replaces COBOL RESP codes and EIBRESP handling
 */

export class AppError extends Error {
  public readonly statusCode: number;
  public readonly type: string;
  public readonly title: string;
  public readonly detail: string;
  public readonly instance?: string;
  public readonly extensions?: Record<string, unknown>;

  constructor(
    statusCode: number,
    type: string,
    title: string,
    detail: string,
    instance?: string,
    extensions?: Record<string, unknown>
  ) {
    super(detail);
    this.name = this.constructor.name;
    this.statusCode = statusCode;
    this.type = type;
    this.title = title;
    this.detail = detail;
    this.instance = instance;
    this.extensions = extensions;
    Error.captureStackTrace(this, this.constructor);
  }
}

/**
 * 400 Bad Request - Input validation failures
 * @cobolSource Replaces COBOL field validation errors (e.g., COACTUPC validation logic)
 */
export class ValidationError extends AppError {
  constructor(detail: string, instance?: string, validationErrors?: Record<string, string[]>) {
    super(
      400,
      'https://carddemo.example.com/errors/validation-error',
      'Validation Error',
      detail,
      instance,
      { validationErrors }
    );
  }
}

/**
 * 401 Unauthorized - Authentication failures
 * @cobolSource Replaces COSGN00C authentication failures
 */
export class AuthenticationError extends AppError {
  constructor(detail: string = 'Authentication required', instance?: string) {
    super(
      401,
      'https://carddemo.example.com/errors/authentication-error',
      'Authentication Error',
      detail,
      instance
    );
  }
}

/**
 * 403 Forbidden - Authorization failures
 * @cobolSource Replaces COBOL user type checks (ADMIN vs USER)
 */
export class AuthorizationError extends AppError {
  constructor(detail: string = 'Insufficient permissions', instance?: string) {
    super(
      403,
      'https://carddemo.example.com/errors/authorization-error',
      'Authorization Error',
      detail,
      instance
    );
  }
}

/**
 * 404 Not Found - Resource not found
 * @cobolSource Replaces COBOL NOTFND condition (e.g., COACTVWC account not found)
 */
export class NotFoundError extends AppError {
  constructor(resource: string, identifier: string, instance?: string) {
    super(
      404,
      'https://carddemo.example.com/errors/not-found',
      'Resource Not Found',
      `${resource} with identifier '${identifier}' not found`,
      instance,
      { resource, identifier }
    );
  }
}

/**
 * 409 Conflict - Resource already exists
 * @cobolSource Replaces COBOL DUPREC condition (e.g., COUSR01C duplicate user ID)
 */
export class ConflictError extends AppError {
  constructor(resource: string, identifier: string, instance?: string) {
    super(
      409,
      'https://carddemo.example.com/errors/conflict',
      'Resource Conflict',
      `${resource} with identifier '${identifier}' already exists`,
      instance,
      { resource, identifier }
    );
  }
}

/**
 * 422 Unprocessable Entity - Business rule violations
 * @cobolSource Replaces COBOL business logic errors (e.g., COACTUPC credit limit validation)
 */
export class BusinessRuleError extends AppError {
  constructor(rule: string, detail: string, instance?: string) {
    super(
      422,
      'https://carddemo.example.com/errors/business-rule-violation',
      'Business Rule Violation',
      detail,
      instance,
      { rule }
    );
  }
}

/**
 * 500 Internal Server Error - Unexpected errors
 * @cobolSource Replaces COBOL ABEND handling
 */
export class InternalServerError extends AppError {
  constructor(detail: string = 'An unexpected error occurred', instance?: string) {
    super(
      500,
      'https://carddemo.example.com/errors/internal-server-error',
      'Internal Server Error',
      detail,
      instance
    );
  }
}

/**
 * 503 Service Unavailable - External service failures
 * @cobolSource Replaces COBOL file unavailable errors
 */
export class ServiceUnavailableError extends AppError {
  constructor(service: string, instance?: string) {
    super(
      503,
      'https://carddemo.example.com/errors/service-unavailable',
      'Service Unavailable',
      `Service '${service}' is currently unavailable`,
      instance,
      { service }
    );
  }
}
