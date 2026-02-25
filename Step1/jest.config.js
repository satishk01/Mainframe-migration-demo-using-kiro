/** @type {import('jest').Config} */
module.exports = {
  projects: [
    '<rootDir>/packages/shared',
    '<rootDir>/packages/auth-service',
    '<rootDir>/packages/account-service',
    '<rootDir>/packages/card-service',
    '<rootDir>/packages/transaction-service',
    '<rootDir>/packages/user-admin-service',
    '<rootDir>/packages/batch-service'
  ],
  collectCoverageFrom: [
    'packages/*/src/**/*.ts',
    '!packages/*/src/**/*.d.ts',
    '!packages/*/src/**/__tests__/**',
    '!packages/*/src/**/index.ts'
  ],
  coverageThreshold: {
    global: {
      branches: 80,
      functions: 80,
      lines: 80,
      statements: 80
    }
  },
  coverageDirectory: '<rootDir>/coverage',
  testMatch: [
    '**/__tests__/**/*.test.ts',
    '**/?(*.)+(spec|test).ts'
  ],
  testPathIgnorePatterns: [
    '/node_modules/',
    '/dist/'
  ],
  verbose: true
};
