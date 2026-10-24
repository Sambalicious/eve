# EPIC-0006 API contract handoff: role relevance, posting age, Check again (r1)

## r1 changelog (revision round 1)

Answers BLOCKER[backend-engineer] from `copy-deck.r1.md` and the r3 notes in `gherkin/gherkin-index.md`. `v1.18.0` is not implemented or released yet, so r1 amends it in place and keeps the version number. Every section not listed here is unchanged from `api-contract.md`.

- **Added** `waitingReason: z.enum(["cost_pause", "checks_not_enabled"]).nullable()` to `JobPostingsResponse` (required key). It is null when `waitingToBeCheckedCount === 0`. Otherwise it is `cost_pause` for the Operator and `checks_not_enabled` for every other Candidate until EPIC-0002 slice D. The web uses it to choose `postings.waitingNotice.text` or `postings.waitingNotice.textInvitee`. See "Waiting reason" under `GET /v1/job-postings`.
- **Changed** the `posting_hidden` message to copy-deck row `api.error.posting_hidden`: `This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why.`
- **Changed** the Check again web mapping: `queued > 0 && movedTo === "waiting_to_be_checked"` shows `postings.checkAgain.toast.waiting`. The interim fallback to `postings.checkAgain.toast.queued` is removed.
- **Resolved** the responsibility map row for `target-families-and-seniority-settings.feature:269` (now line 298 in Gherkin r3): `400 bad_request` with no `fieldErrors`, and neither Candidate's criteria change.
- **Closed** BLOCKER[copywriter] and BLOCKER[gherkin] (line 269). **Opened** BLOCKER[gherkin] for the two scenarios that quote the old `posting_hidden` message.

Owner: Backend Engineer (contract task). Contract version **`v1.18.0`** (r1, unreleased), additive over `v1.17.0` (EPIC-0001 `api-contract.md`, slice 9). Every endpoint, rule and error not named here is unchanged from `epics/active/EPIC-0001-job-application-assistant/api-contract.md` and `epics/active/EPIC-0004-settings-job-criteria/api-contract.md`.

Inputs: `prd.r2.md` (P1 to P15 as defaults), `gherkin/` r3 (all 13 files), `architecture.r1.md` (binding), `design-spec.r1.md`, `copy-deck.r1.md` (r1 adds Gherkin r3 and copy-deck r1). Code read at `a841b5b` on branch `epic-0006/role-relevance`.

Source of truth for types after implementation: `packages/contracts` (`@eve/contracts`). This contract task did not change `packages/contracts`. The zod shapes below are normative. The implementation task writes them exactly, then imports them in the api and web. Do not retype them in the web.

## Base URL

Unchanged. Same origin as the dashboard, under `/v1`. Local Compose: `http://localhost:${API_HOST_PORT}/v1` (default 3000). Vite dev: proxied `/v1`.

## Authentication

Unchanged (EPIC-0001 "Authentication", ADR 0007; EPIC-0002 A1 per-Candidate sessions):

- Server-side session cookie `__Host-ja_session`.
- Every non-GET request needs `x-csrf-token` (`CSRF_HEADER`), equal to `csrfToken` from `GET /v1/session`.
- Every route in this document needs a session. None is public. **Public routes changed: no.**
- **Who can call:** any signed-in Candidate. Every route acts **for the session Candidate only**, under `TenantDatabase.run` with forced RLS. No request body, query or path can name another Candidate. Every route below sits under a prefix covered by the cross-Candidate 404 registry (`apps/api/test/cross-candidate.cases.ts`).
- The Operator role differs in two places only: `POST /v1/job-postings/check-again` (`movedTo`) and `GET /v1/job-postings` (`waitingReason`). Both use the existing installation-record check (`StackPostsRepository.isOperator()` pattern), run inside the session's tenant scope.

## Common response envelope

None. Success bodies are the bare objects defined per endpoint.

## Error format

Unchanged envelope `apiErrorResponseSchema` (strict): `{ "error": { "code", "message", fieldErrors? } }`. Error bodies never carry domain data or echo values.

### New error code (v1.18.0)

| `code` | HTTP | `message` (exact) | When |
|---|---|---|---|
| `posting_hidden` | 409 | `This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why.` | `POST /v1/applications` or `POST /v1/applications/{id}/sample` for a posting hidden for the session Candidate (AC-3.9). |

`apiErrorCodeSchema` gains `posting_hidden` after `rate_limited_global`. Exhaustive maps over `ApiErrorCode` must add it: `apps/api/src/http/api-exception.ts` (status and message) and `apps/web/src/shared/testing/contract-handlers.ts`. (r1) The message is copy-deck row `api.error.posting_hidden` (`copy-deck.r1.md`), byte for byte, with a straight apostrophe in "won't". The web shows it verbatim wherever it shows API messages.

### Changed `fieldErrors` (v1.18.0)

These apply only to `PUT /v1/candidate-settings/job-criteria`. They are additive to the EPIC-0004 table.

```ts
fieldErrors?: Array<{
  field: "minCoreMatchPercent" | "frameworks" | "technologies"
       | "targetRoleFamilies" | "seniorityFloor"            // NEW
  position: number | null      // 1-based; null = whole field
  problem: "invalid" | "too_many_entries" | "entry_empty" | "entry_too_long"
         | "entry_disallowed_characters" | "duplicate_entry"
         | "too_few_entries" | "unknown_entry"               // NEW
}>
```

| Request problem | `fieldErrors` item |
|---|---|
| `targetRoleFamilies` missing, `null`, a string, a number, an object, a boolean | `{ field: "targetRoleFamilies", position: null, problem: "invalid" }` |
| `targetRoleFamilies: []` | `{ field: "targetRoleFamilies", position: null, problem: "too_few_entries" }` |
| More than 13 entries | `{ field: "targetRoleFamilies", position: null, problem: "too_many_entries" }` (no per-position items) |
| Entry that is a string but not an exact key (`"robotics"`, `"Senior_Frontend"`, `"senior-frontend"`, `"frontend"`, `""`) | `{ field: "targetRoleFamilies", position: n, problem: "unknown_entry" }` |
| Entry that is not a string (`null`, `1`, `true`, `[]`, `{}`) | `{ field: "targetRoleFamilies", position: n, problem: "invalid" }` |
| Entry equal to an earlier entry | `{ field: "targetRoleFamilies", position: n of the later entry, problem: "duplicate_entry" }` |
| `seniorityFloor` missing, `null`, `""`, `true`, or a string other than the two values | `{ field: "seniorityFloor", position: null, problem: "invalid" }` |

Several problems give several items, at most one per (field, position). An unknown top-level key, a non-object body or malformed JSON gives a plain `bad_request` with no `fieldErrors`, as in EPIC-0004. That covers `candidateId`, `baseVersion` and `version`. The `message` is always `The request is not valid.`

## Shared schemas (v1.18.0)

### Role families (`roleFamilySchema`, 13 keys, display order = AC-1.2)

| # | Key | Label (copy-deck `family.*`) | Ranking tier (`TIER`) | Default target |
|---|---|---|---|---|
| 1 | `senior_frontend` | Frontend | 0 | yes |
| 2 | `technical_lead` | Hands-on technical lead | 0 | yes |
| 3 | `fullstack` | Fullstack | 1 | yes |
| 4 | `product_engineering` | Product engineering | 1 | yes |
| 5 | `software_engineering` (new) | Software engineering | 2 | yes |
| 6 | `backend` | Backend | 2 | yes |
| 7 | `mobile` | Mobile | 2 | yes |
| 8 | `platform_engineering` (new) | Platform engineering | 2 | yes |
| 9 | `devops_platform` (narrowed: no platform engineering titles) | DevOps and SRE | 2 | no |
| 10 | `people_management` | Engineering management | 2 | yes |
| 11 | `data_ml` (new) | Data and ML | 2 | no |
| 12 | `solutions_customer` (new) | Solutions and customer engineering | 2 | no |
| 13 | `other` | Other | 2 | no |

