Read @4-2-Auth-Service.md, @Business_Requirements.md (Authentication section), 
@Technical_Analysis_Document.md (COSGN00C analysis section).

Generate the complete Auth Service at packages/auth-service/ implementing EXACTLY 
the business logic from COBOL program COSGN00C (transaction CC00).

Required files with COMPLETE implementations (no TODOs):

packages/auth-service/
+-- src/
¦   +-- app.ts                    — Express app, middleware chain, route mounting
¦   +-- server.ts                 — HTTP server start, graceful shutdown
¦   +-- routes/auth.routes.ts     — POST /login, POST /logout, POST /refresh, GET /me, GET /health
¦   +-- controllers/
¦   ¦   +-- auth.controller.ts    — thin controller, delegates to service
¦   +-- services/
¦   ¦   +-- auth.service.ts       — login(), logout(), refreshToken(), validateToken()
¦   +-- repositories/
¦   ¦   +-- user.repository.ts    — findByUserId(), updateFailedAttempts(), lockAccount()
¦   +-- validators/
¦   ¦   +-- auth.validator.ts     — LoginRequestSchema (userId max 8 chars, password max 8 chars)
¦   +-- middleware/
¦   ¦   +-- rateLimiter.ts        — 10 requests/minute per IP on /login
¦   +-- __tests__/
¦       +-- auth.service.test.ts  — unit tests with mocked repository
¦       +-- auth.routes.test.ts   — integration tests with Supertest
+-- Dockerfile                    — multi-stage, non-root, HEALTHCHECK
+-- package.json
+-- tsconfig.json

Business rules to enforce (from COSGN00C):
- userId: alphanumeric, 1-8 chars (COBOL PIC X(8))
- password: 1-8 chars (COBOL PIC X(8)), compared after bcrypt
- Max 3 failed attempts ? account locked (COBOL: WS-FAILED-SIGNIN-COUNT)
- userType 'A' = admin, 'U' = back-office user (COBOL: SEC-USR-TYPE)
- JWT payload: { userId, userType, sessionId }
- JWT expiry: 8 hours (typical mainframe shift)

Write minimum 10 unit tests covering: happy path, wrong password, lockout, expired token.