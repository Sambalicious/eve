# EPIC-0004 API contract handoff: Job criteria (r3)

> **r3 (follow-up g5, 2026-10-22, security review SEC-006).** `PUT /v1/candidate-settings/job-criteria` is limited to **10 attempts per 60 seconds per session** (sliding window, held in the api process). The 11th attempt in the window gets `429 too_many_requests` "Too many requests. Wait a minute, then try again." with a `Retry-After` header in whole seconds (1 to 60). Nothing is stored or re-decided. Contract version **`v1.15.0`**: one new `ApiErrorCode`, so exhaustive maps over it must add `too_many_requests`. No request, response or field change. `GET` is not limited. Everything else is unchanged from r2.

> **r2 (follow-up F3, 2026-10-22, decision O3 / code-review CR-01).** An entry must keep at least one letter or digit after normalisation. Otherwise it is refused as `entry_disallowed_characters`, so `"."`, `"-"`, `"_"` and `" - "` are refused. Every normalised form, including an empty one, counts toward `duplicate_entry`. New export `isAllowedJobCriteriaEntry(trimmed)` runs the whole character rule; clients use it instead of `JOB_CRITERIA_ENTRY_PATTERN` alone. New export `jobCriteriaFieldErrors(body, issues)` is the one Zod-issue-to-`fieldErrors` mapping the API runs. No version bump: the response shapes and problem codes are unchanged, and v1.13.0 has not shipped. Everything else is unchanged from r1.

> **r1 (merge with slice 8, 2026-10-21).** `main` shipped slice 8 as contract `v1.12.0` and `v1.12.1` while this epic was developed as `v1.12.0`. The EPIC-0004 additions are renumbered **`v1.13.0`**, on top of `v1.12.1`. The only shape change is `GET /v1/job-postings`, which now carries slice 8 paging and the Posting filter plus `criteriaEmptyState` (decision D1, prd.r3 AC 6.1, 6.3). Everything else is unchanged from `api-contract.md`.

Owner: Backend Engineer. Contract version `v1.15.0` (r3: SEC-006 save limit on `v1.13.0`), additive over EPIC-0001 `api-contract.md` `v1.12.1` (slice 8). Source of truth for types: `packages/contracts` (`@eve/contracts`). Import the constants, schemas and normaliser from that package. Do not retype them.

New exports: `JOB_CRITERIA_PATH`, `jobCriteriaRequestSchema`, `jobCriteriaResponseSchema`, `JobCriteriaRequest`, `JobCriteriaResponse`, `JOB_CRITERIA_ENTRY_PATTERN`, `isAllowedJobCriteriaEntry`, `jobCriteriaFieldErrors`, `JOB_CRITERIA_ENTRY_MAX_LENGTH` (40), `JOB_CRITERIA_LIST_MAX_ENTRIES` (20), `DEFAULT_JOB_CRITERIA`, `findDuplicateEntries`, `fieldErrorSchema`, `FieldError`, `jobCriteriaFieldSchema`, `jobCriteriaFieldProblemSchema`, `postingTechnologySchema`, `PostingTechnology`, `TECHNOLOGY_ALIASES`, `normaliseTechnologyName`, `stripTechnologyName`, `KNOWN_TECHNOLOGY_FORMS`.

## Base URL

Unchanged. Local api is `http://127.0.0.1:3000` behind the Vite dev proxy. Production is the same origin as the dashboard. Every path is under `/v1`.

## Authentication

Unchanged (EPIC-0001 "Authentication"). The session cookie is required on both new methods. `PUT` also needs the `x-csrf-token` header (`CSRF_HEADER`) with the token from `GET /v1/session`. Only the Candidate can call these endpoints. The installation has no other role.

## Common response envelope

None. Success bodies are the resource itself.

## Error format

The envelope is unchanged: `{ "error": { "code", "message" } }` (`apiErrorResponseSchema`, strict). No new `ApiErrorCode` is added.

**v1.13.0 (developed as v1.12.0) `fieldErrors`.** On `400 bad_request` from `PUT /v1/candidate-settings/job-criteria` only, `error` may carry `fieldErrors`. They appear only when the body is a JSON object and every problem belongs to a known field. Values are never echoed.

```ts
fieldErrors?: Array<{
  field: "minCoreMatchPercent" | "frameworks" | "technologies"
  position: number | null   // 1-based list position; null = the whole field
  problem: "invalid" | "too_many_entries" | "entry_empty" | "entry_too_long"
         | "entry_disallowed_characters" | "duplicate_entry"
}>  // at least 1 item when present
```