`TIER` values follow the existing 0-based map in `apps/api/src/discovery/rules/ranking.ts`. The four new keys take the last tier (AC-1.4), and `tierSql` follows from `TIER`. Labels are web copy. The API sends keys only.

```ts
export const roleFamilySchema = z.enum([
  "senior_frontend", "technical_lead", "fullstack", "product_engineering", "software_engineering",
  "backend", "mobile", "platform_engineering", "devops_platform", "people_management",
  "data_ml", "solutions_customer", "other",
])
export const DEFAULT_TARGET_ROLE_FAMILIES = Object.freeze([
  "senior_frontend", "technical_lead", "fullstack", "product_engineering", "software_engineering",
  "backend", "mobile", "platform_engineering", "people_management",
] as const)
```

### Status, reasons, dates

```ts
export const jobPostingStatusSchema = z.enum([
  "checking", "waiting_to_be_checked",
  /** v1.18.0: hidden when stored for this Candidate, or a queued check found it hidden; never evaluated for them. "Not checked yet". */
  "not_checked",
  "ranked", "excluded", "skipped", "evaluation_failed",
])

/** v1.18.0: first reason in AC-3.4 order. */
export const hiddenReasonSchema = z.enum(["off_target", "below_seniority_floor", "undated", "older_than_60_days"])
export type HiddenReason = z.infer<typeof hiddenReasonSchema>

/** v1.18.0: which source field gave the posted date (AC-5.1, AC-5.3). */
export const postedDateKindSchema = z.enum(["published", "updated"])

/** v1.18.0 (AC-2.1). */
export const seniorityFloorSchema = z.enum(["all_levels", "hide_entry_level"])
export const DEFAULT_SENIORITY_FLOOR = "hide_entry_level"

/** v1.18.0 (AC-3.4): over all of the session Candidate's postings; ignores tab, filter and cursor. */
export const hiddenCountsSchema = z
  .object({
    offTarget: z.int().nonnegative(),
    belowSeniorityFloor: z.int().nonnegative(),
    undated: z.int().nonnegative(),
    olderThan60Days: z.int().nonnegative(),
    /** offTarget + belowSeniorityFloor + undated + olderThan60Days. */
    total: z.int().nonnegative(),
  })
  .strict()
```

### Visibility rule (what "hidden" means in every response)

Every value below is computed per request, for the session Candidate, from these inputs:

- The shared posting facts on `job_posting`.
- That Candidate's `job_criteria` row, read in the same transaction.
- The WAT date of the request time (Africa/Lagos, UTC+1, no DST).

Hidden is never stored. A posting is hidden when at least one reason holds. The first reason, in this order, is the `hiddenReason`:

| Reason | Holds when |
|---|---|
| `off_target` | Titled, and either `prefilter_skip = 'not_software_role'`, or `role_family` is null, or `role_family` is not in the Candidate's `targetRoleFamilies`. Untitled is never off-target. |
| `below_seniority_floor` | Titled, `seniorityFloor = hide_entry_level`, and the stored seniority marker is `entry`. |
| `undated` | No posted date. |
| `older_than_60_days` | `ageDays >= 61`. Age 60 is visible. |

`ageDays` is the number of calendar days from the WAT date of `postedAt` to the WAT date of the request. The server computes it, and the browser time zone has no effect.

## Endpoints

### `GET /v1/job-postings` (changed)

- **Auth required:** session. No CSRF (GET).
- **Query parameters:** unchanged (`tab`, `limit`, `families`, `keyword`, `cursor`; strict; each at most once). Only the value set changes:
  - `families` accepts all 13 keys. Unknown keys are still `400`.
  - A key that is valid but not in the Candidate's targets is **accepted**. It matches only that family's visible postings, which is none, because off-target postings are hidden. The result is `200` with `postings: []`, `totalCount: 0` and `nextCursor: null` (AC-3.7).
- **Success:** `200`, `cache-control: no-store`, `JobPostingsResponse`:

```ts
export const jobPostingsResponseSchema = z
  .object({
    postings: z.array(jobPostingSummarySchema),        // visible postings only
    waitingToBeCheckedCount: z.int().nonnegative(),    // CHANGED: visible waiting_to_be_checked only
    nextCursor: z.string().min(1).nullable(),
    totalCount: z.int().nonnegative(),                 // CHANGED: visible postings matching tab + filter
    criteriaEmptyState: z.boolean(),                   // CHANGED: counts over visible postings only
    hiddenCounts: hiddenCountsSchema,                  // NEW (AC-3.4)
    /** NEW (AC-7.3, AC-7.10): visible evaluation_failed (any kind) + visible not_checked. Ignores tab, filter, cursor. */
    recheckableCount: z.int().nonnegative(),
    /** NEW: the session Candidate's target families, in catalog order, for the Posting filter panel (AC-3.7, P7). */
    targetRoleFamilies: z.array(roleFamilySchema).min(1).max(13),
    /**
     * NEW (r1): why the session Candidate's visible waiting_to_be_checked postings wait.
     * null exactly when waitingToBeCheckedCount === 0.
     * "cost_pause": the Operator; released by spend.tick when the cost pause ends.
     * "checks_not_enabled": every other Candidate until EPIC-0002 slice D; nothing releases them.
     */
    waitingReason: waitingReasonSchema.nullable(),
  })
  .strict()

export const waitingReasonSchema = z.enum(["cost_pause", "checks_not_enabled"])  // NEW (r1)
export type WaitingReason = z.infer<typeof waitingReasonSchema>
```

Rules:

- **Tabs.** No hidden posting appears on any tab, page or filter (AC-3.2). `not_checked` rows appear on `all` only. `ranked` holds status `ranked`. `skipped` holds `excluded` and `skipped`.
- **Counts.** Every count covers only the session Candidate's postings. `hiddenCounts`, `recheckableCount`, `waitingToBeCheckedCount`, `criteriaEmptyState` and `targetRoleFamilies` are the same on every tab, page and filter. Each visible posting falls in at most one of `recheckableCount` (`not_checked`, `evaluation_failed`) or `waitingToBeCheckedCount` (`waiting_to_be_checked`). `checking` counts in neither.
- **Waiting reason (r1).** `waitingReason` is a required key. The server sets it from the same rule that sets `movedTo` on Check again:
  - `waitingToBeCheckedCount === 0` → `null`.
  - Otherwise, session Candidate is the Operator → `"cost_pause"`. Operator rows reach `waiting_to_be_checked` only through the cost pause (AC-7.4), and `spend.tick` releases them.
  - Otherwise → `"checks_not_enabled"`. Before EPIC-0002 slice D no job is ever queued for a non-Operator, so their waiting rows stay until checks are turned on for them.
  - It is the same on every tab, page and filter, like the other counts.
  - Web: `"cost_pause"` → `postings.waitingNotice.text`; `"checks_not_enabled"` → `postings.waitingNotice.textInvitee`; `null` → no notice. Both texts are followed by `postings.waitingNotice.link`.
  - Why a reason and not a role flag: the copy follows a server rule that EPIC-0002 slice D will change. A reason lets slice D change the value without a web change, and no `isOperator` field reaches the client. The value tells a Candidate only about their own postings.
  - Why `.nullable()` and not always set: with no waiting rows there is nothing to explain, and `null` keeps the "no notice" case explicit instead of relying on the count alone.
- **Rank.** A posting's 1-based position among the Candidate's **visible** ranked postings, in the unchanged Role Preference order. A ranked posting that becomes hidden drops out, and the postings below it move up (AC-3.3).
- **Empty states.** The web derives these and no new field is needed:
  - "Any posting exists" = unfiltered `tab=all` `totalCount > 0`.
  - All-hidden = unfiltered `tab=all` `totalCount === 0 && hiddenCounts.total > 0`.
  - First run = both zero.
  - The all-hidden body variant = `hiddenCounts.undated > 0`.
