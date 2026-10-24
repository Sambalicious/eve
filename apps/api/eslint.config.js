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
 * before RLS is enabled (migration 0017).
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
const RAW_DATABASE_RULE = {
  group: RAW_DATABASE_PATTERNS,
  message: "Candidate code must not use the raw database. Inject TenantDatabase and use a CandidateTx (architecture r2, Tenancy mechanism 3).",
}

/**
 * EPIC-0002 A2 (architecture r1/r4 Worker job scoping): pg-boss is the shared
 * queue. Only JobQueue and CandidateJobRunner hold it, the api's send-only
 * sample client writes into it inside the approval transaction, and db/ installs
 * its schema. Everything else sends through JobQueue.sendShared /
 * sendForCandidate, and only CandidateJobRunner registers a Candidate handler
 * (pg-boss is a #private field on JobQueue; see LOADER_SYNTAX and CLAIM_SYNTAX).
 */
const PG_BOSS_ALLOWED = ["src/db/**", "src/worker/job-queue.ts", "src/worker/candidate-job-runner.ts", "src/submission/sample-submission-queue.ts"]
const PG_BOSS_PATH = {
  name: "pg-boss",
  message: "Candidate code must not use the shared queue directly. Send through JobQueue.sendShared or sendForCandidate; register Candidate handlers with CandidateJobRunner.work (EPIC-0002 A2).",
}
const RAW_BOSS_ALLOWED = ["src/worker/job-queue.ts", "src/worker/candidate-job-runner.ts"]
const RAW_BOSS_MESSAGE = "Only JobQueue and CandidateJobRunner use pg-boss directly; register Candidate handlers with CandidateJobRunner.work (EPIC-0002 A2)."
/** Kept as a belt to the #private field (F-SEC-02): the old public name stays refused in every spelling lint can see. */
const RAW_BOSS_SYNTAX = [
  { selector: "MemberExpression[property.name='rawBoss']", message: RAW_BOSS_MESSAGE },
  { selector: "ObjectPattern > Property[key.name='rawBoss']", message: RAW_BOSS_MESSAGE },
  { selector: "ObjectPattern > Property[key.value='rawBoss']", message: RAW_BOSS_MESSAGE },
  { selector: "MemberExpression[computed=true][property.value='rawBoss']", message: RAW_BOSS_MESSAGE },
  { selector: "MemberExpression[computed=true][property.quasis.0.value.cooked='rawBoss']", message: RAW_BOSS_MESSAGE },
]

/**
 * F-SEC-02: a dynamic import() escapes no-restricted-imports (pg-boss, the raw
 * database), and a computed source cannot be checked at all. src/ has no
 * dynamic import, so every one is refused outside src/db and the specs.
 */
const DYNAMIC_IMPORT_SYNTAX = [
  {
    selector: "ImportExpression",
    message: "Use a static import: a dynamic import() bypasses the raw database and shared queue rules (EPIC-0002 A2).",
  },
]

/**
 * F-SEC-02 recheck: `createRequire`, `require` and `process.getBuiltinModule`
 * load pg-boss or the raw database without an import statement, so the static
 * import rules never see them. src/ needs no module loader outside src/db.
 * `rawBoss` is gone: pg-boss is a #private field on JobQueue, which closes
 * `Reflect.get` and variable-key access structurally.
 */
const LOADER_MESSAGE = "A module loader (node:module, require, process.getBuiltinModule) bypasses the raw database and shared queue rules. Use a static import (EPIC-0002 A2)."
const MODULE_SOURCE = "/^(node:)?module(\\/.*)?$/"
const LOADER_SYNTAX = [
  { selector: `ImportDeclaration[source.value=${MODULE_SOURCE}]`, message: LOADER_MESSAGE },
  { selector: `ExportNamedDeclaration[source.value=${MODULE_SOURCE}]`, message: LOADER_MESSAGE },
  { selector: `ExportAllDeclaration[source.value=${MODULE_SOURCE}]`, message: LOADER_MESSAGE },
  { selector: `TSImportType[argument.literal.value=${MODULE_SOURCE}]`, message: LOADER_MESSAGE },
  // Spelled differently from ADR 0012's require selector: no-restricted-syntax keys by selector, so an equal one would replace its message.
  { selector: "CallExpression[callee.type='Identifier'][callee.name='require']", message: LOADER_MESSAGE },
  { selector: "MemberExpression[property.name=/^(createRequire|getBuiltinModule)$/]", message: LOADER_MESSAGE },
  { selector: "MemberExpression[computed=true][property.value=/^(createRequire|getBuiltinModule)$/]", message: LOADER_MESSAGE },
]
/** Only candidate-job-runner.ts claims the Candidate handler registration (job-queue.ts, claimCandidateWorker). */
const CLAIM_MESSAGE = "Only CandidateJobRunner claims the Candidate worker registration; register Candidate handlers with CandidateJobRunner.work (EPIC-0002 A2)."
const CLAIM_SYNTAX = [
  { selector: "ImportSpecifier[imported.name='claimCandidateWorker']", message: CLAIM_MESSAGE },
  { selector: "ExportSpecifier[local.name='claimCandidateWorker']", message: CLAIM_MESSAGE },
  { selector: "MemberExpression[property.name='claimCandidateWorker']", message: CLAIM_MESSAGE },
  { selector: "MemberExpression[computed=true][property.value='claimCandidateWorker']", message: CLAIM_MESSAGE },
]