| Request problem | `fieldErrors` |
|---|---|
| Match value not a JSON number with a whole value 1 to 100: a string (`"70"`), `70.5`, `0`, `101`, `-1`, `null`, `true`, `[70]`, `{"value":70}`, or missing | `[{ field: "minCoreMatchPercent", position: null, problem: "invalid" }]` |
| More than 20 entries in a list | `[{ field: "<list>", position: null, problem: "too_many_entries" }]` |
| List missing or not an array | `[{ field: "<list>", position: null, problem: "invalid" }]` |
| Entry empty after trimming (`""`, `"   "`, a tab) | `{ field, position: n, problem: "entry_empty" }` |
| Entry over 40 characters after trimming | `{ field, position: n, problem: "entry_too_long" }` |
| Entry with a character outside letters, digits, U+0020 space and `. + # - / _` | `{ field, position: n, problem: "entry_disallowed_characters" }` |
| Entry with no letter or digit left after normalisation (`"."`, `"-"`, `"_"`, `" - "`) (r2) | `{ field, position: n, problem: "entry_disallowed_characters" }` |
| Entry not a string | `{ field, position: n, problem: "invalid" }` |
| Entry whose normalised form equals an earlier entry in either list (frameworks come first), an empty form included (r2) | `{ field: list of the later entry, position: n of the later entry, problem: "duplicate_entry" }` |
| Malformed JSON, a body that is not an object, or an unknown key (`baseVersion` included) | none: plain `bad_request` |

Several problems give several items, with at most one per (field, position). The `message` is always `"The request is not valid."`. The UI picks its own copy from `field` and `problem` (copy deck `C-JC-MATCH-ERR`, `C-JC-ERR-*`, `C-JC-ERR-DUP-SERVER`).

Example:

```json
{ "error": { "code": "bad_request", "message": "The request is not valid.",
  "fieldErrors": [{ "field": "technologies", "position": 1, "problem": "duplicate_entry" }] } }
```

## Endpoints

### `GET /v1/candidate-settings/job-criteria`

- **Auth required:** Candidate session.
- **Success:** `200`, `cache-control: no-store`, body `JobCriteriaResponse`:

  ```ts
  { minCoreMatchPercent: number  // whole number 1..100
    frameworks: string[]         // 0..20, trimmed, as typed, in the order saved
    technologies: string[]       // 0..20, same rules
    version: number }            // read-only, >= 1; +1 on every successful save
  ```

  On a migrated installation that never saved, the body is `{ "minCoreMatchPercent": 70, "frameworks": [], "technologies": [], "version": 1 }`. The 70 is copied from the old backend setting.
- **Errors:** `401 unauthenticated` "Sign in to continue.", `401 session_expired` "Your session ended. Sign in with Google again to continue where you left off.", `500 internal_error` "Something went wrong.".

### `PUT /v1/candidate-settings/job-criteria`

- **Auth required:** Candidate session plus `x-csrf-token`.
- **Request body** (`jobCriteriaRequestSchema`, strict, all fields required):

  | Field | Type | Rules |
  |---|---|---|
  | `minCoreMatchPercent` | JSON number | Whole value 1 to 100. `70` and `70.0` both store 70. |
  | `frameworks` | string[] | 0 to 20 entries. Each entry is trimmed, then must be 1 to 40 characters matching `JOB_CRITERIA_ENTRY_PATTERN` (`/^[\p{L}0-9 .+#\-/_]+$/u`), and at least one letter or digit after `normaliseTechnologyName` (`isAllowedJobCriteriaEntry`, r2). |
  | `technologies` | string[] | Same rules. |

  There is no duplicate across or within the lists after `normaliseTechnologyName`. Frameworks are checked first, so the later entry is the one reported. Send the whole section every time. There is no partial update and no version field (AC 1.4).
- **Success:** `200`, `cache-control: no-store`, the stored `JobCriteriaResponse` with the incremented `version`. An identical save still increments it.
- **Side effects, synchronous, in the same transaction as the save (AC 5.3 to 5.5):** every posting whose status is `ranked`, or that is skipped as `weak_core_match` or `technology_mismatch`, and has Match evidence is re-decided from stored counts and verified technologies. Every `ranked` and `skipped` posting's stored decision is stamped with the new threshold, the canonical entries and the version. No AI call, fetch or spend is made. No Application is changed. If any step fails, nothing changes. After a `200`, invalidate the `["job-postings"]` queries; the next list and detail reads show the new statuses.
- **Errors:**

  | Status | Code | When |
  |---|---|---|
  | 400 | `bad_request` (+ `fieldErrors` per the table above) | Validation. Nothing is stored or re-decided. |
  | 401 | `unauthenticated` / `session_expired` | No session or idle expiry. |
  | 403 | `csrf_invalid` "The request is missing a valid CSRF token." | Missing, foreign or altered CSRF token. |
  | 429 | `too_many_requests` "Too many requests. Wait a minute, then try again." | r3, v1.15.0 (SEC-006): more than 10 attempts in 60 s from this session. Header `Retry-After: <seconds>`, 1 to 60. Nothing is stored or re-decided. The web shows C-JC-SAVE-ERR-API with this message and keeps the input. |
  | 500 | `internal_error` "Something went wrong." | Re-decision failure, or a lock or statement timeout (3 s or 10 s). Rolled back: old criteria, version and statuses remain (AC 1.3). Show C-JC-SAVE-ERR-API with the message and keep the input. |

  There is no `409`: the last successful save wins.
