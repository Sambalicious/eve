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
 * before RLS is enabled (migration 0016).
 */
const RAW_DATABASE_ALLOWED = [
  "src/db/**",
  "src/auth/**",
  "src/health/**",
  "src/submission/browser-mutex.ts",
]

const LEGACY_RAW_DATABASE = [
]

const RAW_DATABASE_PATTERNS = ["**/db/database.module.js", "**/db/database-token.js", "**/db/create-database.js"]
/** ADR 0012 (SEC-E5-02, SEC-E5-07): only `alert-feed-http.ts` may make HTTP requests in the Stack posts module. */
const ADR_0012 = "ADR 0012: only src/stack-posts/alert-feed-http.ts may make HTTP requests in the Stack posts module."
const HTTP_MODULES = ["undici", "node:http", "node:https", "http", "https", "node:http2", "http2", "node:net", "net", "node:tls", "tls", "axios", "got", "node-fetch"]
/** Subpaths (`undici/lib/fetch`) and the module loader, which can load any of the above by name. */
const HTTP_MODULE_PATTERNS = [...HTTP_MODULES.map((name) => `${name}/*`), "node:module", "module"]
/**
 * Dynamic `import()` (SEC-E5-07). Only a plain string literal starting with
 * "./" or "../" is allowed: a template literal, a computed source or a bare
 * package name is refused, so the import cannot name an HTTP module.
 */
const RESTRICTED_SYNTAX = [
  { selector: "ImportExpression:not([source.type='Literal'][source.value=/^\\.{1,2}\\//])", message: ADR_0012 },
  { selector: "CallExpression[callee.name='require']", message: ADR_0012 },
]
const FETCH_OWNERS = ["globalThis", "global", "window", "self"]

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
  {
    // ESLint flat config replaces a rule per file, so this block repeats the
    // raw-database patterns next to the ADR 0012 paths.
    files: ["src/stack-posts/**/*.ts"],
    ignores: ["src/stack-posts/alert-feed-http.ts", "src/stack-posts/**/*.spec.ts"],
    rules: {
      "no-restricted-globals": ["error", { name: "fetch", message: ADR_0012 }, { name: "XMLHttpRequest", message: ADR_0012 }, { name: "WebSocket", message: ADR_0012 }],
      "no-restricted-properties": ["error", ...FETCH_OWNERS.map((object) => ({ object, property: "fetch", message: ADR_0012 }))],
      "no-restricted-imports": [
        "error",
        {
          paths: HTTP_MODULES.map((name) => ({ name, message: ADR_0012 })),
          patterns: [
            { group: HTTP_MODULE_PATTERNS, message: ADR_0012 },
            {
              group: RAW_DATABASE_PATTERNS,
              message: "Candidate code must not use the raw database. Inject TenantDatabase and use a CandidateTx (architecture r2, Tenancy mechanism 3).",
            },
          ],
        },
      ],
      "no-restricted-syntax": ["error", ...RESTRICTED_SYNTAX],
    },
  },
])
