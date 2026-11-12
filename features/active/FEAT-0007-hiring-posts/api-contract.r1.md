# EPIC-0007 API contract handoff: Hiring posts (r1)

Owner: Backend Engineer (contract task). Status: Phase 2 and Phase 1 are built (Phase 1 head `412ee14`, contract v1.19.0). Phase 3 in this revision is final for Frontend, DevOps, Security and QA, except the Phase 3 Gherkin responsibility map, which is pending Gherkin r4.

## r1 changes

Inputs: `architecture.r2.md` (authoritative for Phase 3), `prd.r2.md` (AC 6.3, 6.5, 6.6, 7.5, 9.1, 9.2), `owner-decisions.md` D12 to D16, and `code-review-phase1.md` CR-P1-03. Existing schemas and code were re-read at the Phase 1 head with `git -C …/epic-0007-p1 show HEAD:<path>` (HEAD `412ee14`): `packages/contracts/src/{stack-posts,stack-search-links}.ts`, `apps/api/src/stack-posts/{stack-posts.controller,stack-posts.service,stack-posts.repository,stack-posts-summary,field-errors}.ts`, `apps/api/src/http/api-exception.ts`, `apps/api/src/db/migrations/index.ts`. `origin/main` is at `6ce2123`; its last migration is `0020-role-relevance`.

Everything not listed here is unchanged from `api-contract.md`. Phase 2 is unchanged.

