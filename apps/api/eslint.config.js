import js from "@eslint/js"
import globals from "globals"
import tseslint from "typescript-eslint"
import { defineConfig, globalIgnores } from "eslint/config"

/**
 * Architecture r2, Tenancy mechanism 3: Candidate code reaches Postgres only
 * through `TenantDatabase` / `CandidateTx`. The raw `DATABASE` handle is for
 * `db/`, auth, the Operator and system modules, shared-data code and
 * `BrowserMutex` (advisory lock only).
 *
 * LEGACY_RAW_DATABASE lists the classes still on the raw handle. Each A1 unit 2
 * commit removes its module group from this list; the list must be empty
 * before RLS is enabled (migration 0014).
 */
const RAW_DATABASE_ALLOWED = [
  "src/db/**",
  "src/auth/**",
  "src/health/**",
  "src/submission/browser-mutex.ts",
]

const LEGACY_RAW_DATABASE = [
  "src/ai/ai-call.repository.ts",
  "src/ai/ai-provider.repository.ts",
  "src/ai/model-gateway.ts",
  "src/answers/approved-answers.repository.ts",
  "src/answers/salary.repository.ts",
  "src/career-profile/career-profile.repository.ts",
  "src/discovery/discovery.repository.ts",
  "src/documents/documents.repository.ts",
  "src/notification/notification-status.service.ts",
  "src/notification/notification.repository.ts",
  "src/records/records.service.ts",
  "src/spend/controls.service.ts",
  "src/spend/spend-ledger.ts",
  "src/submission/sample.repository.ts",
  "src/submission/submission.repository.ts",
  "src/worker/notification-jobs.ts",
]

const RAW_DATABASE_PATTERNS = ["**/db/database.module.js", "**/db/database-token.js", "**/db/create-database.js"]

export default defineConfig([
  globalIgnores(["dist"]),
  {
    files: ["**/*.ts"],
    extends: [js.configs.recommended, tseslint.configs.recommended],
    languageOptions: { ecmaVersion: 2022, globals: globals.node },
  },
  {
    files: ["src/**/*.ts"],
    ignores: [...RAW_DATABASE_ALLOWED, ...LEGACY_RAW_DATABASE, "src/**/*.spec.ts", "src/main.*.ts", "src/app.module.ts", "src/worker/worker.module.ts"],
    rules: {
      "no-restricted-imports": [
        "error",
        {
          patterns: [
            {
              group: RAW_DATABASE_PATTERNS,
              message: "Candidate code must not use the raw database. Inject TenantDatabase and use a CandidateTx (architecture r2, Tenancy mechanism 3).",
            },
          ],
        },
      ],
    },
  },
])