- **Rate limit (r3, v1.15.0, SEC-006):** 10 attempts per 60 s per session, sliding window. Checked after the session and CSRF checks, so `401` and `403` refusals are not counted. Every other attempt is counted, including one refused with `400`. A `429` itself is not counted, so retrying while refused does not extend the wait. `Retry-After` is the time until the oldest counted attempt leaves the window, rounded up. Each session has its own limit; a second tab on the same session shares it. The count lives in the api process: a restart clears it.
- **Performance:** 5,000 postings re-decide in about 0.2 s against a local Testcontainers Postgres. The budget is 5 s at p95.

Example:

```http
PUT /v1/candidate-settings/job-criteria
x-csrf-token: <token>
content-type: application/json

{ "minCoreMatchPercent": 80, "frameworks": ["React", "Next.js"], "technologies": ["TypeScript"] }
```

```json
{ "minCoreMatchPercent": 80, "frameworks": ["React", "Next.js"], "technologies": ["TypeScript"], "version": 2 }
```

### Normalisation shared with the UI (AC 3.3, 3.5)

`normaliseTechnologyName(raw)` applies NFKC, trims, converts to lower case, removes whitespace, `.`, `-` and `_` (keeping `#`, `+` and `/`), then maps through `TECHNOLOGY_ALIASES`. Two names match only when the results are equal; substrings never match. Use it, or `findDuplicateEntries({ frameworks, technologies })`, to refuse a duplicate when the Candidate adds it, so the client and server cannot disagree. Canonical forms: `react`, `vue`, `nextjs`, `nuxt`, `nodejs`, `express`, `typescript`, `javascript`, `go`, `postgresql`, `kubernetes`, `tailwind`, `reactnative`, `graphql`, `aws`, `gcp`. `angular` and `angularjs` stay distinct.

### Changed: `GET /v1/job-postings` (slice 8 paging and Posting filter, plus Job criteria)

Query parameters are slice 8's, unchanged: `tab` (`ranked` | `skipped` | `all`, default `all`), `limit` (1 to 100, default 25), `families` (comma list of role family keys), `keyword` (trimmed, at most 100), `cursor` (opaque). The full rules are in the EPIC-0001 contract, `GET /v1/job-postings (v1.12.0, slice 8)`. Job criteria add no query parameter.

`JobPostingsResponse`:

```ts
{ postings: JobPostingSummary[]      // one page
  waitingToBeCheckedCount: number    // ignores tab, filter and cursor (slice 8)
  nextCursor: string | null          // slice 8
  totalCount: number                 // slice 8: postings matching the tab and the Posting filter
  criteriaEmptyState: boolean }      // EPIC-0004
```

**How the two features combine (D1, AC 6.1).** Job criteria decide each posting's status (`ranked`, or `skipped` with `weak_core_match` or `technology_mismatch`), and so which tab holds it. The Posting filter only narrows the postings a tab already holds. It never changes a status, skip reason or rank. On Ranked it narrows only postings that meet the Job criteria. `rank` stays the global submission position (slice 8).

`criteriaEmptyState` is true only when all three hold, counted over every posting with **no tab, Posting filter, limit or cursor applied**:

1. No posting is `ranked`.
2. At least one posting is `skipped` with `weak_core_match` or `technology_mismatch`.
3. The criteria differ from 70 with both lists empty.

It has the same value on every tab, page and filter.

**Ranked empty-state precedence (AC 6.3, slice 8 8W.11).** For an empty Ranked page:

1. A Posting filter is on and `totalCount` is 0: slice 8's "No postings match these filters". This wins even when `criteriaEmptyState` is true.
2. Otherwise, if `criteriaEmptyState` is true: `C-JC-EMPTY-*` with the link to `/settings#job-criteria`.
3. Otherwise: the EPIC-0001 empty state.

`JobPostingSummary` (also used in `PasteJobLinkResponse.posting`) changes:

