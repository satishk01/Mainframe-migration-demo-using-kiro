/**
 * Cursor-based pagination utilities
 * @cobolSource Replaces COBOL STARTBR/READNEXT/READPREV pagination logic
 */

/**
 * Pagination request parameters
 */
export interface PaginationParams {
  cursor?: string;
  limit?: number;
  direction?: 'forward' | 'backward';
}

/**
 * Pagination response metadata
 */
export interface PaginationMeta {
  hasNextPage: boolean;
  hasPreviousPage: boolean;
  nextCursor: string | null;
  previousCursor: string | null;
  totalCount?: number;
}

/**
 * Paginated response wrapper
 */
export interface PaginatedResponse<T> {
  data: T[];
  meta: PaginationMeta;
}

/**
 * Default pagination limit
 * @cobolSource COBOL programs typically show 7-10 records per screen
 */
export const DEFAULT_PAGE_LIMIT = 10;
export const MAX_PAGE_LIMIT = 100;

/**
 * Parse pagination parameters from request
 * @cobolSource Replaces COBOL screen pagination logic (PF7/PF8)
 */
export const parsePaginationParams = (query: any): PaginationParams => {
  const limit = query.limit ? parseInt(query.limit, 10) : DEFAULT_PAGE_LIMIT;
  const cursor = query.cursor as string | undefined;
  const direction = (query.direction as 'forward' | 'backward') || 'forward';

  // Validate limit
  if (limit < 1 || limit > MAX_PAGE_LIMIT) {
    throw new Error(`Limit must be between 1 and ${MAX_PAGE_LIMIT}`);
  }

  return {
    cursor,
    limit,
    direction,
  };
};

/**
 * Encode cursor (base64 encoding of ID)
 * @cobolSource Not in COBOL - new functionality for stateless pagination
 */
export const encodeCursor = (id: string | number): string => {
  return Buffer.from(String(id)).toString('base64');
};

/**
 * Decode cursor
 * @cobolSource Not in COBOL - new functionality for stateless pagination
 */
export const decodeCursor = (cursor: string): string => {
  try {
    return Buffer.from(cursor, 'base64').toString('utf-8');
  } catch {
    throw new Error('Invalid cursor format');
  }
};

/**
 * Build pagination metadata
 * @cobolSource Replaces COBOL pagination flags (MORE-DATA-FLAG)
 */
export const buildPaginationMeta = <T extends { id?: string | number }>(
  items: T[],
  limit: number,
  totalCount?: number
): PaginationMeta => {
  const hasNextPage = items.length > limit;
  const hasPreviousPage = false; // Determined by presence of cursor in request

  // Remove extra item used for hasNextPage detection
  const dataItems = hasNextPage ? items.slice(0, limit) : items;

  const nextCursor = hasNextPage && dataItems.length > 0
    ? encodeCursor(dataItems[dataItems.length - 1].id!)
    : null;

  return {
    hasNextPage,
    hasPreviousPage,
    nextCursor,
    previousCursor: null,
    totalCount,
  };
};

/**
 * Create paginated response
 * @cobolSource Replaces COBOL screen pagination structure
 */
export const createPaginatedResponse = <T extends { id?: string | number }>(
  items: T[],
  limit: number,
  totalCount?: number
): PaginatedResponse<T> => {
  const meta = buildPaginationMeta(items, limit, totalCount);
  const data = meta.hasNextPage ? items.slice(0, limit) : items;

  return {
    data,
    meta,
  };
};

/**
 * Offset-based pagination (for simple cases)
 * @cobolSource Alternative to cursor-based for smaller datasets
 */
export interface OffsetPaginationParams {
  page: number;
  limit: number;
}

/**
 * Parse offset pagination parameters
 */
export const parseOffsetPaginationParams = (query: any): OffsetPaginationParams => {
  const page = query.page ? parseInt(query.page, 10) : 1;
  const limit = query.limit ? parseInt(query.limit, 10) : DEFAULT_PAGE_LIMIT;

  if (page < 1) {
    throw new Error('Page must be greater than 0');
  }

  if (limit < 1 || limit > MAX_PAGE_LIMIT) {
    throw new Error(`Limit must be between 1 and ${MAX_PAGE_LIMIT}`);
  }

  return { page, limit };
};

/**
 * Calculate offset from page number
 */
export const calculateOffset = (page: number, limit: number): number => {
  return (page - 1) * limit;
};

/**
 * Calculate total pages
 */
export const calculateTotalPages = (totalCount: number, limit: number): number => {
  return Math.ceil(totalCount / limit);
};

/**
 * Offset pagination metadata
 */
export interface OffsetPaginationMeta {
  page: number;
  limit: number;
  totalCount: number;
  totalPages: number;
  hasNextPage: boolean;
  hasPreviousPage: boolean;
}

/**
 * Build offset pagination metadata
 */
export const buildOffsetPaginationMeta = (
  page: number,
  limit: number,
  totalCount: number
): OffsetPaginationMeta => {
  const totalPages = calculateTotalPages(totalCount, limit);

  return {
    page,
    limit,
    totalCount,
    totalPages,
    hasNextPage: page < totalPages,
    hasPreviousPage: page > 1,
  };
};
