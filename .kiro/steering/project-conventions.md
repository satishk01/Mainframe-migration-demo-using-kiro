# CardDemo Modernization - Project Conventions

## Tech Stack
- Runtime: Node.js 20 LTS
- Language: TypeScript 5.x (strict mode enabled)
- Framework: Express.js 4.x
- ORM: Prisma with Aurora PostgreSQL
- Validation: Zod for all request/response schemas
- Auth: JWT (jsonwebtoken) with httpOnly cookies
- Logging: Winston with JSON structured output
- Testing: Jest + Supertest (80% coverage minimum)
- Container: Docker multi-stage builds, non-root user

## Folder Structure Convention
All services live under /packages/<service-name>/src/
  - routes/       ? Express route definitions
  - controllers/  ? Request/response handling only
  - services/     ? Business logic (no Express dependencies)
  - repositories/ ? All Prisma/DB calls
  - validators/   ? Zod schemas
  - middleware/   ? Express middleware
  - types/        ? TypeScript interfaces
  - __tests__/    ? Unit tests co-located with source

## Coding Rules
- No business logic in controllers
- No DB calls outside repositories
- All monetary values use string representation in API (never float)
- All dates in ISO 8601 format in API
- Every function must have JSDoc with @cobolSource tag referencing original COBOL program
- Error responses follow RFC 7807 (Problem Details)