- **Cursor.** Unchanged binding. `TIER_HASH` changes with the four new keys, so every cursor issued before the deploy returns `400 bad_request` once (accepted; the client restarts from page 1). A cursor issued before a Job criteria save still decodes, and later pages leave out postings hidden since then (AC-3.7).
- **Errors:** unchanged: `400 bad_request`, `401 unauthenticated`, `401 session_expired`, `500 internal_error`. A visitor without a session gets no postings and no `hiddenCounts`.
- **Side effects:** none.
- **Performance:** within the slice 8 p95 at 5,000 held rows (AC-9.1). The page, the count and one aggregate run in parallel in one transaction.

### `JobPostingSummary` (changed; used by list, detail and paste)

```ts
export const jobPostingSummarySchema = z
  .object({
    /* ...every v1.17.0 field, unchanged in name... */
    status: jobPostingStatusSchema,                    // gains "not_checked"
    /** CHANGED rule: non-null only when status is "evaluation_failed". A queued (checking) row keeps its stored kind server-side but sends null. */
    evaluationFailure: evaluationFailureSchema.nullable(),
    roleFamily: roleFamilySchema.nullable(),           // 13 keys
    /** CHANGED rule: null when the posting is hidden for the session Candidate, or not ranked. */
    rank: z.int().positive().nullable(),
    /** NEW: the posted date instant (UTC, offset "Z"); null when undated. */
    postedAt: z.iso.datetime({ offset: true }).nullable(),
    /** NEW: postedAt's WAT calendar date, "YYYY-MM-DD"; null when undated. Render with formatWatDate; use as <time dateTime>. */
    postedOn: z.iso.date().nullable(),
    /** NEW: basis of postedAt; null when undated. "updated" → "Updated {n} days ago". */
    postedDateKind: postedDateKindSchema.nullable(),
    /** NEW: whole WAT days since postedOn; null when undated. Show the age label only when >= 31 (AC-6.3). */
    ageDays: z.int().nonnegative().nullable(),
    /** NEW: first hidden reason for the session Candidate. Always null in GET /v1/job-postings rows (they are visible). */
    hiddenReason: hiddenReasonSchema.nullable(),
  })
  .strict()
```

- `postedAt`, `postedOn`, `postedDateKind` and `ageDays` are all null or all non-null.
- The same posting shows the same `postedAt`, `postedOn`, `postedDateKind` and `ageDays` to every Candidate who holds it. They are shared facts (AC-5.1).
- The posted date is never echoed raw from the source. The API sends only the parsed, bounded instant.

Field-name note for Frontend and Designer: design-spec r1 calls these `postedDateBasis` and `retryableCount`. **This contract's names win:** `postedDateKind` and `recheckableCount`.

### `GET /v1/job-postings/{id}` (changed)

- **Auth required:** session. A malformed id, or a posting the session Candidate does not hold, is `404 not_found`, as today.
- **Success:** `200`, `JobPostingDetail` = the summary fields above (including `postedAt`, `postedOn`, `postedDateKind`, `ageDays`) plus the unchanged detail fields. Changes:
  - `hiddenReason`: the first reason for the session Candidate, or `null` when visible. A hidden posting **still returns 200**, opened by direct link or from any Application, sample or email link (AC-3.8, D9).
  - `rank`: `null` when hidden.
  - The other fields of a hidden posting are its stored values, unchanged. These include `status`, `skipReason`, `match`, `eligibility` and `technologies` (AC-3.1).
- **Web rules (not API):**
  - The notice text depends on `hiddenReason`.
  - The link to Job criteria is shown only for `off_target` and `below_seniority_floor` (P15).
  - No create-Application or Manual Application action appears when `hiddenReason !== null`.
  - The "Not checked yet" line shows only when `status === "not_checked" && hiddenReason === null`.
- **Errors:** `401`, `404`, `500`.

### `POST /v1/job-postings/links` (changed response only)

- **Auth required:** session and `x-csrf-token`. Request is unchanged: `{ url }`, strict.
- **Success:**
  - `201 { created: true, posting }` or `200 { created: false, posting }`, as today.
  - `posting.hiddenReason` is set when the posting is hidden for the session Candidate, and null otherwise.
  - A new posting that is hidden when stored gets status `not_checked` and is **not evaluated**: no model call and no spend (AC-7.1). The exceptions are a pre-filter skip (`skipped` / `not_software_role`, which is off-target) and an unsupported Application System (`skipped`). Both keep today's status.
  - A visible new posting is `checking` (or `waiting_to_be_checked` during the cost pause), as today.
  - A link with a date comes from an ATS lookup (Greenhouse, Lever, Ashby). A non-ATS link is undated, so hidden as `undated` (P2: no exemption).
  - A known link: no fetch and no backfill. Its `hiddenReason` reflects the stored facts.
- **Web:**
  - `created && hiddenReason` → `addJobLink.hidden.created`.
  - `!created && hiddenReason` → `addJobLink.hidden.existing`.
  - Both are followed by "View it" to `/postings/{id}`.
  - When `hiddenReason` is set, the success toast is not shown.
- **Errors:** unchanged: `422 job_link_empty`, `422 job_link_invalid`, `400`, `401`, `403`.

### `POST /v1/job-postings/check-again` (new)

- **Path constant:** `JOB_POSTINGS_CHECK_AGAIN_PATH = "/v1/job-postings/check-again"`.
- **Auth required:** session and `x-csrf-token`. Any signed-in Candidate may call it. It acts for the session Candidate only.
- **Request body:** absent, or exactly `{}` (`Content-Type: application/json`). Strict: any key is `400 bad_request`, with no `fieldErrors` and nothing claimed or queued. That covers `postingIds`, `candidateId` and `ids`. A non-object JSON body (`[]`, `null`, `"x"`) is also `400`. The client cannot choose which postings are queued.

```ts
export const checkAgainRequestSchema = z.object({}).strict()
export const checkAgainResponseSchema = z
  .object({
    /** Rows newly claimed for the session Candidate by this request. 0 when nothing was left to claim. */
    queued: z.int().nonnegative(),
    /**
     * Status the claimed rows were moved to. "checking": evaluation jobs were queued (the Operator).
     * "waiting_to_be_checked": no job queued, no model call, no spend. Every non-Operator gets this until
     * EPIC-0002 slice D (D13). Present also when queued is 0.
     */
    movedTo: z.enum(["checking", "waiting_to_be_checked"]),
  })
  .strict()
export type CheckAgainResponse = z.infer<typeof checkAgainResponseSchema>
```

- **Success:** `200`, `cache-control: no-store`, `CheckAgainResponse`. Examples: `{ "queued": 4, "movedTo": "checking" }` and `{ "queued": 0, "movedTo": "checking" }`.
- **Behaviour (one transaction, under `tenant.run`):**
  1. Lock the session Candidate's `job_criteria` row `FOR SHARE`, then build the visibility context from it.
  2. Claim, with `UPDATE candidate_posting … RETURNING`, every row of that Candidate whose status is `evaluation_failed` or `not_checked` and which is visible now. The new status is `movedTo`. `evaluation_failure` is left as stored.
  3. Operator only: insert one `evaluate.posting` job per claimed row (`{ postingId, candidateId }`, below) with `boss.insert` in the **same transaction**.
  4. Return `queued` = the number of claimed rows.

  The claim is the only dedupe. A second press, or a press while earlier jobs are pending, claims only rows that are failed or not-checked again, so the answer is often 0 (AC-7.5). Concurrent presses claim disjoint rows, so their `queued` values sum to the eligible total. If any step fails, the whole transaction rolls back: no status changes and no jobs.
- **What it ignores:** the tab, the Posting filter and the cursor (P13). Hidden rows are never claimed and keep their status and failure kind (AC-7.1). Rows in `checking`, `waiting_to_be_checked`, `ranked`, `skipped` or `excluded` are never claimed. Another Candidate's rows are never read or changed.
- **Pauses:**
  - Global pause: accepted and evaluated (P10, AC-7.9).
  - Cost pause: the Operator's rows still move to `checking` and get jobs. Each job then finds the cost pause and moves its row to `waiting_to_be_checked` with no model call (AC-7.4).