```ts
skipReason: ... | "technology_mismatch" | null    // NEW value
match: { coveredCount: number
         totalCount: number
         thresholdPercent: number } | null        // NEW: the minimum core Match the stored decision used
technologiesNotChecked: boolean                    // NEW
```

- `weak_core_match` line (C-JC-SKIP-WEAK): `Skipped: core Match ${Math.floor(coveredCount * 100 / totalCount)}% is below your ${thresholdPercent}%.` The floor is for display only. If `match` is null, fall back to C-SKIP-4.
- `technology_mismatch` line (C-JC-SKIP-TECH): `Skipped: doesn't mention your frameworks or technologies.`
- `technologiesNotChecked` is true only when the technology criterion is on now (at least one entry), the posting has Match evidence, and it has no technology data. The design spec puts the "Technologies not checked" badge on ranked rows only.

Example row:

```json
{ "id": "…", "status": "skipped", "skipReason": "weak_core_match", "skipDetail": null,
  "match": { "coveredCount": 7, "totalCount": 10, "thresholdPercent": 80 },
  "technologiesNotChecked": false, "…": "other fields unchanged" }
```

### Changed: `GET /v1/job-postings/{id}`

`JobPostingDetail` = the summary above plus every existing field, plus:

```ts
technologies: Array<{ name: string; quote: string; inCriteria: boolean }> | null   // NEW
```

- `null` means no technology data (evaluated before EPIC-0004, or the model returned a malformed field). Show C-JC-TECH-NOTCHECKED only when `technologiesNotChecked` is true.
- `[]` means checked and none found (C-JC-TECH-NONE).
- Items are in model order, at most 40. `quote` is verbatim posting text; render it as text, like other quotes.
- `inCriteria` is true when the name normalises to an entry in either list. It is always false when both lists are empty, so the "In your criteria" mark is hidden (AC 3.6). The list is shown either way.

`match.thresholdPercent` keeps its shape. Its meaning is now "the minimum core Match this stored decision used", which can be the Candidate's value or the migrated 70. `match.verdict` stays `strong` for a `technology_mismatch` posting, because Match is coverage only.

Example:

```json
{ "technologies": [
    { "name": "React", "quote": "Build UIs in React", "inCriteria": true },
    { "name": "AWS", "quote": "hosted on AWS", "inCriteria": false } ],
  "technologiesNotChecked": false,
  "match": { "verdict": "strong", "thresholdPercent": 75, "coveredCount": 8, "totalCount": 10, "…": "…" } }
```

### Unchanged but relevant

- `PUT /v1/eligibility-settings` still refuses any extra key, `matchThreshold` included (`400 bad_request`, no `fieldErrors`).
- The daily summary email lists `technology_mismatch` skips as "Skipped: doesn't mention your frameworks or technologies." and keeps "weak core Match" for `weak_core_match` (AC 5.9). There is no API change.

## Changelog

| Version | Date | Changes |
|---|---|---|
| v1.15.0 (r3) | 2026-10-22 | SEC-006. `PUT /v1/candidate-settings/job-criteria` limited to 10 attempts per 60 s per session; the next is `429 too_many_requests` with `Retry-After`. New `ApiErrorCode` `too_many_requests`. No shape change. EPIC-0001 `api-contract.md` has the matching error-table and changelog rows. |
| v1.13.0 (r2 clarification, no version bump) | 2026-10-22 | Decision O3 (code review CR-01): an entry with no letter or digit after `normaliseTechnologyName` (`"."`, `"-"`, `"_"`, `" - "`) is refused as `entry_disallowed_characters`, and an empty normalised form counts toward `duplicate_entry`. New exports `isAllowedJobCriteriaEntry` and `jobCriteriaFieldErrors`; the API and the web fake share the mapping. No shape or error-code change. |
| v1.13.0 | 2026-10-21 | Merge with slice 8 (`v1.12.0`, `v1.12.1`). EPIC-0004 renumbered from `v1.12.0`. `GET /v1/job-postings` carries slice 8 paging and the Posting filter plus `criteriaEmptyState`, which ignores the tab, filter and cursor. No other change. |
| v1.12.0 (EPIC-0004 branch; superseded by v1.13.0) | 2026-10-21 | EPIC-0004. Added `GET`/`PUT /v1/candidate-settings/job-criteria` and optional `error.fieldErrors` on that PUT's `bad_request`. Added `skipReason: "technology_mismatch"`, `JobPostingSummary.match.thresholdPercent`, `JobPostingSummary.technologiesNotChecked`, `JobPostingDetail.technologies` and `JobPostingsResponse.criteriaEmptyState`. Exported the alias table and normaliser. No new error code. The EPIC-0001 contract has the matching changelog row. |