1. **Phase 1, CR-P1-03.** "Query construction" now records the built rule: the builder strips `"` from every term and phrase and drops a term left blank (threat model SEC-E7-04 / P1-2), and only own keys of the phrase table are read. For valid input the output is byte-identical to r0. The Phase 1 version is fixed at **v1.19.0** (as built).
2. **Phase 3, per-Candidate verification (D14, D16).** New Candidate table `hiring_feed_verification` (one row per Candidate, forced RLS). No backfill. Hiring code never reads the shared `alert_feed_verification` row and never calls `isOperator()`.
3. **`GET /v1/stack-posts/hiring-feeds`** returns `{ verification: alertFeedVerificationSchema | null, feeds, limit, globalPaused }` for the session Candidate. `hiringFeedsVerificationSchema` and `canRecordVerification` are withdrawn. **Superseded in part by EPIC-0008 v1.22.0 r2 (OWN-1):** `globalPaused: boolean` (the global pause flag only, read in the Candidate's scope) was added after this revision; the examples and field list below predate it. Source of truth: EPIC-0008 `api-contract.md` "`GET /v1/stack-posts/hiring-feeds` (r2: field added, OWN-1)".
4. **New `PUT /v1/stack-posts/hiring-feeds/verification`** (`HIRING_FEED_VERIFICATION_PATH`): session and CSRF, any Candidate, body `alertFeedVerificationRequestSchema`, all field errors at once through `verificationFieldErrors`, upsert of the caller's own row, returns `HiringAlertFeedsResponse`. No delete route.
5. **`POST /v1/stack-posts/hiring-feeds`** check order: body → `409 alert_feeds_not_verified` (the caller has no own record) → `limit_reached` → `duplicate` → `in_other_list` → fetch → locked re-check in the same order. The locked insert first takes a per-Candidate transaction advisory lock, then reads the caller's own verification row.
6. **`POST /v1/stack-posts/alert-feeds` (EPIC-0005)** also takes the per-Candidate advisory lock first, then keeps `alert_feed_verification FOR UPDATE`. Responses unchanged apart from `in_other_list` (as r0).
7. **Scheduled read** runs per active Candidate (`tenant.eachCandidate`), gated by each Candidate's own record.
8. **Daily summary**: the "Hiring posts" part and count are gated by the summary Candidate's own record, independent of the shared Stack posts record.
9. **Migration** `NNNN-hiring-posts` has four tables; expect `0021` (after `0020-role-relevance` on `main`).
10. **Contract version**: Phase 3 takes the next minor after v1.19.0 at merge (expect v1.20.0).
11. **Authorization summary, backend risks, changelog, TL;DR** updated. The Phase 3 rows of the Gherkin responsibility map are pending Gherkin r4.

Grounding: `origin/main` at `c01f56b` (local `main` is behind and was not used), read with `git show`:

- `packages/contracts/src/{stack-search-links,stack-posts,discovery,session,errors}.ts`
- `apps/api/src/stack-posts/*`, `apps/api/src/discovery/discovery.controller.ts`, `discovery.service.ts`, `application-url.ts`, `apps/api/src/http/api-exception.ts`, `api-exception.filter.ts`, `apps/api/src/auth/auth.guard.ts`
- The 13 Role family keys are from `epic-0006/role-relevance` at `b6d57e9` (`packages/contracts/src/discovery.ts`).

Binding inputs: `architecture.r1.md`, `owner-decisions.md` (D1 to D9), `prd.md`, `design-spec.md`, `copy-deck.md`, and `gherkin/*.feature` r1 (SHA-256 prefixes: check-this-job `5ff1dcf77576`, daily-summary-hiring `95b2327e8d57`, hiring-alert-feeds `f2697499b0da`, hiring-posts `839c225c8756`, hiring-search-links `604dc36b3cb6`, hiring-view `a6271aee3268`, outbound-and-separation `faa8cb688682`).

r1 binding inputs (Phase 3): `architecture.r2.md`, `prd.r2.md`, `owner-decisions.md` D1 to D16; checked for consistency against `design-spec.r2.md`. The Gherkin files changed after r0 (r2 and r3, current SHA-256 prefixes: check-this-job `2753bc882756`, daily-summary-hiring `95b2327e8d57`, hiring-alert-feeds `0d105b6917fa`, hiring-posts `839c225c8756`, hiring-search-links `af2a00632a2a`, hiring-view `17562ffb546c`, outbound-and-separation `bd0db9d7dde8`). Phase 3 scenarios are rewritten in Gherkin r4 (not yet written).

Ship order (D3): **Phase 2, then Phase 1 (after EPIC-0006 merges), then Phase 3.** This document follows that order.

Source of truth for types: `@eve/contracts`. Import constants, schemas and helpers. Do not retype them.

---

## Base URL

Unchanged. Local api is `http://127.0.0.1:3000` behind the Vite dev proxy. Production is the dashboard's own origin. Every path is under `/v1`.

## Authentication

Unchanged (global `AuthGuard`, `apps/api/src/auth/auth.guard.ts`). Every route in this document needs the Candidate's session cookie. `POST`, `PUT` and `DELETE` also need the `x-csrf-token` header (`CSRF_HEADER`) carrying the token from `GET /v1/session` (`sessionResponseSchema = { csrfToken }`, unchanged by this epic).

| Failure | Status | `code` | `message` |
|---|---|---|---|
| No session cookie | 401 | `unauthenticated` | `Sign in to continue.` |
| Session expired | 401 | `session_expired` | `Your session ended. Sign in with Google again to continue where you left off.` |
| Write without a valid CSRF token (session present) | 403 | `csrf_invalid` | `The request is missing a valid CSRF token.` |

The session check runs before the CSRF check. A refused write changes nothing and makes no outbound request. A 401 also clears the session cookie.

## Common response envelope

None. A success body is the resource itself. Every route in this document sends `cache-control: no-store`.

## Error format

Unchanged envelope (`apiErrorResponseSchema`, strict):

```ts
{ error: { code: ApiErrorCode, message: string, fieldErrors?: StackPostsFieldError[] /* ≥ 1 when present */ } }
```

`message` is always the fixed text for `code` from `API_ERROR_MESSAGES`. It never echoes input. The web shows copy-deck text keyed by `code` or by `fieldErrors[].problem`, never `message`, for field errors. Retry-After is sent as a header only (on `service_unavailable` from registration), never in the body.

**This epic adds no `ApiErrorCode`.** Phase 3 adds one field problem, `in_other_list`, to `stackPostsFieldProblemSchema`.

---

## Phase 2: Check this job (ships first)

### No API change

Phase 2 changes no route, schema, error code, origin value or contract version. The Hiring view's "Check this job" form and each Hiring post row's form send exactly what the existing paste form sends today. Do not add a request field or header. The web-only parts (the `?view=hiring` frame, `CheckThisJobForm`, the client-side `isLinkedInHost` warning) are Frontend scope.

### `POST /v1/job-postings/links` (existing, reused unchanged)

Code: `JobPostingsController.paste` (`apps/api/src/discovery/discovery.controller.ts`), `DiscoveryService.pasteLink`, `checkPastedLink` (`application-url.ts`), `DiscoveryPipeline.ingestPastedLink`. Path constant: `JOB_POSTING_LINKS_PATH`.

- **Auth required:** Candidate session and the CSRF header.
- **Request body** (`pasteJobLinkRequestSchema`, strict):

  ```ts
  export const pasteJobLinkRequestSchema = z.object({ url: z.string().max(2048) }).strict()
  ```

  | Field | Type | Rules |
  |---|---|---|
  | `url` | string | Required. At most 2,048 UTF-16 code units **before** trimming. The server then trims it and requires an absolute `http:` or `https:` URL with a host and no user name or password. |

- **Server order:** (1) session, (2) CSRF, (3) body shape (`parseRequest`; any failure is a plain 400), (4) `checkPastedLink`: trimmed empty → `job_link_empty`; not parseable, not `http(s):`, no host, or user info → `job_link_invalid`, (5) `ingestPastedLink`.
- **Success:**

  | Case | Status | Body |
  |---|---|---|
  | A posting the session Candidate did not hold is stored for them | `201` | `{ created: true, posting }` |
  | The URL matches a posting the session Candidate already holds (application or apply URL), or the store found it already held | `200` | `{ created: false, posting }` |

  ```ts
  export const pasteJobLinkResponseSchema = z
    .object({
      /** False when the link resolved to an already stored Job Posting (C-LINK-2). */
      created: z.boolean(),
      posting: jobPostingSummarySchema,
    })
    .strict()
  ```

  `posting` is `jobPostingSummarySchema` as exported by `@eve/contracts` on `main` when Phase 2 is built. On `c01f56b` it has: `id`, `title`, `company`, `applicationUrl`, `requisitionId`, `applicationSystem`, `applyUrl`, `applyMode` (`automatic` | `manual`), `origin` (`employer_board` | `remote_board` | `pasted_link`), `attribution`, `status`, `skipReason`, `skipDetail`, `evaluationFailure`, `roleFamily`, `rank`, `unverifiedLabels`, `match`, `technologiesNotChecked`, `discoveredAt`. If EPIC-0006 (v1.18.0) has merged first, it also has `postedAt`, `postedOn`, `postedDateKind`, `ageDays`, `hiddenReason`, and `status` may be `not_checked`. Parse with the exported schema; do not copy the field list.

- **Errors:**

  | Situation | Status | `code` | `message` | `fieldErrors` |
  |---|---|---|---|---|
  | Body not an object, unknown key, `url` missing or not a string, or `url` longer than 2,048 | 400 | `bad_request` | `The request is not valid.` | none |
  | `url` blank after trimming | 422 | `job_link_empty` | `Paste a job link.` | none |
  | Not an absolute `http(s)` URL with a host, or has user info (`not a link`, `ftp://…`, `javascript:…`) | 422 | `job_link_invalid` | `Enter a full link that starts with https:// or http://.` | none |
  | No session / expired / bad CSRF | see Authentication | | | |
  | Unexpected server error | 500 | `internal_error` | `Something went wrong.` | none |

  The 422 messages equal the web's `LINK_EMPTY` and `LINK_INVALID` (`features/paste-job-link/model/job-link.ts`).

- **Outcomes the response reflects (unchanged behaviour, for UI and QA):**
  - Greenhouse, Lever or Ashby URL: resolved through that system's public API only (never the job page). A lookup failure is logged and the URL is stored unresolved.
  - Any other host, linkedin.com included: stored with origin `pasted_link` and **no outbound request**. `applyMode: "manual"`, `status: "skipped"`, `skipReason: "unsupported_application_system"`, `skipDetail` = detected system or host. The pre-filter decides this before any EPIC-0006 visibility rule (`startingState` order on `b6d57e9`), so the result is the same with or without EPIC-0006.
  - New ATS posting: `status: "checking"` in the response. The evaluation runs after the response is sent.
  - **Global pause:** the posting is stored and evaluated as normal; submission waits for resume (CONTEXT.md). The response is the same as without the pause.
  - **Cost-ceiling pause:** the posting is stored and not evaluated. The evaluator moves it to `waiting_to_be_checked`. The response may still show `checking` because the move happens after the response; the list shows the final status.
  - Per-Candidate guards on `main` at build time apply unchanged (for example EPIC-0006's D13 rule: a non-Operator's posting waits as `waiting_to_be_checked`). Phase 2 neither adds nor bypasses one.
  - Tenancy: `findByUrl` matches only postings the session Candidate holds. Another Candidate's posting with the same URL is never reported as already stored; the session Candidate gets their own `candidate_posting` row (`201`).
- **Notes:** idempotent per Candidate and URL (a double submit stores one `candidate_posting`; the second answer is `200`). No rate limit. Spend only through the existing evaluation and ceilings.

---

## Phase 1: Hiring links (after EPIC-0006 merges)

### Status (r1)

Built at `412ee14` on `epic-0007-p1`, labelled **v1.19.0** in `stack-search-links.ts` and `stack-posts.ts`. EPIC-0006 merged to `main` (`132fcc9`, PR #45). The sections below describe the built behaviour; the only text change in r1 is the CR-P1-03 quote-stripping rule in "Query construction".

### Dependency

`ROLE_FAMILY_HIRING_PHRASES` is typed `Record<RoleFamilyValue, readonly string[]>` and needs EPIC-0006's 13-key `roleFamilySchema` (contract v1.18.0 on `epic-0006/role-relevance`). `main` at `c01f56b` has 9 keys, so Phase 1 does not compile on it. The Hiring view reads `targetRoleFamilies` from EPIC-0006's `GET /v1/candidate-settings/job-criteria` (`jobCriteriaResponseSchema.targetRoleFamilies`: 1 to 13 keys, unique, catalog order). Phase 1 starts after EPIC-0006 merges (D3).

The 13 keys, in catalog (display) order, from `b6d57e9`: `senior_frontend`, `technical_lead`, `fullstack`, `product_engineering`, `software_engineering`, `backend`, `mobile`, `platform_engineering`, `devops_platform`, `people_management`, `data_ml`, `solutions_customer`, `other`. They match PRD AC 2.1 exactly; no key is renamed.

### New exports in `packages/contracts/src/stack-search-links.ts`

`buildStackSearchGroups`, `StackSearchGroup`, `STACK_SEARCH_GROUP_SIZE` (8) and the existing base URL constants stay. The `group()` helper and loop may be refactored to take a size and a clause list, but `buildStackSearchGroups` output must stay byte-identical (existing spec and the EPIC-0005 golden snapshot pass unchanged).

```ts
import { type RoleFamilyValue, roleFamilySchema } from "./discovery.js"

/** D4: groups of 4 technologies for hiring links. Practitioner links keep STACK_SEARCH_GROUP_SIZE = 8. */
export const HIRING_SEARCH_GROUP_SIZE = 4

/** AC 2.4, fixed order. Straight apostrophe. */
export const HIRING_PHRASES = ["we're hiring", "we are hiring", "now hiring", "join our team"] as const

/** AC 2.1. Shared, fixed, not editable. No phrase contains `"` or a seniority word. r1: frozen (`Object.freeze`), as built. */
export const ROLE_FAMILY_HIRING_PHRASES: Readonly<Record<RoleFamilyValue, readonly string[]>> = Object.freeze({
  senior_frontend: ["frontend engineer", "frontend developer", "front-end engineer"],
  technical_lead: ["tech lead", "technical lead", "lead engineer"],
  fullstack: ["full stack engineer", "fullstack engineer", "full-stack developer"],
  product_engineering: ["product engineer"],
  software_engineering: ["software engineer", "software developer"],
  backend: ["backend engineer", "backend developer", "back-end engineer"],
  mobile: ["mobile engineer", "iOS engineer", "Android engineer"],
  platform_engineering: ["platform engineer"],
  devops_platform: ["DevOps engineer", "site reliability engineer", "SRE"],
  people_management: ["engineering manager", "head of engineering"],
  data_ml: ["data engineer", "machine learning engineer", "ML engineer"],
  solutions_customer: ["solutions architect", "customer architect"],
  other: [],
})

/** AC 2.5: the only hint terms, in this order. */
export const hiringHintTermSchema = z.enum(["remote", "relocation", "visa sponsorship"])
export type HiringHintTerm = z.infer<typeof hiringHintTermSchema>

/** The three Job Preferences booleans Phase 1 reads (architecture r1, SA-4). */
export type HiringHintPreferences = Readonly<{
  remoteAccepted: boolean
  relocationAccepted: boolean
  sponsorshipNeededForRelocation: boolean
}>

/**
 * AC 2.5. `null` (no Job Preferences row, or an unreadable one) gives [].
 * "remote" if remoteAccepted; "relocation" if relocationAccepted;
 * "visa sponsorship" if relocationAccepted && sponsorshipNeededForRelocation.
 */
export function hiringHintTerms(prefs: HiringHintPreferences | null): HiringHintTerm[]

/** AC 2.2: the targets that have at least one phrase, in roleFamilySchema (catalog) order, unique. */
export function hiringFamilies(targets: readonly RoleFamilyValue[]): RoleFamilyValue[]

/**
 * AC 2.2, 3.7: `requested` if it is in hiringFamilies(targets); else the first of
 * hiringFamilies(targets); else null (the no-family empty state). `requested` is the
 * raw `?family=` value; anything that is not a valid key falls back.
 */
export function resolveHiringFamily(targets: readonly RoleFamilyValue[], requested: string | null | undefined): RoleFamilyValue | null

export type HiringSearchInput = Readonly<{
  family: RoleFamilyValue
  frameworks: readonly string[]
  technologies: readonly string[]
  hintTerms: readonly HiringHintTerm[]
}>

export type HiringSearchGroup = Readonly<{
  /** Technology terms joined with ", ". "" for the any-technology group (the UI shows C-HP-GROUP-ANY). */
  label: string
  /** This group's technology terms, entered form, saved order. [] for the any-technology group. */
  terms: readonly string[]
  /** Clauses joined with " AND " (AC 3.2). */
  linkedinExpression: string
  /** Clauses joined with " " (AC 3.2). */
  googleExpression: string
  /** AC 3.4. */
  linkedin: string
  /** AC 3.5. */
  google: string
  /** AC 3.6, unencoded: `site:linkedin.com/posts ` + googleExpression. Equal to the decoded `q` of `google`. */
  alertsQuery: string
}>

/** Pure. No I/O, no AI, no write. Page and daily summary both call it (AC 3.1). */
export function buildHiringSearchGroups(input: HiringSearchInput): HiringSearchGroup[]
```

### Query construction (exact)

Let `clause(list)` be `(` + `list.map(t => '"' + t + '"').join(" OR ")` + `)`, or nothing when `list` is empty. Job criteria entries cannot contain `"` or `'` (`JOB_CRITERIA_ENTRY_PATTERN = /^[\p{L}0-9 .+#\-/_]+$/u`) and are trimmed, and no phrase contains `"`.

**Quote stripping (r1, CR-P1-03, threat model SEC-E7-04 / P1-2; as built at `412ee14`).** Before any clause is built, the builder applies `unquoted(list) = list.map(t => t.replace(/"/g, "")).filter(t => t.trim() !== "")` to the hiring phrases, the family's role phrases, the combined technology terms and the hint terms. A term that holds `"` loses it, and a term left blank is dropped (so it neither forms a group slot nor an empty `""` alternative). Nothing else is escaped. For every input the API and the Job criteria rules can produce, `unquoted` is the identity, so the output is byte-identical to the r0 rule; it only defends against a caller that passes unvalidated strings. The phrase lookup reads own keys only (`Object.hasOwn`), so a runtime `family` such as `"__proto__"` gives `[]`, and `ROLE_FAMILY_HIRING_PHRASES` is frozen. Tests: `packages/contracts/src/stack-search-links.spec.ts` lines 294 to 317.

**Control-character stripping (hardening, SEC-P1-02, v1.20.1).** The same step also removes every `\p{Cc}` character (C0 controls including CR, LF, tab and NUL; DEL; C1 controls) and U+2028/U+2029: the rule is `t.replace(/["\p{Cc}\u2028\u2029]/gu, "")`, then blank terms are dropped. `JOB_CRITERIA_ENTRY_PATTERN` already refuses these characters, so output for valid input is unchanged. Tests: `stack-search-links.spec.ts`, describe "control characters and line separators (SEC-P1-02)".

1. `phrases = unquoted(ROLE_FAMILY_HIRING_PHRASES[family])` when `family` is an own key, else `[]`. If `phrases` is empty (`other`, or not an own key), return `[]`. Callers use `resolveHiringFamily`, so this does not happen through the UI.
2. `terms = unquoted([...frameworks, ...technologies])`, saved order, entered form, no dedupe, no case change.
3. Chunks: `terms` split in order into slices of `HIRING_SEARCH_GROUP_SIZE` (4). If `terms` is empty, exactly one chunk `[]` (AC 3.3). 40 terms give 10 groups (SA-1).
4. Per chunk, the clauses in this order, leaving out any empty one: `clause(unquoted(HIRING_PHRASES))`, `clause(phrases)`, `clause(chunk)`, `clause(unquoted(hintTerms))`.
5. `linkedinExpression = clauses.join(" AND ")`; `googleExpression = clauses.join(" ")`; `alertsQuery = "site:linkedin.com/posts " + googleExpression`.
6. Encoding: `enc(v) = encodeURIComponent(v).replace(/'/g, "%27")`. Parameters are `key=enc(value)` joined with `&`, in the listed order.
   - `linkedin = LINKEDIN_CONTENT_SEARCH_BASE + "?" + [["keywords", linkedinExpression], ["sortBy", '"date_posted"'], ["datePosted", '"past-week"']]`
   - `google = GOOGLE_SEARCH_BASE + "?" + [["q", alertsQuery], ["tbs", "qdr:w"]]`
7. No `NOT hiring`, `-hiring`, `-job` or `/pulse` anywhere. One Google link per group.

**Decision C-1 (apostrophe).** `encodeURIComponent` leaves `'` literal. `hiring-search-links.feature` ("The apostrophe in "we're hiring" is encoded…") requires no literal `'` in the raw `keywords` and `q`. The hiring encoder therefore adds `'` → `%27`. Parentheses stay literal, as in the Stack posts links. `buildStackSearchGroups` keeps plain `encodeURIComponent` (its queries can contain no `'`). Each hiring URL is 6 characters longer than the D4 measurement; URL length is still not a constraint.

Worked example (PRD AC 3.4 inputs: `senior_frontend`, `["React"]`, `["TypeScript"]`, all three hints), produced by a reference script during this task:

```text
linkedinExpression: ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") AND ("frontend engineer" OR "frontend developer" OR "front-end engineer") AND ("React" OR "TypeScript") AND ("remote" OR "relocation" OR "visa sponsorship")
linkedin: https://www.linkedin.com/search/results/content/?keywords=(%22we%27re%20hiring%22%20OR%20%22we%20are%20hiring%22%20OR%20%22now%20hiring%22%20OR%20%22join%20our%20team%22)%20AND%20(%22frontend%20engineer%22%20OR%20%22frontend%20developer%22%20OR%20%22front-end%20engineer%22)%20AND%20(%22React%22%20OR%20%22TypeScript%22)%20AND%20(%22remote%22%20OR%20%22relocation%22%20OR%20%22visa%20sponsorship%22)&sortBy=%22date_posted%22&datePosted=%22past-week%22
google: https://www.google.com/search?q=site%3Alinkedin.com%2Fposts%20(%22we%27re%20hiring%22%20OR%20%22we%20are%20hiring%22%20OR%20%22now%20hiring%22%20OR%20%22join%20our%20team%22)%20(%22frontend%20engineer%22%20OR%20%22frontend%20developer%22%20OR%20%22front-end%20engineer%22)%20(%22React%22%20OR%20%22TypeScript%22)%20(%22remote%22%20OR%20%22relocation%22%20OR%20%22visa%20sponsorship%22)&tbs=qdr%3Aw
alertsQuery: site:linkedin.com/posts ("we're hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("frontend engineer" OR "frontend developer" OR "front-end engineer") ("React" OR "TypeScript") ("remote" OR "relocation" OR "visa sponsorship")
```

`C#`, `C++`, `CI/CD` encode to `%22C%23%22`, `%22C%2B%2B%22`, `%22CI%2FCD%22`.

**Outbound guard.** `packages/contracts/eslint.config.js` gains, for `src/stack-search-links.ts`: `no-restricted-globals` (`fetch`, `XMLHttpRequest`, `WebSocket`, `EventSource`) and `no-restricted-imports` (`node:http`, `node:https`, `undici`), message citing ADR 0012. A unit test stubs `globalThis.fetch` to throw and calls every builder export.

### `GET /v1/stack-posts/hiring-search-inputs`

Path constant: `HIRING_SEARCH_INPUTS_PATH = "/v1/stack-posts/hiring-search-inputs"`.

- **Auth required:** Candidate session (any Candidate, Operator or invitee). No CSRF (safe method).
- **Query parameters:** none. Unknown parameters are ignored.
- **Success:** `200`

  ```ts
  export const hiringSearchInputsResponseSchema = z
    .object({
      /** In AC 2.5 order, unique. [] when the Candidate has no Job Preferences row or it cannot be read. */
      hintTerms: z.array(hiringHintTermSchema).max(3),
    })
    .strict()
  export type HiringSearchInputsResponse = z.infer<typeof hiringSearchInputsResponseSchema>
  ```

  Example (the Operator, 0018 values): `{ "hintTerms": ["remote", "relocation", "visa sponsorship"] }`.

- **Errors:**

  | Situation | Status | `code` |
  |---|---|---|
  | No session / expired | 401 | `unauthenticated` / `session_expired` |
  | Database failure | 500 | `internal_error` |

  A missing or malformed `job_preferences` row is **not** an error: `200 { hintTerms: [] }`, and the server logs `hiring.preferences_parse_failed` with no values.
- **Server behaviour:** one `CandidateTx` under forced RLS. `hiringHints()` selects `job_preferences.values` for the session Candidate and parses `z.object({ remoteAccepted: z.boolean(), relocationAccepted: z.boolean(), sponsorshipNeededForRelocation: z.boolean() })` (non-strict; other keys ignored), then `hiringHintTerms`. Writes nothing. No outbound request, no AI, no spend. Not gated by the Alert feed verification, the global pause or the cost pause.
- **Tenancy:** no ID parameter. Joins the EPIC-0002 cross-Candidate registry with the assertion "reflects only the caller's own preferences".
- **Open dependency (not a blocker):** the three keys come from `0018-owner-preferences.ts` and are provisional until EPIC-0002 slice B1. If B1 renames them, `hiringHints()` reads B1's schema; `hiring-hints.spec.ts` seeds the 0018 values and expects all three terms, so a rename fails CI.

### Data the Hiring view builds itself (no request)

`targets = jobCriteria.targetRoleFamilies`; `family = resolveHiringFamily(targets, searchParams.get("family"))`; when `family === null`, show the no-family empty state; otherwise `buildHiringSearchGroups({ family, frameworks, technologies, hintTerms })`. Switching family changes the URL only and makes no API request. `?family=` is never sent to the API.

### Daily summary (internal, no HTTP route)

`StackPostsSummaryReader.summary()` (`apps/api/src/stack-posts/stack-posts-summary.ts`) and `StackPostsSection` (`apps/api/src/notification/email-content.ts`) gain, in the same `CandidateTx` and `SUMMARY_READ_TIMEOUTS`:

```ts
type HiringLinksPart =
  | Readonly<{
      /** hiringFamilies(targets)[0] (D6). */
      family: RoleFamilyValue
      groups: readonly HiringSearchGroup[]
      /** hiringFamilies(targets).length > 1: show C-HP-EMAIL-OTHER. */
      hasOtherFamilies: boolean
    }>
  | Readonly<{ family: null }> // AC 4.2: C-HP-EMAIL-NOFAMILY + link

// StackPostsSummary / StackPostsSection gain (Phase 1):
hiring: HiringLinksPart
```

- Reads `job_criteria.target_role_families` (absent row → `DEFAULT_JOB_CRITERIA.targetRoleFamilies`) and the same `hiringHints()` parse as the route.
- Built whether or not the verification exists (AC 4.1 does not depend on it).
- Render: after the existing Stack posts search links, `C-HP-EMAIL-LINKS-TITLE`, `C-HP-EMAIL-LINKS-INTRO` with the family's display label, then one `inline-links` block per group with label `group.label || C-HP-GROUP-ANY` and links `C-HP-LINK-LI` → `group.linkedin`, `C-HP-LINK-G` → `group.google` (no query string), then `C-HP-EMAIL-OTHER` → `{base}/stack-posts?view=hiring` when `hasOtherFamilies`. Family display labels live in an email copy map keyed by `RoleFamilyValue` with the EPIC-0006 labels (no server label map exists).
- No new email kind, schedule or outbox row.

Phase 3 additions are under "Phase 3 → Daily summary".

---

## Phase 3: Hiring Alert feeds and Hiring posts (last) (r1)

r1 rewrites this section per `architecture.r2.md` and D12 to D16. Each Candidate has their own Hiring feed verification. Nobody approves, validates or enables another Candidate's feeds or posts. The shared EPIC-0005 `alert_feed_verification` record and its Operator-only route are unchanged and govern Stack posts only (D15).

### Contract additions in `packages/contracts/src/stack-posts.ts`

```ts
export const HIRING_ALERT_FEEDS_PATH = "/v1/stack-posts/hiring-feeds"
/** r1 (D14): the session Candidate's own Hiring feed verification. Any Candidate. */
export const HIRING_FEED_VERIFICATION_PATH = "/v1/stack-posts/hiring-feeds/verification"
export const HIRING_POSTS_PATH = "/v1/stack-posts/hiring-posts"
/** D5: per Candidate, separate from ALERT_FEED_LIMIT. */
export const HIRING_ALERT_FEED_LIMIT = 10

// stackPostsFieldProblemSchema gains "in_other_list" (after "invalid_characters", before the failure reasons):
//   url / in_other_list: the trimmed URL is already registered in the OTHER list for this Candidate.

export const hiringAlertFeedsResponseSchema = z
  .object({
    /** r1 (D14): the session Candidate's own Hiring feed verification, or null until they record it. Same shape as the EPIC-0005 record. */
    verification: alertFeedVerificationSchema.nullable(),
    /** Oldest first. Never a full URL (D-E5-5). Empty while verification is null. */
    feeds: z.array(alertFeedSchema),
    limit: z.literal(HIRING_ALERT_FEED_LIMIT),
  })
  .strict()
export type HiringAlertFeedsResponse = z.infer<typeof hiringAlertFeedsResponseSchema>

/** Same fields and meaning as stackPostsResponseSchema. */
export const hiringPostsResponseSchema = z
  .object({
    items: z.array(stackPostSchema),
    page: z.int().positive(),
    pageSize: z.literal(STACK_POSTS_PAGE_SIZE),
    totalCount: z.int().min(0),
    /** 0 when there are no posts. */
    totalPages: z.int().min(0),
  })
  .strict()
export type HiringPostsResponse = z.infer<typeof hiringPostsResponseSchema>
```

**Withdrawn in r1:** `hiringFeedsVerificationSchema` (date only) and `canRecordVerification`. Do not add them.

Reused unchanged (as at `412ee14`): `alertFeedVerificationRequestSchema` (strict; `verifiedOn` a real calendar date, `verificationBasis` trimmed, 1 to 500 code points, TAB/LF/CR allowed, no other control, C1, bidi or invisible character), `alertFeedVerificationSchema` (`{ verifiedOn: YYYY-MM-DD, verificationBasis: string, updatedAt: ISO date-time }`, strict), `registerAlertFeedRequestSchema`, `registerAlertFeedResponseSchema`, `alertFeedSchema`, `stackPostSchema`, `STACK_POSTS_PAGE_SIZE` (50), `STACK_POSTS_PAGE_PATTERN`, `ALERT_FEED_URL_PATTERN`, `isAlertFeedUrl`, `maskAlertFeedUrl`, `ALERT_FEED_LABEL_MAX` (60), `VERIFICATION_BASIS_MAX` (500), `alertFeedFailureReasonSchema`, `alertFeedFailurePhrase`. Server helpers reused: `verificationFieldErrors(body, today)` and `registrationFieldErrors(body)` (`apps/api/src/stack-posts/field-errors.ts`), `parsePage`. `GET /v1/session`, `alertFeedsResponseSchema` and `PUT /v1/stack-posts/alert-feeds/verification` do not change.

### `GET /v1/stack-posts/hiring-feeds`

- **Auth required:** Candidate session (any Candidate). No CSRF.
- **Query parameters:** none. Unknown parameters are ignored.
- **Success:** `200` `HiringAlertFeedsResponse`.

  ```json
  {
    "verification": { "verifiedOn": "2026-10-21", "verificationBasis": "Read Google's terms for Alerts RSS on 21 Oct.", "updatedAt": "2026-10-21T10:15:00.000Z" },
    "feeds": [
      { "id": "4f1e…", "label": "Frontend hiring", "maskedUrl": "…123456", "createdAt": "2026-10-24T09:00:00.000Z",
        "lastReadAt": "2026-10-24T13:00:04.000Z", "failure": null }
    ],
    "limit": 10
  }
  ```

  Without a record: `{ "verification": null, "feeds": [], "limit": 10 }`.

- **Fields:**
  - `verification`: the session Candidate's own `hiring_feed_verification` row, mapped field by field (never a row spread): `verifiedOn` (calendar date `YYYY-MM-DD`, the web formats it in WAT), `verificationBasis` (the caller's own text; pre-fills the Update dialog), `updatedAt` (ISO date-time). `null` when the caller has no row. Another Candidate's row and the shared EPIC-0005 row never affect it.
  - `feeds`: the session Candidate's `hiring_alert_feed` rows, ordered `created_at`, then `id`. Each is `alertFeedSchema` (`id`, `label`, `maskedUrl`, `createdAt`, `lastReadAt`, `failure: { reason, at } | null`). Never a full URL. Registration needs the caller's record and no route clears it, so `feeds` is `[]` whenever `verification` is `null` outside test fixtures. The web keys the no-record state on `verification === null` only.
  - `limit`: always `10`.
- **Consistency:** `verification` and `feeds` are read in one `CandidateTx`.
- **Errors:** 401 `unauthenticated` / `session_expired`; 500 `internal_error`.
- **Tenancy:** only the caller's rows (forced RLS plus `candidate_id` in every statement). Registry entry: "lists only own feeds and own verification".

### `PUT /v1/stack-posts/hiring-feeds/verification` (new in r1)

Path constant: `HIRING_FEED_VERIFICATION_PATH`.

- **Auth required:** Candidate session and the CSRF header. **No role check:** every Candidate, the Operator included, records their own (D14). It never answers `404` for a role (unlike the EPIC-0005 route).
- **Path / query parameters:** none. The row is keyed by the session `candidate_id` only.
- **Request body** (`alertFeedVerificationRequestSchema`, strict, unchanged):

  | Field | Type | Rules |
  |---|---|---|
  | `verifiedOn` | string | Required. A real calendar date `YYYY-MM-DD`, not after today in WAT. |
  | `verificationBasis` | string | Required. Trimmed; 1 to 500 code points; TAB, LF and CR allowed; no other C0/DEL, no C1, bidi or invisible character. |

  Both fields are required, so the body cannot clear a record.

- **Server order:** (1) session, (2) CSRF, (3) `verificationFieldErrors(body, today)` with `today` = the WAT calendar day, and `alertFeedVerificationRequestSchema.safeParse(body)`. If the schema fails or there is any field error: `400 bad_request` with every field error at once, or a plain `400` (no `fieldErrors`) when the body is not an object or has an unknown key. (4) Upsert of the caller's row: `insert … on conflict (candidate_id) do update set verified_on, verification_basis, updated_at = now`. The last successful save wins. (5) Read and return the Hiring feeds response in the same `CandidateTx`.
- **Success:** `200` `HiringAlertFeedsResponse`, with `verification` set to the saved record and the caller's current `feeds`. First save and update answer the same way.
- **Errors:**

  | Situation | Status | `code` | `fieldErrors` |
  |---|---|---|---|
  | Body not an object, or an unknown key | 400 | `bad_request` | none |
  | `verifiedOn` missing, `""` or `null` | 400 | `bad_request` | `{ field: "verifiedOn", position: null, problem: "missing" }` |
  | `verifiedOn` not a string or not a real `YYYY-MM-DD` date (`2026-02-30`, `21/10/2026`) | 400 | `bad_request` | `verifiedOn` / `invalid` |
  | `verifiedOn` after today in WAT | 400 | `bad_request` | `verifiedOn` / `future_date` |
  | `verificationBasis` missing or `null` | 400 | `bad_request` | `verificationBasis` / `missing` |
  | `verificationBasis` not a string | 400 | `bad_request` | `verificationBasis` / `invalid` |
  | `verificationBasis` blank after trimming | 400 | `bad_request` | `verificationBasis` / `missing` |
  | `verificationBasis` holds a disallowed character | 400 | `bad_request` | `verificationBasis` / `invalid_characters` |
  | `verificationBasis` over 500 code points after trimming | 400 | `bad_request` | `verificationBasis` / `too_long` |
  | No session / expired / bad CSRF | see Authentication | | |
  | Database failure | 500 | `internal_error` | none |

  Per field, the first of `missing`, `invalid_characters`, `too_long` applies (as EPIC-0005). Errors for both fields are returned together. The message is always `The request is not valid.`; it never echoes input.

  ```json
  { "error": { "code": "bad_request", "message": "The request is not valid.", "fieldErrors": [
    { "field": "verifiedOn", "position": null, "problem": "future_date" },
    { "field": "verificationBasis", "position": null, "problem": "missing" }
  ] } }
  ```

- **Notes:**
  - Allowed during the global pause and the cost-ceiling pause. No outbound request, no AI call, no spend.
  - Writes only `hiring_feed_verification` for the caller. Never writes or reads `alert_feed_verification`; recording here never enables Stack posts Alert feeds, and the EPIC-0005 record never enables Hiring Alert feeds.
  - Logs never contain the basis (log the Candidate id and "hiring feed verification saved" only).
  - Idempotent: repeating the same body leaves one row with the same date and basis and a newer `updatedAt`.
  - No delete route. A Candidate who wants reading to stop removes their Hiring Alert feeds.
- **Tenancy:** registry entry "writes only the caller's row; another Candidate's row, their registration gate and their reads are unchanged".

### `POST /v1/stack-posts/hiring-feeds`

- **Auth required:** Candidate session and the CSRF header.
- **Request body:** `registerAlertFeedRequestSchema` (strict), unchanged from EPIC-0005.

  | Field | Type | Rules |
  |---|---|---|
  | `url` | string | Required. Trimmed, then must match `^https://www\.google\.com/alerts/feeds/[0-9]+/[0-9]+$` and be at most 512 characters. |
  | `label` | string \| null | Optional. Trimmed; blank means no label; at most 60 code points; no C0/DEL, C1, bidi or invisible character (EPIC-0005 v1.15.2 text rules). |

- **Success:** `201` `RegisterAlertFeedResponse`:

  ```ts
  { feed: AlertFeed & { url: string /* full trimmed URL: ONLY in this response */ }, storedPosts: number /* new Hiring posts from the registration fetch */ }
  ```

  `feed.lastReadAt` is the registration time. `storedPosts` counts only Hiring posts newly stored for this Candidate; an existing Stack post with the same LinkedIn URL does not affect it.

- **Server check order (binding).** The first that applies wins. Steps 1 to 7 make no outbound request.

  | # | Check | Refusal |
  |---|---|---|
  | 1 | Session | 401 `unauthenticated` / `session_expired` |
  | 2 | CSRF | 403 `csrf_invalid` |
  | 3 | Body shape, URL format and label rules, all field errors at once (`registrationFieldErrors`) | 400 `bad_request` with `fieldErrors` (`url/invalid_format`, `label/invalid_characters`, `label/too_long`, `label/invalid`), or plain 400 for a non-object body or unknown key |
  | 4 | (r1) The **caller** has their own `hiring_feed_verification` row | 409 `alert_feeds_not_verified` |
  | 5 | Caller has fewer than 10 Hiring Alert feeds | 400 `bad_request`, `url/limit_reached` |
  | 6 | URL not already a Hiring Alert feed of the caller | 400 `bad_request`, `url/duplicate` |
  | 7 | URL not a Stack posts Alert feed (`alert_feed`) of the caller | 400 `bad_request`, `url/in_other_list` |
  | 8 | One `ALERT_FEED_HTTP.get(url, { retries: false })`, no redirect followed, 10 s, 1 MiB | 400 `bad_request`, `url/<reason>` (`not_reachable`, `unexpected_response`, `redirected`, `not_a_feed`, `too_large`, `timed_out`) |
  | 9 | (r1) One transaction under `REGISTER_FEED_TIMEOUTS` (3 s lock, 10 s statement): take the per-Candidate registration lock `pg_advisory_xact_lock(FEED_REGISTRATION_LOCK_CLASS, hashtext(candidate_id::text))`; then re-check 4 (the caller's own row), 5, 6, 7 in that order; insert feed and posts; settle `first_seen_at` under the shared summary window lock | the same code as the failing re-check (`alert_feeds_not_verified` 409, or the 400 field problem) |
  | 9a | The transaction waited more than 3 s for a lock | 503 `service_unavailable`, header `Retry-After: 5`, nothing stored |

  `url/invalid_format` also covers a stored-pattern refusal from the client (`url_not_allowed`), as in EPIC-0005. Hiring registration never locks or reads `alert_feed_verification`. The verification re-check in step 9 is a plain read of the caller's row: no route deletes it, so it cannot disappear once present. A future delete route must take the same advisory lock.

- **Error responses (exact):**

  ```json
  { "error": { "code": "alert_feeds_not_verified", "message": "Record the permitted-use verification for Google Alerts feeds before registering a feed." } }
  { "error": { "code": "bad_request", "message": "The request is not valid.", "fieldErrors": [{ "field": "url", "position": null, "problem": "limit_reached" }] } }
  { "error": { "code": "bad_request", "message": "The request is not valid.", "fieldErrors": [{ "field": "url", "position": null, "problem": "duplicate" }] } }
  { "error": { "code": "bad_request", "message": "The request is not valid.", "fieldErrors": [{ "field": "url", "position": null, "problem": "in_other_list" }] } }
  { "error": { "code": "service_unavailable", "message": "The service is unavailable. Try again shortly." } }
  ```

  The 409 message is byte-identical to the existing `API_ERROR_MESSAGES.alert_feeds_not_verified` (`apps/api/src/http/api-exception.ts:94`). It names no person. The web never shows `message`; it shows its own copy for the no-record state.

- **Problem → copy (Hiring Alert feeds form):**

  | `field` / `problem` | Copy key |
  |---|---|
  | `url` / `limit_reached` | C-HP-FEED-ERR-LIMIT ("The limit is 10 Hiring Alert feeds. Remove one to add another.") |
  | `url` / `in_other_list` | C-HP-FEED-ERR-OTHER-LIST ("This feed is already an Alert feed under Stack posts. Remove it there to add it here.") |
  | `url` / `duplicate`, `invalid_format`, the six reasons; `label` / any | the reused EPIC-0005 `C-SP-FEED-*` keys |
  | 409 `alert_feeds_not_verified` | the caller's own no-record state with the Record action (copy-deck r2 `C-HP-VERIFY-*`); refetch `GET hiring-feeds` |
  | 503 `service_unavailable` | C-SP-FEED-ERR-BUSY; do not auto-retry |

  Dialog behaviour follows `design-spec.r2.md` H6b (written 2026-10-25, consistent with this contract: field errors in the dialog with input kept, `C-SP-ERR-API` for a 4xx with a message, `C-HP-VERIFY-ERR-NET` otherwise, refetch `GET hiring-feeds` after save). Copy text for the new `C-HP-VERIFY-*` slots comes from copy-deck r2 (pending). The field-problem codes are the ones in the PUT table above.

- **Notes:**
  - Allowed during the global pause and the cost pause (EPIC-0005 AC 6.6). No AI call, no spend.
  - Concurrency (r1): both registration routes take the same per-Candidate advisory lock first, so for one Candidate: two requests for the same URL store one feed (`duplicate`); two for the 10th slot leave 10 (`limit_reached`); the same URL sent to both lists at once ends in exactly one list (the other gets `in_other_list`). Registrations of different Candidates do not wait for each other, except on a `hashtext` collision, which delays but never changes a result.
  - Another Candidate's feeds in either list, and another Candidate's verification, never cause or prevent `alert_feeds_not_verified`, `duplicate`, `in_other_list` or `limit_reached`, and no message reveals them.
  - Logs carry the feed id and `maskAlertFeedUrl(url)` only.

### Change to `POST /v1/stack-posts/alert-feeds` (EPIC-0005)

Responses change in one way only: a new refusal, `400 bad_request`, `url/in_other_list`, after step (6) `duplicate` and before the fetch, when the trimmed URL is one of the caller's `hiring_alert_feed` rows. Full order: shared verification 409 → `limit_reached` → `duplicate` → `in_other_list` → fetch → locked re-check in the same order. The Stack posts form shows `C-SP-FEED-ERR-OTHER-LIST` ("This feed is already a Hiring Alert feed. Remove it from the Hiring view to add it here.") in the place of the duplicate error.

Internal change (r1): `StackPostsRepository.insertFeedWithPosts` keeps `applyTransactionTimeouts(trx, REGISTER_FEED_TIMEOUTS)` first, then adds `select pg_advisory_xact_lock(${FEED_REGISTRATION_LOCK_CLASS}, hashtext(${candidateId}::text))`, then keeps `alert_feed_verification FOR UPDATE` and its re-checks, then adds the `in_other_list` re-check after `duplicate`. `FEED_REGISTRATION_LOCK_CLASS` is a new exported int4 constant in `stack-posts.repository.ts`; the two-key form cannot collide with the single-key `SUMMARY_WINDOW_LOCK_KEY` (`72_005_100`). Lock order in every registration: advisory lock → (Stack posts only) verification row → summary window lock (shared). Its 409 still reads the shared record; the Operator-only verification route and its 404 for other Candidates are unchanged (D15). Existing EPIC-0005 tests pass unchanged.

### `DELETE /v1/stack-posts/hiring-feeds/{id}`

- **Auth required:** Candidate session and the CSRF header.
- **Path:** `id`, a UUID.
- **Success:** `204`, no body. Also `204` when the ID is unknown, already removed, or belongs to another Candidate; in the last case nothing changes (EPIC-0002 r5-addendum R5-2, as `DELETE /v1/stack-posts/alert-feeds/{id}`).
- **Errors:** 400 `bad_request` (no `fieldErrors`) when `id` is not a UUID; session and CSRF errors.
- **Notes:** hard delete of the caller's row. Does not touch the caller's verification. The reader stops using it at once, including a waiting retry; a read already in flight discards its result. Hiring posts stay and list with `source: null`. The URL can then be registered in either list.

### `GET /v1/stack-posts/hiring-posts?page={n}`

- **Auth required:** Candidate session. No CSRF.
- **Query:** `page`, optional. Omitted means 1. Otherwise `STACK_POSTS_PAGE_PATTERN` (`^[1-9][0-9]{0,8}$`).
- **Success:** `200` `HiringPostsResponse`:

  ```ts
  {
    items: StackPost[],   // at most 50; same shape as Stack posts items
    page: number,         // the requested page
    pageSize: 50,
    totalCount: number,   // the caller's hiring_post rows
    totalPages: number,   // ceil(totalCount / 50); 0 when none
  }
  ```

  Item fields: `id`, `canonicalUrl` (`https://www.linkedin.com/posts/…` or `/pulse/…`), `kind`, `title` (plain text, may be ""), `snippet` (plain text, may be ""), `date` (published, else updated, else first-seen), `dateKind` (`posted` | `found`), `matchedTechnologies` (fixed at first store; `[]` = none), `source` (`{ label, maskedUrl }` or `null` for a removed feed), `firstSeenAt`.
- **Order:** `coalesce(published_at, first_seen_at)` descending, then `first_seen_at` descending, then `id` descending. Page *n* is offset `(n − 1) × 50`. One SQL statement per page, totals included.
- **Errors:** 400 `bad_request` with `fieldErrors: [{ field: "page", position: null, problem: "invalid" }]` for `0`, `-1`, `abc`, `1.5`, `01`, `1e3`, or more than 9 digits; 401; 500.
- **Notes:** a page past the last returns `items: []` with the true `totalCount` and `totalPages` (60 posts, `page=3` → `{ items: [], totalCount: 60, totalPages: 2 }`). Matched technologies never order or filter. Available during both pauses and without the caller's verification (it then lists whatever is stored, normally nothing). Never contains a full feed URL. The response carries no "not checked" flag: every Hiring post is unchecked by definition, so the label is static UI copy (`C-HP-NOTCHECKED`). The web chooses the AC 7.5 empty state from `GET hiring-feeds` (`verification === null` → no record; no feeds → no feeds; otherwise → no posts yet) plus `totalCount === 0`.

### Behaviour without an endpoint (for QA and copy)

- **Scheduled read (r1, per Candidate):** inside the existing `stack-posts.read` pg-boss job (02:00, 08:00, 14:00, 20:00 WAT, singleton). The Stack posts read runs first in the Operator's scope (`tenant.asOperator`, unchanged). Then, in its own try/catch, `tenant.eachCandidate(id => …)` runs, for each Candidate whose `candidateIdentity(id).state` is `active`, `HiringPostsReader.runRead()` in that Candidate's own scope, each in its own try/catch:
  1. insert a `hiring_post_run` row;
  2. global pause → `skipped_global_pause` (the cost pause never stops it);
  3. this Candidate has no `hiring_feed_verification` row → `skipped_unverified`, no request; both skip paths still run `applyRetention` and record `posts_deleted` (OWN-4);
  4. otherwise one GET per Hiring Alert feed of this Candidate through `ALERT_FEED_HTTP` with the board retries (429 and 5xx retried twice, 1 s then 4 s); `recordRead` or `recordFailure`; `applyRetention`; `finishRun`.

  A failure for one Candidate never stops the others, and neither list stops the other. A Candidate's feeds are never read on another Candidate's record or on the shared EPIC-0005 record. Candidates are processed sequentially (bounded concurrency is EPIC-0002 slice C).
- **Kept entries:** `parseAlertFeed` + `toStackPosts`, unchanged: the `google.com/url` `url` parameter is read without a request; only `https` targets on `linkedin.com` or a subdomain with a path starting `/posts/` or `/pulse/`; canonical `https://www.linkedin.com` + path. De-duplicated per Candidate on `canonical_url` within `hiring_post` only. Title ≤ 300 and snippet ≤ 1,000 code points of plain text.
- **Retention (AC 7.3):** after every run, including a skipped one (`skipped_global_pause` or `skipped_unverified`, owner decision OWN-4 2026-10-29 17:29Z in EPIC-0008 `overnight-decisions.md`; `posts_deleted` is recorded on the skipped run and no request is made), delete the Candidate's `hiring_post` rows first seen more than `RETENTION_DAYS` (90) ago, then all but the newest `RETENTION_MAX_POSTS` (2,000) by first-seen time, and old `hiring_post_run` rows as for Stack posts. Never touches `stack_post`; Stack posts retention never touches `hiring_post`.
- **Separation (AC 10.1):** no discovery, evaluation, ranking, submission, spend or AI code reads the hiring tables. `HiringPostsService` never calls `ingestPastedLink`.

### Daily summary (Phase 3 additions, internal)

`StackPostsSummaryReader.read` (r1) computes two gates in its one `CandidateTx`:

- `verified`: the shared `alert_feed_verification` row exists (as today; governs the Stack posts parts only).
- `hiringVerified`: the summary Candidate's own `hiring_feed_verification` row exists (governs the Hiring posts part only).

If neither exists, it returns the links parts only (Stack posts groups and the Phase 1 `hiring` part). Otherwise it computes the window bounds once (previous sent `daily_summary` claim time, else 24 h, up to this claim time), takes the exclusive `SUMMARY_WINDOW_LOCK_KEY` once, and reads new `stack_post` rows and failing Alert feeds only when `verified`, and new `hiring_post` rows and failing Hiring Alert feeds only when `hiringVerified`.

```ts
// StackPostsSummary / StackPostsSection gain (Phase 3):
hiringVerified: boolean
hiringNewPosts: readonly Readonly<{ title: string; kind: "post" | "article"; canonicalUrl: string; date: Date; dateKind: "posted" | "found"; matchedTechnologies: readonly string[] }>[] // ≤ SUMMARY_POST_LIMIT (10), list order
hiringNewCount: number
failingHiringFeeds: readonly Readonly<{ label: string | null; maskedUrl: string; reason: AlertFeedFailureReason }>[] // created_at, id order
```

(`architecture.r2.md` calls the post list `hiringPosts`; the name is internal and either is acceptable. This contract uses `hiringNewPosts` to mirror the existing `newPosts`.)

When `hiringVerified` is false: `hiringNewPosts: []`, `hiringNewCount: 0`, `failingHiringFeeds: []`, and the "Hiring posts" part and its plain-text count are left out, whatever the shared record says. When the shared record is absent but `hiringVerified` is true, the Stack posts parts are left out as today and the Hiring posts part is present. For a given shared-record state the Stack posts output is byte-identical to today (AC 10.4).

Render: after the hiring links part, `C-HP-EMAIL-POSTS-TITLE` (or `C-HP-EMAIL-NONE-NEW`), up to 10 posts (`untrusted()` title, `C-HP-EMAIL-POST-META` with `C-HP-NOTCHECKED`, no snippet), `C-HP-EMAIL-MORE` → `{base}/stack-posts?view=hiring#hiring-posts` when more remain, `C-HP-EMAIL-FAIL-TITLE` + `C-HP-EMAIL-FAIL-LINE` per failing feed. The plain-text summary line appends `, {n} new Hiring posts` (`1 new Hiring post`; `0 new Hiring posts` shown) after the Stack posts count, only when `hiringVerified` (if the Stack posts count is left out, the Hiring count stands alone in its place). Hiring post writers take the window lock shared, so each post lands in exactly one summary.

### Migration

- **Name:** `NNNN-hiring-posts`. `NNNN` is the next free number on `origin/main` when the Phase 3 branch merges (D19, `migrations/index.ts`): no number is reserved, the later-merging branch renumbers, and a migration that ran on production is never renamed. On `origin/main` `6ce2123` the last migration is `0020-role-relevance` (EPIC-0006), so **expect `0021`**, or `0022` if EPIC-0002 A2's candidate-binding migration merges first. Phases 1 and 2 add no migration.
- **Rules:** pure SQL, imports nothing from the app; add to `migrationsFor` and `SCHEMA_MARKERS`; call `recordSchemaMarker` last; update `qa-migration-numbers.spec.ts` (last name, no gap); `down` drops the four tables (development only).
- **Tables** (mirroring 0013 as amended by 0016 and 0017):
  - `hiring_alert_feed`: `candidate_id uuid not null references candidate(id) on delete cascade`, `id uuid primary key`, `url text not null check (char_length(url) <= 512 and url ~ '^https://www\.google\.com/alerts/feeds/[0-9]+/[0-9]+$')`, `label text check (label is null or char_length(label) between 1 and 60)`, `created_at timestamptz not null`, `last_read_at timestamptz`, `last_failure_reason text` (the six reasons), `last_failed_at timestamptz`, `check ((last_failure_reason is null) = (last_failed_at is null))`; unique `(candidate_id, url)`, unique `(candidate_id, id)`, index `(candidate_id, created_at, id)`.
  - `hiring_post`: `candidate_id` (as above), `id uuid primary key`, `canonical_url text not null check (char_length(canonical_url) <= 2048 and canonical_url like 'https://www.linkedin.com/%')`, `kind text not null check (kind in ('post','article'))`, `title text not null default '' check (char_length(title) <= 300)`, `snippet text not null default '' check (char_length(snippet) <= 1000)`, `published_at timestamptz`, `matched_technologies text[] not null default '{}' check (cardinality(matched_technologies) <= 40)`, `source_feed_id uuid`, `first_seen_at timestamptz not null`; `foreign key (candidate_id, source_feed_id) references hiring_alert_feed (candidate_id, id) on delete set null (source_feed_id)`; unique `(candidate_id, canonical_url)`; indexes `(candidate_id, (coalesce(published_at, first_seen_at)) desc, first_seen_at desc, id desc)`, `(candidate_id, first_seen_at)`, `(candidate_id, source_feed_id)`.
  - `hiring_post_run`: `candidate_id`, `id uuid primary key`, `started_at timestamptz not null`, `finished_at timestamptz`, `outcome text not null check (outcome in ('running','completed','skipped_global_pause','skipped_unverified'))`, `feeds_read`, `feeds_failed`, `posts_stored`, `posts_deleted` (`integer not null default 0`); index `(candidate_id, started_at)`.
  - `hiring_feed_verification` (r1): `candidate_id uuid primary key references candidate(id) on delete cascade`, `verified_on date not null`, `verification_basis text not null check (char_length(verification_basis) between 1 and 500)`, `updated_at timestamptz not null`. One row per Candidate at most. Same columns and checks as `alert_feed_verification` in 0013, with `candidate_id` in place of `singleton`. **No backfill** (D16): the migration inserts no row; no Candidate, the Operator included, is verified after it runs.
  - RLS: enable and force on all four; one `<table>_candidate` policy each, whose expression is copied from `stack_post`'s Candidate policy as it stands on `main` at merge (on `6ce2123`: `candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid` for `using` and `with check`; if A2's candidate-binding migration has merged, its binding requirement too). Grants come from migrate-and-grant.
- All four are Candidate data: EPIC-0002 Candidate deletion and the cross-Candidate test lists include them; `on delete cascade` removes them with the Candidate.
- No change to `alert_feed`, `stack_post`, `stack_post_run` or `alert_feed_verification`.

---

## Authorization summary

| Route | Who | CSRF | Cross-Candidate behaviour |
|---|---|---|---|
| `POST /v1/job-postings/links` (unchanged) | any Candidate | yes | own `candidate_posting` only; another's URL is not "already stored" |
| `GET /v1/stack-posts/hiring-search-inputs` (P1) | any Candidate | no | own `job_preferences` only |
| `GET /v1/stack-posts/hiring-feeds` (P3) | any Candidate | no | own feeds and own verification |
| `PUT /v1/stack-posts/hiring-feeds/verification` (P3, r1) | any Candidate, no role check | yes | no ID; writes only the caller's row; never enables another Candidate |
| `POST /v1/stack-posts/hiring-feeds` (P3) | any Candidate, after **their own** Hiring feed verification | yes | other Candidates' URLs and records never refuse, enable or leak |
| `DELETE /v1/stack-posts/hiring-feeds/{id}` (P3) | any Candidate | yes | foreign ID → same `204` as unknown, row kept |
| `GET /v1/stack-posts/hiring-posts` (P3) | any Candidate | no | own posts and totals |
| `PUT /v1/stack-posts/alert-feeds/verification` (EPIC-0005, unchanged) | Operator only; others `404 not_found` before validation | yes | shared record; Stack posts only (D15) |

Hiring code never calls `isOperator()` and never reads `alert_feed_verification`.

## Backend risks

- **Unbounded lists:** none. Feeds ≤ 10 per list per Candidate; posts paged at 50; retention caps at 2,000; one verification row per Candidate.
- **Indexes:** every hiring query is led by `candidate_id`; list, first-seen, source and run indexes are in the migration; the verification table is keyed by `candidate_id`.
- **N+1:** the posts page is one statement with a lateral or join on `hiring_alert_feed` for `source`, as `StackPostsRepository.page`.
- **Secrets in logs:** feed URLs are logged only as the mask; the verification basis is never logged; preferences parse failures log no values.
- **Rate:** up to 20 feeds per Candidate × 4 runs a day through one IP; Google 429 is the first bottleneck (architecture "Scalability").
- **(r1) Read run time:** the Hiring read now loops over every active Candidate sequentially; worst case about 85 Candidates with 10 failing feeds each fit a 6-hour gap. Real reads take well under a second.
- **(r1) Lock order:** advisory lock → verification row (Stack posts only) → summary window lock. Every registration takes the advisory lock first, so no deadlock.

## Contract version

The contract version lives in the doc comments of `packages/contracts/src/*.ts` (the `package.json` version is not used).

- **Phase 2:** no version change.
- **Phase 1:** **v1.19.0** (as built at `412ee14`; `stack-search-links.ts` and `stack-posts.ts` doc comments).
- **Phase 3:** the next minor after Phase 1 on `main` at merge; expect **v1.20.0** unless another branch takes it first.

Additive for clients except one strictness point: `stackPostsFieldProblemSchema` gains `in_other_list`, and `apiErrorResponseSchema` is strict, so web and api ship the same contracts build (they do; one monorepo).

## Changelog

| Version | Date | Changes |
|---|---|---|
| (none) | 2026-10-24 | Phase 2: no API change; reuses `POST /v1/job-postings/links`. |
| v1.19.0 (Phase 1) | built `412ee14` | `HIRING_SEARCH_GROUP_SIZE`, `HIRING_PHRASES`, `ROLE_FAMILY_HIRING_PHRASES`, `hiringHintTermSchema`, `hiringHintTerms`, `hiringFamilies`, `resolveHiringFamily`, `buildHiringSearchGroups`, `HiringSearchGroup`, `HIRING_SEARCH_INPUTS_PATH`, `hiringSearchInputsResponseSchema`; route `GET /v1/stack-posts/hiring-search-inputs`. r1 doc: builder strips `"` and drops blank terms (CR-P1-03). |
| next minor, expect v1.20.0 (Phase 3) | at merge | `HIRING_ALERT_FEEDS_PATH`, `HIRING_FEED_VERIFICATION_PATH`, `HIRING_POSTS_PATH`, `HIRING_ALERT_FEED_LIMIT`, `hiringAlertFeedsResponseSchema` (`verification: alertFeedVerificationSchema \| null`, no `canRecordVerification`), `hiringPostsResponseSchema`; field problem `in_other_list` (both registration routes); routes `GET`/`POST /v1/stack-posts/hiring-feeds`, `PUT /v1/stack-posts/hiring-feeds/verification`, `DELETE /v1/stack-posts/hiring-feeds/{id}`, `GET /v1/stack-posts/hiring-posts`; migration `NNNN-hiring-posts` (four tables, expect `0021`). |
| v1.20.1 (hardening) | `chore/epic-0007-hardening` | SEC-P3-01 / SEC-E7-05: `stackPostSchema.canonicalUrl` is `z.string().startsWith(STACK_POST_CANONICAL_URL_PREFIX)` (`"https://www.linkedin.com/"`, the same prefix as the `stack_post` and `hiring_post` database checks), so every stored row still parses. SEC-P1-02: `buildHiringSearchGroups` also strips `\p{Cc}` and U+2028/U+2029 from terms (see "Quote stripping"). No route or response shape change for valid data. |

## Gherkin responsibility map

Phase 2 and Phase 1 rows: unchanged in substance from `backend-spec.md` (r0 map). Gherkin r2 and r3 moved line numbers (`gherkin/README.md` r3 point 4); the built Phase 1 and 2 tests are the authority for those rows, and the QA test plans (`test-plan-phase1.r1.md`) carry the current mapping.

**Phase 3 rows: pending Gherkin r4.** `hiring-alert-feeds.feature`, `hiring-posts.feature`, `daily-summary-hiring.feature` and `outbound-and-separation.feature` still describe the shared Operator record (HAF verification-gate scenarios, `canRecordVerification`). The Phase 3 map is regenerated from the r4 files in `backend-spec.r2.md`, before the Phase 3 build. Until then, the r0 HAF, HP, DSH and OUT rows are not binding.

Expected r4 coverage that this contract already provides (for the Gherkin writer, not a map): own-record registration gate (409 before `limit_reached`); PUT field errors (each problem, all at once), future date in WAT, CSRF and session refusals, upsert last-write-wins, no role check; cross-Candidate isolation of the record, the registration gate, the read gate and the summary part; the shared EPIC-0005 record neither enabling nor disabling Hiring feeds and vice versa; no backfill (the Operator starts unverified).

## Cost reporting

Mode `reporting_only`. Whole-feature estimate: **Estimate unavailable** (no pricing or token telemetry in this environment; the shared estimate upstream is also unavailable). Actual cost: **Actual cost unavailable** for this contract revision session.

## TL;DR for downstream agents

- **Phase 2 (built):** no API change. "Check this job" posts `{ url }` with CSRF to the existing `POST /v1/job-postings/links` and handles `201/200 { created, posting }`, `422 job_link_empty | job_link_invalid` and plain `400 bad_request` as the existing form does.
- **Phase 1 (built, v1.19.0 at `412ee14`):** pure `buildHiringSearchGroups` in `@eve/contracts` (groups of 4, four clauses in fixed order, `'` encoded as `%27`), plus `GET /v1/stack-posts/hiring-search-inputs` → `{ hintTerms }`, plus hiring links in the daily summary. r1 records CR-P1-03: the builder strips `"` from every term and phrase and drops blank terms (SEC-E7-04); valid input gives byte-identical output.
- **Phase 3 (r1, per `architecture.r2.md`, D12 to D16):**
  - Each Candidate has their own Hiring feed verification (`hiring_feed_verification`, one row per Candidate, forced RLS, no backfill, no delete route). Nobody else's record counts; the shared EPIC-0005 record stays Operator-written and governs Stack posts only.
  - `GET /v1/stack-posts/hiring-feeds` → `{ verification: { verifiedOn, verificationBasis, updatedAt } | null, feeds, limit: 10 }` for the caller. `canRecordVerification` is removed.
  - New `PUT /v1/stack-posts/hiring-feeds/verification` (CSRF, any Candidate, `alertFeedVerificationRequestSchema`, every field error at once via `verificationFieldErrors`, upsert of the caller's own row, last save wins) → the Hiring feeds response.
  - `POST /v1/stack-posts/hiring-feeds` order: body → `409 alert_feeds_not_verified` (caller has no own record) → `url/limit_reached` → `url/duplicate` → `url/in_other_list` → fetch → locked re-check in the same order after a per-Candidate `pg_advisory_xact_lock`; 503 with `Retry-After: 5` on a lock wait over 3 s.
  - `POST /v1/stack-posts/alert-feeds` gains `url/in_other_list` and takes the same advisory lock first; otherwise unchanged.
  - `DELETE /v1/stack-posts/hiring-feeds/{id}` always 204; `GET /v1/stack-posts/hiring-posts?page=` 50 per page with `totalCount` and `totalPages`.
  - The scheduled read runs once per active Candidate, each gated by their own record. The summary's Hiring posts part and count are gated by the summary Candidate's own record.
  - Migration `NNNN-hiring-posts`, four RLS tables, expect `0021`. Contract: next minor after v1.19.0 at merge (expect v1.20.0). No new error code, no session change.
  - Phase 3 Gherkin responsibility map: pending Gherkin r4.

## Blockers

- BLOCKER[gherkin]: Phase 3 scenarios in `hiring-alert-feeds.feature` (verification gate, `canRecordVerification`), `hiring-posts.feature`, `daily-summary-hiring.feature` and `outbound-and-separation.feature` still assume the shared Operator record. Gherkin r4 is needed before the Phase 3 responsibility map and the Phase 3 build. Not blocking Phase 1 or 2.
- BLOCKER[copywriter]: copy keys for the Hiring verification dialog (Record, Update, field errors, success, network error) and the rewritten `C-HP-VERIFY-*` / `C-HP-POSTS-EMPTY-UNVERIFIED-*` slots are not yet in a copy deck (copy-deck r2). The contract's field-problem codes are final; only the copy mapping is pending.