- **Spend:** the request itself spends nothing. Each job reserves at model-call time through `ModelGateway` against the installation-wide ceiling. No new budget, cap or price.
- **Errors:**

  | Status | Code | Message (exact) | When |
  |---|---|---|---|
  | 400 | `bad_request` | `The request is not valid.` | A body that is not absent or `{}`. |
  | 401 | `unauthenticated` | `Sign in to continue.` | No session cookie. |
  | 401 | `session_expired` | `Your session ended. Sign in with Google again to continue where you left off.` | Idle-expired or unknown session. |
  | 403 | `csrf_invalid` | `The request is missing a valid CSRF token.` | Missing, foreign or altered token. Checked after the session. |
  | 413 | `payload_too_large` | `The request body is too large.` | Global rule (over 1 MiB). |
  | 500 | `internal_error` | `Something went wrong.` | Any failure, including a lock or statement timeout. Rolled back: nothing claimed or queued. |

  No `404`, no `409` and no `429`. The claim is idempotent, and a press with nothing to claim is `200 { queued: 0 }`.
- **Web:**
  - `queued > 0 && movedTo === "checking"` → `postings.checkAgain.toast.queued`.
  - `queued === 0` → `postings.checkAgain.toast.nothingNew`.
  - (r1) `queued > 0 && movedTo === "waiting_to_be_checked"` → `postings.checkAgain.toast.waiting` (info tone, singular for 1, plural otherwise), announced through `postings.announce.waiting`. Never `toast.queued` in this case (per-candidate-tenancy r3, lines 282–307).
  - The three toast cases are exhaustive and checked in this order: `queued === 0` first, then `movedTo`.
  - A response that fails `checkAgainResponseSchema` → `postings.checkAgain.dialog.errorNet`.
  - After 200, invalidate `["job-postings"]`.

### `GET /v1/candidate-settings/job-criteria` (changed)

- **Auth required:** session.
- **Success:** `200`, `cache-control: no-store`:

```ts
export const jobCriteriaResponseSchema = z
  .object({
    minCoreMatchPercent: z.int().min(1).max(100),
    frameworks: z.array(z.string()),
    technologies: z.array(z.string()),
    /** NEW: the session Candidate's targets, unique, catalog order. */
    targetRoleFamilies: z.array(roleFamilySchema).min(1).max(13),
    /** NEW. */
    seniorityFloor: seniorityFloorSchema,
    version: z.int().positive(),
  })
  .strict()
export const DEFAULT_JOB_CRITERIA = Object.freeze({
  minCoreMatchPercent: 70, frameworks: [], technologies: [],
  targetRoleFamilies: DEFAULT_TARGET_ROLE_FAMILIES, seniorityFloor: DEFAULT_SENIORITY_FLOOR,
})
```

  A Candidate who never saved, including every Candidate after migration `0020`, reads `targetRoleFamilies` = the 9 defaults and `seniorityFloor: "hide_entry_level"`.
- **Errors:** `401 unauthenticated`, `401 session_expired`, `500 internal_error`.

### `PUT /v1/candidate-settings/job-criteria` (changed)

- **Auth required:** session and `x-csrf-token`. The limit of 10 saves per minute per session (v1.15.0, `429 too_many_requests` with `Retry-After`) is unchanged.
- **Request body** (strict; **all five fields required**, no partial update, no version field):

```ts
export const jobCriteriaRequestSchema = z
  .object({
    minCoreMatchPercent: z.int().min(1).max(100),
    frameworks: list,
    technologies: list,
    /** NEW: 1..13 entries, each an exact roleFamilySchema key, each at most once. Any order; stored in catalog order. */
    targetRoleFamilies: z.array(z.unknown()) /* refined per the fieldErrors table */,
    /** NEW: required. */
    seniorityFloor: seniorityFloorSchema,
  })
  .strict()
```

  The implementation must produce exactly the `fieldErrors` items in the table under "Error format". `jobCriteriaFieldErrors` stays the one mapping function that the API and the web MSW fake share.
- **Success:** `200`, the stored `JobCriteriaResponse`, `version + 1`. `targetRoleFamilies` comes back in catalog order: `["other","data_ml","senior_frontend"]` is stored and returned as `["senior_frontend","data_ml","other"]`.
- **Side effects:** under the existing `FOR UPDATE` on the Candidate's row.
  - When `minCoreMatchPercent`, `frameworks` and `technologies` are unchanged, there is no EPIC-0004 re-decision. Only `match_evidence` is restamped with the new version.
  - Otherwise the EPIC-0004 re-decision runs as today. It uses the minimum and the lists only. Families and the floor never change a status.
  - A change to families or the floor makes no AI call and no network fetch, records no spend, and changes no posting status, skip reason or Match evidence for any Candidate (AC-4.1, AC-4.2).
  - Only the session Candidate's board changes, on the next read.
  - Last save wins, as before.
- **Errors:**

  | Status | Code | When |
  |---|---|---|
  | 400 | `bad_request` + `fieldErrors` | Validation (table above). Nothing stored, version unchanged. |
  | 400 | `bad_request`, no `fieldErrors` | Unknown key (including `candidateId`), non-object body, malformed JSON. |
  | 401 | `unauthenticated` / `session_expired` | |
  | 403 | `csrf_invalid` | |
  | 429 | `too_many_requests` | Unchanged SEC-006 limit. |
  | 500 | `internal_error` | Rolled back: old criteria, version and statuses remain. |

- **Performance:** a save that changes only families or the floor finishes within 5 s at 5,000 postings (AC-9.1). It writes no posting rows apart from the `match_evidence` restamp.

### `POST /v1/applications` (changed: hidden refusal)

- **Auth required:** session and `x-csrf-token`. Body unchanged: `{ jobPostingId }`.
- **Order of checks** (one transaction, `job_criteria` locked `FOR SHARE`, as today):
  1. The session Candidate does not hold the posting → `404 not_found`.
  2. The posting is hidden for the session Candidate → **`409 posting_hidden`**. This also applies when an Application already exists for that requisition. Existing Applications are untouched and are still read through `GET /v1/applications/{id}`.
  3. The posting is not `ranked` → `409 application_not_eligible` (unchanged).
  4. Otherwise `201` / `200` as today.
- This covers Manual Applications. A Manual Application starts as a `prepared` Application from a `manual`-mode posting, through this route (AC-3.9, Gherkin "A Manual Application cannot be created from a hidden posting through the API"). The UI offers no such action on a hidden posting. The API refusal guards a stale page or a race with a save or with WAT midnight.

### `POST /v1/applications/{id}/sample` (changed: hidden refusal)

- Before the existing checks pass, if the Application's posting is hidden for the session Candidate → `409 posting_hidden`. Nothing changes.
- Existing samples already shown for review are unchanged (AC-3.9).
- The other routes keep their current rules and gain no hidden check: `POST …/sample/approve`, `…/queue`, `…/documents/generate`, `…/manual-complete` and the rest. Queued automatic Applications are dropped before submission by the not-ranked drop check, which now also requires visible. That is worker behaviour, with no contract change.

### `POST /v1/samples/prepare` (behaviour only)

The response shape is unchanged. Only postings that are visible for the session Candidate are candidates. If no visible candidates remain, `stoppedBy` can be `no_candidates`.

## Backend-only behaviour (no endpoint)

### Worker job payloads

