Read @4-3-Account-service.md, @Business_Requirements.md (Account Management section),
@Technical_Analysis_Document.md (COACTVWC and COACTUPC analysis sections).

Generate the complete Account Service at packages/account-service/ replacing 
COBOL programs COACTVWC (view) and COACTUPC (update).

packages/account-service/
+-- src/
¦   +-- app.ts
¦   +-- server.ts
¦   +-- routes/
¦   ¦   +-- account.routes.ts
¦   ¦   +-- customer.routes.ts
¦   +-- controllers/
¦   ¦   +-- account.controller.ts
¦   ¦   +-- customer.controller.ts
¦   +-- services/
¦   ¦   +-- account.service.ts
¦   ¦   +-- customer.service.ts
¦   +-- repositories/
¦   ¦   +-- account.repository.ts
¦   ¦   +-- customer.repository.ts
¦   +-- validators/
¦   ¦   +-- account.validator.ts
¦   ¦   +-- customer.validator.ts
¦   +-- __tests__/
¦       +-- account.service.test.ts
¦       +-- account.routes.test.ts
+-- Dockerfile
+-- package.json
+-- tsconfig.json

REST API endpoints:
- GET    /api/accounts/:accountId              — view account (COACTVWC)
- PUT    /api/accounts/:accountId              — update account (COACTUPC)
- GET    /api/accounts/:accountId/balance      — balance summary
- GET    /api/accounts/:accountId/transactions — paginated, ?startDate=&endDate=&cursor=
- GET    /api/customers/:customerId            — view customer
- PUT    /api/customers/:customerId            — update customer
- GET    /health

Business rules (from COACTUPC COBOL paragraphs):
- accountId: exactly 11 digits (COBOL PIC 9(11))
- creditLimit CANNOT be set below currentBalance — throw BusinessRuleError
- accountStatus transitions: ACTIVE?SUSPENDED allowed; ACTIVE?CLOSED irreversible
- interestRate: 0.00 to 99.99 (COBOL PIC 9(2)V99 COMP-3)
- All monetary fields as NUMERIC(15,2) — return as strings in API
- Write audit log entry on every update (changed fields, old value, new value, userId, timestamp)
- Use optimistic locking (version field) to prevent concurrent update conflicts

Write minimum 12 unit tests including: credit limit violation, invalid status transition,
concurrent update conflict, date range transaction query.