/**
 * C36 (architecture r4 Tenancy 2a): only the access-request module, the sender's
 * installation outbox (access-request rendering and status counts) and the
 * access-request retention jobs open the installation scope.
 */
const INSTALLATION_SCOPE_ALLOWED = ["src/db/**", "src/access-request/**", "src/notification/access-request-outbox.repository.ts", "src/worker/access-request-jobs.ts"]
const INSTALLATION_SCOPE_SYNTAX = [
  {
    selector: "MemberExpression[property.name='forInstallation']",
    message: "Only the access-request module, its sender outbox and its retention jobs may open the installation scope (C36, architecture r4 Tenancy 2a).",
  },
]
/**
 * ADR 0012 (SEC-E5-02, SEC-E5-07, SEC-E5F-01, CR-E5F-04): only `alert-feed-http.ts` may make network
 * requests in the Stack posts module. The ADR lists this target rule set and states that it is
 * defence in depth, not a sandbox: aliasing it cannot see stays a code review item.
 */
const ADR_0012 = "ADR 0012: only src/stack-posts/alert-feed-http.ts may make HTTP requests in the Stack posts module."
const NETWORK_MODULES = ["undici", "http", "https", "http2", "net", "tls", "dns", "dgram", "child_process", "worker_threads", "module"]
const LIBRARY_MODULES = ["axios", "got", "node-fetch"]
const HTTP_MODULES = [...NETWORK_MODULES.flatMap((name) => [name, `node:${name}`]), ...LIBRARY_MODULES]
/** Subpaths (`undici/lib/fetch`, `dns/promises`) and other modules' HTTP clients. The module's own client stays importable as `./`. */
const HTTP_MODULE_PATTERNS = [...HTTP_MODULES.map((name) => `${name}/*`), "**/sources/board-http*", "**/alert-feed-http*", "!./alert-feed-http.js", "!./alert-feed-http.provider.js"]
/** Any path that reaches into `node_modules`, relative or not. */
const NODE_MODULES_PATH = "node_modules"
const GLOBAL_OBJECTS = ["globalThis", "global", "window", "self"]
const GLOBAL_OBJECT_NAME = `/^(${GLOBAL_OBJECTS.join("|")})$/`
/**
 * Dynamic `import()` (SEC-E5-07): only a plain string literal starting with "./" or "../" and not
 * containing `node_modules`. `require`, `Reflect.get`/`apply`/`construct`, and any variable,
 * parameter default or assignment taken from a global object (`const g = globalThis`, including
 * destructuring) are refused (SEC-E5F-01).
 */
const RESTRICTED_SYNTAX = [
  { selector: "ImportExpression:not([source.type='Literal'][source.value=/^\\.{1,2}\\//])", message: ADR_0012 },
  { selector: `ImportExpression[source.value=/${NODE_MODULES_PATH}/]`, message: ADR_0012 },
  { selector: "CallExpression[callee.name='require']", message: ADR_0012 },
  { selector: "MemberExpression[object.name='Reflect'][property.name=/^(get|apply|construct)$/]", message: ADR_0012 },
  { selector: `VariableDeclarator[init.type='Identifier'][init.name=${GLOBAL_OBJECT_NAME}]`, message: ADR_0012 },
  { selector: `AssignmentPattern[right.type='Identifier'][right.name=${GLOBAL_OBJECT_NAME}]`, message: ADR_0012 },
  { selector: `AssignmentExpression[right.type='Identifier'][right.name=${GLOBAL_OBJECT_NAME}]`, message: ADR_0012 },
]
const RESTRICTED_PROPERTIES = [
  ...GLOBAL_OBJECTS.map((object) => ({ object, property: "fetch", message: ADR_0012 })),
  ...["getBuiltinModule", "binding", "dlopen"].map((property) => ({ object: "process", property, message: ADR_0012 })),
]