| Queue | Payload (v1.18.0) | Producer | Scope in the worker |
|---|---|---|---|
| `evaluate.posting` (`EVALUATE_POSTING_QUEUE`, policy `standard`, `retryLimit: 2`, `retryDelay: 60`, backoff) | `{ postingId: string /* uuid */, candidateId?: string /* uuid */ }` | Check again: always sends `candidateId` through transactional `boss.insert`. Discovery, backfill and `spend.tick`: may omit it (they run as the Operator). | `CandidateScope.run(candidateId ?? operatorId)`. An unknown `candidateId` drops the job with one log line (ids only). |
| `discovery.daily` | `null`, unchanged | cron 08:00 WAT | Operator |
| `spend.tick` | `null`, unchanged | cron | Operator. Releases only the Operator's **visible** `waiting_to_be_checked` rows. |

- `candidateId` is optional, so jobs queued before the deploy (`{ postingId }`) still run as the Operator.
- `singletonKey` is ignored by `standard` queues and must not be relied on for dedupe. The `candidate_posting` claim dedupes.
- **Evaluator gate:** this is the first step, before the cost-pause check. The evaluator computes `hiddenReason` with the scope Candidate's context. When the posting is hidden, it reserves nothing, calls no model, and returns `"hidden"`. The row's status then depends on its prior status:
  - `checking` with a stored failure kind → `evaluation_failed`, keeping that kind.
  - `checking` without one → `not_checked`.
  - `waiting_to_be_checked` and `evaluation_failed` → unchanged.

  A model call already in flight finishes, and its verdict is recorded (AC-7.1).

Job data never carries titles, URLs, criteria or secrets.

### Ingestion

- **Readers:** `DiscoveredPosting` gains `postedAt: Date | null` and `postedDateKind: "published" | "updated" | null`. Fields per source are in `architecture.r1.md` "Verified source fields" and PRD AC-5.2.
- **Parsing and bounds** (AC-5.4), against the read moment:
  - Before 2000-01-01 WAT → undated.
  - More than 24 h ahead → undated.
  - Up to 24 h ahead → stored as the read moment.
  - A date-only value means 00:00 WAT.
  - A date-time without an offset is read as UTC.
- **New shared row:** stores `posted_at`, `posted_date_kind`, `seniority_marker`, and `role_family = classifyTitle(title)` when the posting is titled and passed the pre-filter.
- **Existing undated row:** `UPDATE job_posting SET posted_at, posted_date_kind WHERE id = $ AND posted_at IS NULL`. It is never overwritten (AC-5.6).
- **The run's Candidate's row:** visible → `checking` and queued; hidden → `not_checked`, not queued. When a backfill makes a `not_checked` row visible for the run's Candidate, it is claimed to `checking` and queued (AC-5.8). Other holders are not queued.

### Migration `0020-role-relevance`

The migration runs after `0016` to `0019` (EPIC-0002 A1) in the migrator's single transaction as the owner role. It is pure SQL plus frozen copies of the classifier, the seniority marker and the fold. It imports nothing from the app. If EPIC-0002 B1 takes `0020` first, rename it before it runs anywhere.

```sql
alter table job_posting
  add column posted_at timestamptz,
  add column posted_date_kind text check (posted_date_kind in ('published','updated')),
  add column seniority_marker text check (seniority_marker in ('entry','mid_plus','none')),
  add constraint job_posting_posted_pair check ((posted_at is null) = (posted_date_kind is null));

-- 0019's inline status check has a generated name: look it up in pg_constraint (contype 'c',
-- conrelid candidate_posting, definition mentions status); refuse unless exactly one matches.
alter table candidate_posting drop constraint <looked-up>,
  add constraint candidate_posting_status_check check (status in
    ('checking','waiting_to_be_checked','not_checked','ranked','excluded','skipped','evaluation_failed'));

alter table job_criteria
  add column target_role_families text[] not null default array[
    'senior_frontend','technical_lead','fullstack','product_engineering','software_engineering',
    'backend','mobile','platform_engineering','people_management']::text[]
    check (cardinality(target_role_families) between 1 and 13
       and target_role_families <@ array['senior_frontend','technical_lead','fullstack','product_engineering',
         'software_engineering','backend','mobile','platform_engineering','devops_platform','people_management',
         'data_ml','solutions_customer','other']::text[]),
  add column seniority_floor text not null default 'hide_entry_level'
    check (seniority_floor in ('all_levels','hide_entry_level'));
```

Data steps, in the same transaction:

1. Log the counts per family before the change.
2. As the Operator (`set_config('eve.candidate_id', …, true)`), reclassify every titled row with `prefilter_skip is null` using the frozen classifier, in one `unnest` batch:
   - `technical_lead` may become `people_management` through the frozen duty rule, using only the Operator's core items.
   - Rows with `prefilter_skip` set get `role_family = null`.
   - Reset the setting afterwards.
3. Write `seniority_marker` on every titled row. Untitled rows stay null.
4. Change nothing else: no status, skip reason, Match evidence or technologies, and no row deleted (AC-8.3).
5. For each Candidate in id order, count hidden rows per first reason under their defaulted criteria, then emit one JSON log line with the family counts before and after plus `[{ candidateId, hidden: { offTarget, belowSeniorityFloor, undated, olderThan60Days } }]`.
6. As the last statement, call `recordSchemaMarker(db, "0020-role-relevance")`. `SCHEMA_MARKERS` gains it, so the api and the worker refuse to boot without it.

No indexes are added. `down` is for development only:

- Drops the columns, the constraints and the marker.
- Sets `not_checked` rows to `checking`.
- Maps `platform_engineering` to `devops_platform` and the other three new keys to `other`.
- Restores the `0019` check.

This loses data. In production, roll back by restoring a backup. The live DB is at `0015-retention` and is not migrated in this run (AC-8.6).

Tests that break by design and must be updated, not deleted: `multi-candidate-migration.int-spec.ts`, `0011-frozen.spec.ts` RF-33, `0018-owner-preferences.spec.ts`, the golden snapshots `owner-regression` and `job-postings-page` (separate commits with stated reasons), and the cursor `TIER_HASH`. See `architecture.r1.md` "Migration interplay".

### Other

- `NotificationRepository.dailySummaryFacts`: the skipped and failure lists include only postings visible for the Operator. No new line and no email contract change (AC-3.10).
- Compose gives the worker `ANTHROPIC_API_KEY: ${ANTHROPIC_API_KEY:-}` and `ANTHROPIC_MODEL: ${ANTHROPIC_MODEL:-claude-haiku-5-5}` (AC-7.2, DevOps).
- Cross-Candidate registry gains `POST /v1/job-postings/check-again`, of kind "create for session Candidate". Proof: B's press claims and queues only B's rows, and A's rows and jobs are unchanged. The `PUT /v1/candidate-settings/job-criteria` proof extends to the two new fields.

## Extra-fields policy (decided)

- **Requests:** strict everywhere. An unknown key is `400 bad_request`, with no `fieldErrors` and no side effect. This holds for the Check again body and the Job criteria PUT, including any key that names a Candidate or posting. Query strings on PUT and POST routes are not read: a `?candidateId=` is ignored, and the action applies to the session Candidate.
- **Responses:** every response schema stays `.strict()`. Every new field is **required**, not optional. The api, web and worker ship together (one roll), and web MSW fakes and fixtures must send every new field. A v1.17 web against a v1.18 api is not supported.

## Gherkin responsibility map and coverage

Responsibility values:

- **backend:** an api or worker handler, migration or classifier owns the behaviour.
- **frontend:** a UI-only rule or text.
- **devops:** compose, environment or rollout.
- **qa-only:** verified by the test harness or a manual run, with no product handler of its own.

Groups with both owners list backend first. Test columns stay `pending` until the implementation and QA tasks fill them.

