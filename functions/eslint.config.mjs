import tseslint from 'typescript-eslint';

export default tseslint.config(
  { ignores: ['lib/**', 'dist/**'] },
  {
    files: ['src/**/*.ts', 'test/**/*.ts'],
    extends: tseslint.configs.recommendedTypeChecked,
    languageOptions: {
      parserOptions: {
        projectService: true,
        tsconfigRootDir: import.meta.dirname,
      },
    },
    rules: {
      '@typescript-eslint/no-floating-promises': ['error', { ignoreVoid: false }],
    },
  },
  {
    files: ['src/game_rules.ts'],
    rules: {
      'no-restricted-imports': ['error', {
        patterns: [{
          group: ['firebase-admin', 'firebase-admin/*', 'firebase-functions', 'firebase-functions/*'],
          message: 'Keep game rules independent from Firebase.',
        }],
      }],
    },
  },
  {
    files: ['test/**/*.ts'],
    rules: {
      // Node's test runner owns the promises returned by test registration.
      '@typescript-eslint/no-floating-promises': ['error', { ignoreVoid: true }],
    },
  },
);
