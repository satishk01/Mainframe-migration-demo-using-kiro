I am modernizing the CardDemo COBOL mainframe application to Node.js/TypeScript.
Read the specification in @4-1-Project Structure and Shared Libraries.md
Read the business requirements in @Business_Requirements.md  
Read the technical analysis in @Technical_Analysis_Document.md

Create the complete monorepo project structure with ALL of the following:

1. Root package.json with npm workspaces pointing to packages/*
2. Root tsconfig.json (strict: true, target: ES2022, module: CommonJS)
3. Root .eslintrc.json (typescript-eslint recommended + no-floating-promises rule)
4. Root jest.config.js (projects for each package, coverage threshold 80%)
5. .nvmrc with value "20"
6. packages/shared/ package with:
   - src/types/index.ts  — TypeScript interfaces for ALL entities:
     IUser, IAccount, ICustomer, ICreditCard, ITransaction, ICategoryBalance
     Each field must have JSDoc @cobolSource comment referencing the COBOL copybook and PIC clause
   - src/errors/AppError.ts — AppError base class, and subclasses:
     ValidationError (400), AuthenticationError (401), AuthorizationError (403),
     NotFoundError (404), ConflictError (409), BusinessRuleError (422)
   - src/middleware/auth.middleware.ts — JWT verification, attaches user to req.user
   - src/middleware/errorHandler.ts — global Express error handler returning RFC 7807 format
   - src/middleware/requestLogger.ts — Winston request logging with correlation ID
   - src/utils/cardMasking.ts — maskCardNumber(), tokenizeCardNumber(), detokenizeCardNumber()
   - src/utils/cobolDate.ts — cobolDateToISO(), isoToCobolDate() (YYYYMMDD ? ISO 8601)
   - src/utils/monetary.ts — toMonetaryString(), addMonetary(), subtractMonetary() using string math
   - src/utils/pagination.ts — cursor-based pagination helpers
   - src/config/database.ts — Prisma client singleton
   - src/config/logger.ts — Winston logger configuration
   - prisma/schema.prisma — Complete Prisma schema from @database/migrations SQL files

Do not generate placeholder or TODO code. Generate complete, working implementations.