| Acceptance ID | Scenario tag(s) | Feature : scenario group (lines) | Responsibility → endpoint or handler | Handling | Test path and case | Observed result |
|---|---|---|---|---|---|---|
| AC-1.1, 1.2 | @happy | role-family-catalog: catalog of 13 keys; old keys accepted (22–31) | backend → `roleFamilySchema`, `GET /v1/job-postings?families=` | 13-key enum; all accepted as a filter | pending | pending |
| AC-1.2 | @happy | role-family-catalog: labels in order, same label everywhere, old labels gone (33–79) | frontend → `roleFamilyLabel` / copy-deck `family.*` | Labels are web copy; the API sends keys | pending | pending |
| AC-1.3 | @happy @boundary @sad | role-family-catalog: fixture table, precedence, devops narrowing, folding, whole words, duties never decide, untitled (84–247) | backend → `classifyTitle` in `ranking.ts` | Word lists per architecture.r1 | pending | pending |
| AC-1.4 | @happy | role-family-catalog: last tier for new families; every ranking reader (252–297) | backend → `TIER`, `tierSql`, `rankPostings` | New keys tier 2 | pending | pending |
| AC-1.8 | @happy @sad | role-family-catalog: store-time family; lead↔management only (301–345) | backend → `insertPostingOnce`, `posting-verdict.ts` | Shared fact; reconcile rule | pending | pending |
| AC-1.5, 2.1 | @happy | target-families: fields shown, one Save, defaults visible (28–75) | frontend; backend → `GET job-criteria` | GET returns defaults | pending | pending |
| AC-1.5, 2.1, 4.2 | @happy @duplicate | target-families: add/remove family, show all levels, combined save, one/thirteen families, CSRF sent, same save twice (76–124, 236–242) | backend → `PUT job-criteria`; frontend sends all five fields + CSRF | 200, version+1, catalog order | pending | pending |
| AC-1.5 | @validation | target-families: UI refusal of zero families, message cleared, other input kept (128–153) | frontend → `jobCriteria.families.errorNone` | No request sent | pending | pending |
| AC-1.9, 2.1 | @validation | target-families: API refusals for families, absent fields, bad floor; any-order accepted (157–218) | backend → `PUT job-criteria` | `400 bad_request` + `fieldErrors` table | pending | pending |
| AC-4.2 | @sad | target-families: server error keeps unsaved input (222–232) | frontend → `C-JC-SAVE-ERR-*`; backend 500 rollback | Rollback | pending | pending |
| AC-1.5, 1.9 | @permission | target-families: no session, bad CSRF, read without session (246–281) | backend → global guard | 401 / 403 exact messages | pending | pending |
| AC-1.5, 1.9 | @permission | target-families:298 (was 269) "A save body naming another Candidate's id is refused and neither Candidate's Job criteria change" | backend → `PUT job-criteria` strict body | (r1) Resolved: `400 bad_request`, no `fieldErrors`; both Candidates' families and criteria versions unchanged | pending | pending |
| AC-1.5, 2.1 | @happy | target-families: accessibility, legend name (285–291) | frontend | — | pending | pending |
| AC-4.2 | (race) | target-families: two tabs, last save wins (295–301) | backend → `PUT` without version | Unchanged | pending | pending |
| AC-2.2–2.4 | @happy @boundary @sad | seniority-floor: every group (26–230) | backend → `seniority.ts` marker + visibility | `entry`/`mid_plus`/`none`; floor compare | pending | pending |
| AC-1.7, 3.1 | @happy @sad | hidden-board: off-target rules, untitled, facts unchanged, not a status (47–177) | backend → `visibility.ts` in list | Hidden rows excluded | pending | pending |
| AC-3.2 | @happy | hidden-board: no tab under any filter; totalCount; waitingToBeCheckedCount; criteria empty state (107–163) | backend → `GET /v1/job-postings` | Visible-only counts | pending | pending |
| AC-3.3 | @happy | hidden-board: ranks over visible ranked (181–220) | backend → `rankedRows`, `ranksOf` | Rank among visible | pending | pending |
| AC-3.4 | @happy @empty-state | hidden-board: hiddenCounts per first reason, ignore tab, filter and cursor, zeros (224–264) | backend → `hiddenCounts` aggregate | AC-3.4 order | pending | pending |
| AC-3.5 | @happy @boundary | hidden-board: hidden-count line text, link, absent at zero, ignores filter, a11y (268–338) | frontend → `postings.hidden.*` from `hiddenCounts` | — | pending | pending |
| AC-3.6 | @empty-state | hidden-board: empty tab + line, filter empty, all-hidden state, first-run (342–398) | frontend (derivation in "GET /v1/job-postings" rules); backend counts | — | pending | pending |
| AC-3.7 | @happy @sad @validation | hidden-board: filter panel = targets; non-target URL accepted; 13 keys valid; cursor across save (402–471) | backend → `targetRoleFamilies`, `families` param, cursor; frontend panel | Empty 200 for non-target | pending | pending |
| AC-3.11 | @duplicate | hidden-board: no second row; hiding clears no column (475–487) | backend → requisition uniqueness | Unchanged | pending | pending |
| AC-3.4 | @permission | hidden-board: visitor gets nothing (491–496) | backend → guard | 401 | pending | pending |
| AC-3.2 | @manual | hidden-board: discovery while paging (500) | qa-only | Manual | pending | pending |
| AC-3.8 | @happy @sad | applications-and-links: detail opens, notice reason, link only for setting reasons, no rank, no create action, each linking surface, visible has no notice (28–110) | backend → `GET /v1/job-postings/{id}` `hiddenReason`, `rank`; frontend notice and actions | 200 for hidden | pending | pending |
| AC-3.8 | @permission | applications-and-links: detail needs session (111–117) | backend guard + frontend return path | Unchanged | pending | pending |
| AC-3.9 | @happy | applications-and-links: submission queue, drop on hide or age, sample queue, visible again picked (121–153, 176–182) | backend → `SubmissionRepository`, `SampleRepository` visibility | ranked AND visible | pending | pending |
| AC-3.9 | @sad | applications-and-links:154 and per-candidate:151 Manual Application refused via API | backend → `POST /v1/applications` | `409 posting_hidden`, message `api.error.posting_hidden` (r1). Scenario lines 160 quote the r0 text: BLOCKER[gherkin] | pending | pending |
| AC-3.9 | @happy | applications-and-links: existing records keep status and link (161–175) | backend (no change) | Unchanged | pending | pending |
| AC-3.10 | @happy | applications-and-links: daily summary lists; no hidden line (186–204) | backend → `dailySummaryFacts` | Visible only | pending | pending |
| AC-4.1–4.4 | @happy @duplicate @empty-state | settings-apply: PRD example, no AI, fetch or spend, show/hide on next load, all stored postings, status unchanged, no re-decision, combined save (26–135, 201–215) | backend → `PUT job-criteria` restamp-only path + read-time visibility | — | pending | pending |
| AC-4.2 | @sad | settings-apply: failed save keeps visibility (136–143) | backend rollback; frontend keeps input | — | pending | pending |
| AC-4.3, 7.3, 7.10 | @happy @sad | settings-apply: not_checked not sent by save, All only, counted by Check again, not waiting, label differs, hidden again (147–197) | backend → status `not_checked`, `recheckableCount`; frontend `posting.status.notCheckedYet` | — | pending | pending |
| AC-4.1, 7.1 | (race) | settings-apply: in-flight verdict recorded; two saves (219–235) | backend → evaluator | Unchanged | pending | pending |
| AC-5.1–5.4 | @happy @boundary @sad @validation | posted-date: source fields, units, fallbacks, offset-less, invalid values, bounds, date-only (55–348, 533) | backend → source readers + `DiscoveryPipeline.store` | Strict parsing | pending | pending |
| AC-5.5, 5.7, 7.10 | @happy @sad | posted-date: undated stored as not_checked; paste result names reason; visible paste no reason (352–398) | backend → paste `posting.hiddenReason`, status; frontend `addJobLink.hidden.*` | — | pending | pending |
| AC-5.6, 5.8 | @happy @sad @duplicate | posted-date: backfill, never overwrite, Himalayas, re-paste no fetch, queue on visible, failed not queued, stays hidden, cost pause, two reads, two sources (402–529) | backend → `insertPostingOnce` backfill + `storeOnce` claim | — | pending | pending |
| AC-6.1, 6.2, 6.5, 6.6 | @boundary @happy | posting-age: 30/31/60/61, WAT vs UTC, browser zone, server age, no midnight job, recompute (25–110, 191–238) | backend → `ageDays`, cutoff in `visibility.ts` | Per read | pending | pending |
| AC-6.3, 6.4 | @happy @boundary @sad | posting-age: label on row, card and detail; every tab; age 30 none; text not colour; detail date; hidden detail date; undated none (114–187) | frontend → `posting.age.*`, `postingDetail.posted/updated.label`; backend `postedOn`, `postedDateKind`, `ageDays` | — | pending | pending |
| AC-7.1 | @happy @sad | evaluation-of-hidden: discovery, paste, cost-pause release, Check again skip hidden; return-state outline; waiting stays; age past 60; not_checked again; failure kind kept (30–151) | backend → evaluator gate, `storeOnce`, `waitingIds` | Gate first | pending | pending |
| AC-7.1 | (race) | evaluation-of-hidden: in-flight call finishes (155–169) | backend → evaluator | Verdict recorded | pending | pending |
| AC-7.8 | @happy | evaluation-of-hidden: no live Anthropic call (173–179) | qa-only | Gateway fakes | pending | pending |
| AC-7.2 | @happy | check-again: worker compose env, config resolution, no other change, key only server-side (52–87) | devops → `compose.yaml` worker env; backend `worker.config.ts` (already parses) | — | pending | pending |
| AC-7.3, 7.10 | @happy @empty-state @boundary | check-again: combined count, per-status table, hidden in neither, every kind, page-level placement, filter ignored, shown regardless of key, absent states, count 1 (92–256) | backend → `recheckableCount`, `waitingToBeCheckedCount`; frontend panel placement and visibility | — | pending | pending |
| AC-7.3, 7.5 | @happy | check-again: confirmation, cancel, confirm → response and toast, failure kind kept while checking (197–230) | backend → `POST check-again`; frontend dialog and toasts | `{ queued, movedTo }` | pending | pending |
| AC-7.4, 7.9 | @happy @sad | check-again: metered calls, ranks, ceiling mid-queue, count moves, cost-pause release visible only, cost pause no call, global pause evaluates and then feeds after resume, both pauses, no new budget, hidden not queued (260–377) | backend → jobs + evaluator + `spend.tick` | — | pending | pending |
| AC-7.5 | @duplicate | check-again: twice, while queued, waiting not re-queued, discovery-queued not doubled, after drain (381–420) | backend → claim `UPDATE … RETURNING` | Claim dedupes | pending | pending |
| AC-7.5 | @manual | check-again: two at the same moment (422) | qa-only (backend claim guarantees disjoint) | Manual | pending | pending |
| AC-7.5 | @permission | check-again: CSRF outline, no session, expired session (432–461) | backend guard; frontend sign-in redirect | 403 / 401 | pending | pending |
| AC-7.5 | @permission | check-again:462 body names a posting id; per-candidate:303 body names a Candidate | backend → strict body | `400 bad_request`, nothing queued | pending | pending |
| AC-7.6, 7.7 | @sad | check-again: precondition fails again with the same kind; lines still say what to fix; new kind recorded (471–503) | backend → evaluator; frontend failure lines | — | pending | pending |
| AC-7.2–7.4, 5.6 | @happy | check-again:507 morning recovery on a test DB | qa-only (integration across backend and devops) | Test DB | pending | pending |
| AC-7.7, 3.10 | @happy | evaluation-failure-lines: all groups (26–80) | frontend → `posting.failure.*`; backend summary has no evaluation-failure entries (no change) | — | pending | pending |
| AC-8.1–8.3 | @happy @sad @duplicate @empty-state | migration: columns, not_checked, defaults for every Candidate, ordering after 0019, marker, no delete, reclassify, Operator core items only, markers, null for prefilter, logs, no AI or network, statuses unchanged, no re-decision, idempotent, empty DB, rollback (31–183, 240–261) | backend → `0020-role-relevance` + `0020-frozen.spec.ts` | — | pending | pending |
| AC-8.4 | @happy | migration: all undated and hidden, board explains, first-reason counting (187–204) | backend counts; frontend all-hidden state | — | pending | pending |
| AC-8.5 | @happy | migration: live distribution shape; second Candidate (208–236) | backend (int-spec) / qa | — | pending | pending |
| AC-8.6 | @manual | migration: live DB not migrated; cutover preconditions (265–280) | devops / qa-only | Manual | pending | pending |
| AC-9.1 | @boundary @manual | migration: list p95 at 5,000; save within 5 s; VPS p95 (284–309) | backend (perf int-spec); qa-only (VPS) | — | pending | pending |
| AC-1.5–1.7, 2.1, 2.2, 3.1, 4.1 | @happy | per-candidate: defaults, per-Candidate saves, other board unchanged, hidden per Candidate, floor per Candidate, undated for all (31–86) | backend → `tenant.run` scoping of criteria + visibility | RLS | pending | pending |
| AC-3.2–3.4, 3.6, 3.7 | @happy @empty-state | per-candidate: counts per Candidate (both sides), first run, ranks, filter panel (90–137) | backend → list aggregate in scope | — | pending | pending |
| AC-3.8–3.10, 4.3 | @happy @sad | per-candidate: notice per Candidate, Manual Application refusal, Operator summary, not_checked per Candidate (141–176) | backend → detail, `POST /v1/applications` 409, summary | — | pending | pending |
| AC-1.8, 5.1, 5.6, 5.8 | @happy @sad | per-candidate: shared flip, shared date and age, backfill for every holder, queue only discovering Candidate, others see Not checked yet (180–233) | backend → shared columns + `storeOnce` | — | pending | pending |
| AC-7.1 | @sad | per-candidate: visibility against the evaluating Candidate (237–246) | backend → evaluator scope `candidateId` | — | pending | pending |
| AC-7.3–7.5, 7.10 | @happy @duplicate @sad | per-candidate: Operator claims own rows; non-Operator → waiting, no call; twice; other's rows untouched; release Operator only (250–302) | backend → `POST check-again` `movedTo`, `spend.tick`; frontend → `postings.checkAgain.toast.waiting` (r1) for `queued > 0 && movedTo = waiting_to_be_checked`, `toast.queued` for `checking`, `toast.nothingNew` for 0 | — | pending | pending |
| AC-7.4 | @happy | (r1) Ranked-tab waiting notice variant per Candidate (copy-deck.r1 `postings.waitingNotice.*`; no Gherkin scenario quotes it yet) | backend → `GET /v1/job-postings` `waitingReason`; frontend → `.text` for `cost_pause`, `.textInvitee` for `checks_not_enabled`, none for `null` | Operator → `cost_pause`; others → `checks_not_enabled` | pending | pending |
| AC-7.5 | @manual | per-candidate: simultaneous Operator and non-Operator (313) | qa-only | Manual | pending | pending |