export default defineConfig([
  globalIgnores(["dist"]),
  {
    files: ["**/*.ts"],
    extends: [js.configs.recommended, tseslint.configs.recommended],
    languageOptions: { ecmaVersion: 2022, globals: globals.node },
  },
  {
    // Raw database and shared queue imports. Files allowed one but not the other get their own block below.
    files: ["src/**/*.ts"],
    ignores: [...RAW_DATABASE_ALLOWED, ...LEGACY_RAW_DATABASE, ...PG_BOSS_ALLOWED, "src/**/*.spec.ts", "src/main.*.ts", "src/app.module.ts", "src/worker/worker.module.ts"],
    rules: { "no-restricted-imports": ["error", { paths: [PG_BOSS_PATH], patterns: [RAW_DATABASE_RULE] }] },
  },
  {
    // PG_BOSS_ALLOWED files outside RAW_DATABASE_ALLOWED: the raw database rule only.
    files: PG_BOSS_ALLOWED.filter((file) => !file.startsWith("src/db/")),
    rules: { "no-restricted-imports": ["error", { patterns: [RAW_DATABASE_RULE] }] },
  },
  {
    // RAW_DATABASE_ALLOWED files outside PG_BOSS_ALLOWED: the shared queue rule only.
    files: RAW_DATABASE_ALLOWED.filter((file) => !file.startsWith("src/db/")),
    ignores: ["src/**/*.spec.ts"],
    rules: { "no-restricted-imports": ["error", { paths: [PG_BOSS_PATH] }] },
  },
  {
    files: ["src/**/*.ts"],
    ignores: [...INSTALLATION_SCOPE_ALLOWED, ...RAW_BOSS_ALLOWED, "src/**/*.spec.ts"],
    rules: { "no-restricted-syntax": ["error", ...INSTALLATION_SCOPE_SYNTAX, ...RAW_BOSS_SYNTAX, ...DYNAMIC_IMPORT_SYNTAX, ...LOADER_SYNTAX, ...CLAIM_SYNTAX] },
  },
  {
    // ESLint flat config replaces a rule per file: the installation-scope allow list keeps the queue rules.
    files: INSTALLATION_SCOPE_ALLOWED.filter((file) => !file.startsWith("src/db/")),
    ignores: [...RAW_BOSS_ALLOWED, "src/**/*.spec.ts"],
    rules: { "no-restricted-syntax": ["error", ...RAW_BOSS_SYNTAX, ...DYNAMIC_IMPORT_SYNTAX, ...LOADER_SYNTAX, ...CLAIM_SYNTAX] },
  },
  {
    files: ["src/worker/job-queue.ts"],
    rules: { "no-restricted-syntax": ["error", ...INSTALLATION_SCOPE_SYNTAX, ...DYNAMIC_IMPORT_SYNTAX, ...LOADER_SYNTAX, ...CLAIM_SYNTAX] },
  },
  {
    // The one claimant of the Candidate worker registration.
    files: ["src/worker/candidate-job-runner.ts"],
    rules: { "no-restricted-syntax": ["error", ...INSTALLATION_SCOPE_SYNTAX, ...DYNAMIC_IMPORT_SYNTAX, ...LOADER_SYNTAX] },
  },
  {
    // ESLint flat config replaces a rule per file, so this block repeats the
    // raw-database patterns next to the ADR 0012 paths, and the installation-scope
    // syntax next to the ADR 0012 syntax.
    files: ["src/stack-posts/**/*.ts"],
    ignores: ["src/stack-posts/alert-feed-http.ts", "src/stack-posts/**/*.spec.ts"],
    rules: {
      "no-restricted-globals": ["error", ...["fetch", "XMLHttpRequest", "WebSocket", "EventSource", "eval"].map((name) => ({ name, message: ADR_0012 }))],
      "no-restricted-properties": ["error", ...RESTRICTED_PROPERTIES],
      "no-restricted-imports": [
        "error",
        {
          paths: [...HTTP_MODULES.map((name) => ({ name, message: ADR_0012 })), PG_BOSS_PATH],
          patterns: [
            { group: HTTP_MODULE_PATTERNS, message: ADR_0012 },
            RAW_DATABASE_RULE,
            { regex: NODE_MODULES_PATH, message: ADR_0012 },
          ],
        },
      ],
      "no-restricted-syntax": ["error", ...RESTRICTED_SYNTAX, ...INSTALLATION_SCOPE_SYNTAX, ...RAW_BOSS_SYNTAX, ...DYNAMIC_IMPORT_SYNTAX, ...LOADER_SYNTAX, ...CLAIM_SYNTAX],
      "no-eval": "error",
      "no-implied-eval": "error",
      "no-new-func": "error",
    },
  },
])