No backend scenario lacks an endpoint or handler. Both open points from Gherkin r2 are resolved: `409 posting_hidden`, and a strict body refused with `400`. (r1) Gherkin r3 asserts the line-298 refusal as `400`, which matches. The waiting-notice variant has a handler (`waitingReason`) but no scenario; the Gherkin owner may add one (see blockers).

## Known risks and trade-offs

- Read-time visibility adds one aggregate per list request. It is fine up to about 50k held rows per Candidate. Beyond that, add `job_posting(posted_at)` and partial `candidate_posting(candidate_id, status)` indexes, or cache per (Candidate, criteria version, WAT day). There is no index in this epic.
- Check again can claim about 929 rows and insert as many jobs in one transaction. The insert is bounded by the Candidate's held rows, and there is no rate limit because the claim is idempotent. Security may want a per-session limit later.
- `waitingReason` costs one Operator lookup per list request, and only when `waitingToBeCheckedCount > 0`. It runs in the same transaction as the page query. When EPIC-0002 slice D lands, `checks_not_enabled` must be recomputed per Candidate (checks on or off), not removed.
- Required new response fields (including r1 `waitingReason`) break any web build or fake that does not send them. That is accepted under the one-roll deploy.
- `TIER_HASH` changes, so every outstanding cursor returns 400 once after the deploy.
- `targetRoleFamilies` and `seniorityFloor` live on `job_criteria`. EPIC-0002 B2 must copy them into Job Preferences, or the table drop loses them (architecture.r1 "B2 carry-over").

## Changelog

| Version | Date | Changes |
|---|---|---|
| v1.18.0 (r1) | 2026-10-24 | Amends the unreleased v1.18.0. `JobPostingsResponse` gains required `waitingReason` (`waitingReasonSchema` = `cost_pause` \| `checks_not_enabled`, nullable). New export `waitingReasonSchema`. `posting_hidden` message is now copy-deck `api.error.posting_hidden`. Check again waiting toast is `postings.checkAgain.toast.waiting`. |
| v1.18.0 | 2026-10-24 | EPIC-0006. `roleFamilySchema` grows to 13 keys: adds `software_engineering`, `platform_engineering`, `data_ml`, `solutions_customer`, and narrows `devops_platform`. Exhaustive maps over `roleFamily` must add them. `jobPostingStatusSchema` gains `not_checked`. New exports: `hiddenReasonSchema`, `postedDateKindSchema`, `seniorityFloorSchema`, `hiddenCountsSchema`, `DEFAULT_TARGET_ROLE_FAMILIES`, `DEFAULT_SENIORITY_FLOOR`, `JOB_POSTINGS_CHECK_AGAIN_PATH`, `checkAgainRequestSchema`, `checkAgainResponseSchema`. `JobPostingSummary` gains required `postedAt`, `postedOn`, `postedDateKind`, `ageDays` and `hiddenReason`. `rank` is null when hidden, and `evaluationFailure` is non-null only for `evaluation_failed`. `JobPostingsResponse` gains required `hiddenCounts`, `recheckableCount` and `targetRoleFamilies`, and every count covers visible postings only. New `POST /v1/job-postings/check-again` (strict empty body, `{ queued, movedTo }`, CSRF). Job criteria GET and PUT gain `targetRoleFamilies` and `seniorityFloor`, both required on PUT. `fieldErrors` gains fields `targetRoleFamilies` and `seniorityFloor` and problems `too_few_entries` and `unknown_entry`. New `ApiErrorCode` `posting_hidden` (409) on `POST /v1/applications` and `POST /v1/applications/{id}/sample`. The `evaluate.posting` payload gains optional `candidateId`. Migration `0020-role-relevance` and schema marker. Old cursors return 400 once (`TIER_HASH`). |
| v1.17.0 | 2026-10-23 | Slice 9 (see EPIC-0001 handoff). |

## Development setup

Unchanged (EPIC-0001). Integration tests need Docker for Testcontainers. The migration needs `0016` to `0019` applied first. On a fresh test database, `migrate` applies everything in order. Do not run `0020` against `eve-postgres-1` in this run (AC-8.6).

## Blockers and repair handoff

- (r1) **Closed** BLOCKER[copywriter] (non-Operator toast, waiting-notice variant, `posting_hidden` message): answered by `copy-deck.r1.md` and applied above.
- (r1) **Closed** BLOCKER[gherkin] for `target-families-and-seniority-settings.feature:269`: Gherkin r3 (line 298) asserts `400 bad_request` with both Candidates unchanged, which matches the strict body.
- (r1) **BLOCKER[gherkin]**: `hidden-postings-applications-and-links.feature:160` and `per-candidate-tenancy.feature:160` quote the r0 message "This Job Posting is hidden from your board. No new Application can start from it." The contract message is now `api.error.posting_hidden`: "This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why."
  - Fix: quote the new text, or assert by key `api.error.posting_hidden`.
  - Authority: `copy-deck.r1.md` row `api.error.posting_hidden` and its BLOCKER[gherkin].
  - Route: controller → Gherkin owner. Blocks QA test authoring for those two lines only.
- (r1) **BLOCKER[gherkin]** (non-blocking): no scenario asserts the waiting-notice variant (`waitingReason` → `postings.waitingNotice.text` / `.textInvitee`). Proposed: one per-candidate-tenancy scenario where the Operator and Kofi each hold one visible `waiting_to_be_checked` posting and see their own variant, plus `waitingReason: null` at count 0. The EPIC-0001 scenarios WEB-39 and `discovery.feature:250` that quote the old notice are carried from copy-deck r1, not owned here.
- **Carried, not owned here:** BLOCKER[devops] from architecture.r1. The live DB is at `0015-retention`, and applying `0020` needs the owner-approved EPIC-0002 `0016` to `0019` cutover.

## Cost reporting

Mode: reporting_only. Whole-feature estimate: **Estimate unavailable**, because no model pricing or attempt telemetry is available to this session (same as the PRD). **Actual cost unavailable** for this contract session. Live AI spend for Check again is excluded (D12) and bounded by the installation ceiling.

## TL;DR for downstream agents

Contract `v1.18.0`, in this file. `packages/contracts` is unchanged by this task, and the implementation task writes the zod shapes above exactly.

**Visibility.** A posting is hidden per session Candidate when it is off-target, below the floor, undated, or older than 60 WAT days. Hidden is computed at read time and never stored. Hidden postings appear on no tab and count in no total. `rank` is null for them.

**Job postings.**

- `GET /v1/job-postings` adds `hiddenCounts {offTarget, belowSeniorityFloor, undated, olderThan60Days, total}`, `waitingReason` (r1), `recheckableCount` (visible `evaluation_failed` + `not_checked`) and `targetRoleFamilies`. Every count is visible-only.
- Each summary adds `postedAt`, `postedOn` (WAT date), `postedDateKind` (`published`|`updated`), `ageDays` and `hiddenReason`. All are required fields.
- `status` gains `not_checked`. `roleFamily` has 13 keys.
- Detail and paste responses carry `hiddenReason`. A hidden detail is still 200.

**Check again.** New `POST /v1/job-postings/check-again`: session and CSRF, body absent or `{}` (any key → 400). It claims the session Candidate's visible failed and not-checked rows in one transaction and returns `{ queued, movedTo }`. `movedTo` is `checking` with jobs `{ postingId, candidateId }` for the Operator, and `waiting_to_be_checked` with no jobs for anyone else until EPIC-0002 slice D.

**Job criteria.** GET and PUT add `targetRoleFamilies` (1 to 13, unique, known keys, returned in catalog order) and `seniorityFloor` (`all_levels`|`hide_entry_level`). Both are required on PUT. New field problems: `too_few_entries` and `unknown_entry`. A families- or floor-only save restamps and re-decides nothing.

**Hidden refusal.** `POST /v1/applications` (including Manual Applications) and `POST /v1/applications/{id}/sample` refuse a hidden posting with a new `409 posting_hidden`, message (r1): "This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why."

**Waiting notice (r1).** `GET /v1/job-postings` adds required `waitingReason` (`cost_pause` | `checks_not_enabled` | `null`). `null` when nothing waits; `cost_pause` for the Operator; `checks_not_enabled` for everyone else. The web picks `postings.waitingNotice.text` or `.textInvitee` from it. A non-Operator Check again with `queued > 0` shows `postings.checkAgain.toast.waiting`.

**Migration.** `0020-role-relevance` adds the shared date and marker columns, the `not_checked` check, and the two `job_criteria` columns with defaults. It reclassifies families with a frozen classifier, logs hidden counts per Candidate, and records a schema marker.

**Gherkin.** The responsibility map above covers all 13 features.

**Blockers (r1).** BLOCKER[gherkin]: two scenarios (applications-and-links:160, per-candidate:160) quote the old `posting_hidden` message. BLOCKER[gherkin], non-blocking: no scenario for the waiting-notice variant. The r0 copywriter and line-269 blockers are closed.
