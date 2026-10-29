# EPIC-0008 API contract handoff: Stack posts Alert feeds per Candidate

> **r2 (owner decision OWN-1, 2026-10-28).** `GET /v1/stack-posts/alert-feeds` and `GET /v1/stack-posts/hiring-feeds` gain `globalPaused: boolean`, still in v1.22.0 (the same unmerged bump). The verification `PUT` routes return the same schemas, so their `200` bodies carry it too. Source: `control_state.global_paused`, read inside the caller's `CandidateTx` (the same row and column `GET /v1/controls` returns as `globalPaused`). Pause flag only: no `globalPausedAt`, cost pause or spend data. Served during both pauses, to every Candidate, Operator or invitee. Reason: since EPIC-0002 A2, `GET /v1/controls` is behind the `spend` feature and answers `409` for invitees until slice D, so the web's Alert feeds and Hiring feeds pause notes now read `globalPaused` from their own feeds query. This adds a field to two strict response schemas; no request, path, status code or error message changes. EPIC-0007's Hiring response gaining the field is noted in `EPIC-0007-hiring-posts/follow-ups.md`.

> **r1 (merge of `origin/main` `a16ccdc`, 2026-10-28).** EPIC-0002 slice A2 (PR #51) merged first and took migrations `0022-candidate-binding` and `0023-runtime-no-temporary` and contract v1.21.0. Per D19 this contract is now **v1.22.0** (was v1.21.0) and its migration is **`0024-alert-feed-candidate-verification`** (was `0022-alert-feed-candidate-verification`); every number below is updated. Behaviour, endpoints, fields, codes and messages are unchanged. Under A2's binding migration the new table's `<table>_candidate` policy is the one A2 gives every Candidate table (bound Candidate AND `eve.candidate_id`), and the in-migration copy binds the transaction to the Operator before inserting. In A2's cross-Candidate registry, `PUT /v1/stack-posts/alert-feeds/verification` is `own-scope` (it was `operator-only`): owner decisions D12 and D15 supersede EPIC-0002 r5 K6 and D24 for this route.

Task: `contract`. Author: Backend Engineer session. Base: branch `feat/epic-0008-stack-feeds-per-user` at `8d01aba` (merge of `origin/main` `d5dbf1b`). Contract version: **v1.22.0**.

Inputs (sha256, first 12): `prd.md` `7647e1ba37a2`, `architecture.md` `369623bc8407` (binding), `design-spec.md` `40e20d82c301`, `copy-deck.md` `e70860e3957a`, `overnight-decisions.md` (OD-1 to OD-7, OD-D1 to OD-D8, GH-1 to GH-6, OD-C1 to OD-C6, AR-1 to AR-12, and BE-1 to BE-8 added by this pass), the seven `gherkin/*.feature` files (173 scenarios, hashes in `backend-spec.md`), and `packages/contracts/src/stack-posts.ts` at v1.20.1 (`d2a233bb9579`).

This document is self-contained. Frontend, DevOps, Security and QA build against it without reading the architecture.

## What changes, in one paragraph

Each Candidate gets their own Stack posts permitted-use record in a new table, `alert_feed_candidate_verification`. `PUT /v1/stack-posts/alert-feeds/verification` keeps its path, body and response, and loses its Operator-only rule: every Candidate saves their own row. `GET /v1/stack-posts/alert-feeds` returns the caller's own row as `verification`. Registration's `409 alert_feeds_not_verified`, the scheduled read's `skipped_unverified` and the daily summary's Stack posts parts all read the caller's (or summary Candidate's) own row. No path, request field, status code or error message changes. No `ApiErrorCode` is added. The one response that disappears is `404 not_found` from the PUT. r2 (OWN-1) adds one response field, `globalPaused`, to `alertFeedsResponseSchema` and `hiringAlertFeedsResponseSchema`.

## Base URL

Unchanged. Local API: `http://127.0.0.1:3000`, reached through the Vite dev proxy. Production: the dashboard's own origin. Every path is under `/v1`.

## Authentication

Unchanged (global `AuthGuard`, `apps/api/src/auth/auth.guard.ts`). Every route below needs the Candidate's session cookie. `PUT`, `POST` and `DELETE` also need the `x-csrf-token` header carrying `csrfToken` from `GET /v1/session`.

| Failure | Status | `code` | `message` |
|---|---|---|---|
| No session cookie | 401 | `unauthenticated` | `Sign in to continue.` |
| Cookie present but no live session row (idle 14 days, or deleted, for example by EPIC-0002 revocation) | 401 | `session_expired` | `Your session ended. Sign in with Google again to continue where you left off.` |
| Write with a session but no valid CSRF token | 403 | `csrf_invalid` | `The request is missing a valid CSRF token.` |

Order: session, then CSRF, then the route. A refused request changes nothing and makes no outbound request. A 401 also clears the session cookie. No route in this document checks the Candidate's role.

## Common response envelope

None. A success body is the resource itself. Every route below sends `cache-control: no-store`.

## Error format

Unchanged (`apiErrorResponseSchema`, strict):

```ts
{ error: { code: ApiErrorCode, message: string, fieldErrors?: StackPostsFieldError[] /* at least 1 when present */ } }
// StackPostsFieldError = { field: "url" | "label" | "verifiedOn" | "verificationBasis" | "page", position: null, problem: StackPostsFieldProblem }
```

`message` is always the fixed text for `code` (`API_ERROR_MESSAGES`, `apps/api/src/http/api-exception.ts`). It never echoes input. `Retry-After` is a header only, sent with `service_unavailable` from registration.

Codes used in this document, all existing:

| `code` | Status | `message` (exact) |
|---|---|---|
| `bad_request` | 400 | `The request is not valid.` |
| `alert_feeds_not_verified` | 409 | `Record the permitted-use verification for Google Alerts feeds before registering a feed.` |
| `service_unavailable` | 503 | `The service is unavailable. Try again shortly.` |
| `not_found` | 404 | `Not found.` |
| `internal_error` | 500 | `Something went wrong.` |

The 409 text is unchanged (OD-C1). It names no person and neither list. The Hiring endpoint returns the same text.

---

## Endpoints

### `GET /v1/stack-posts/alert-feeds` (behaviour change)

Path constant: `ALERT_FEEDS_PATH`.

- **Auth required:** Candidate session, any Candidate. No CSRF. No role check.
- **Query parameters:** none. Unknown parameters are ignored.
- **Request body:** none.
- **Success:** `200` `AlertFeedsResponse` (`alertFeedsResponseSchema`, strict; r2 adds the required `globalPaused`):

  ```ts
  {
    verification: { verifiedOn: string /* YYYY-MM-DD */, verificationBasis: string, updatedAt: string /* ISO date-time, ms, Z */ } | null,
    feeds: AlertFeed[],   // oldest first; never a full URL
    limit: 10,
    globalPaused: boolean // r2 (OWN-1)
  }
  // AlertFeed = { id: uuid, label: string | null, maskedUrl: string /* "…" + last 6 digits */, createdAt: string,
  //               lastReadAt: string | null, failure: { reason: AlertFeedFailureReason, at: string } | null }
  ```

  ```json
  {
    "verification": { "verifiedOn": "2026-10-21", "verificationBasis": "Bola's basis", "updatedAt": "2026-10-21T09:00:00.000Z" },
    "feeds": [
      { "id": "0d4a2c3e-6f7b-4c1d-9a0e-5b8f1e2d3c4a", "label": "React posts", "maskedUrl": "…654321",
        "createdAt": "2026-10-22T08:00:00.000Z", "lastReadAt": "2026-10-28T07:00:03.000Z", "failure": null }
    ],
    "limit": 10,
    "globalPaused": false
  }
  ```

  No record and no feeds: `{ "verification": null, "feeds": [], "limit": 10, "globalPaused": false }`.
  No record but feeds saved before EPIC-0008 (OD-7): `{ "verification": null, "feeds": [ …1 to 10 feeds… ], "limit": 10, "globalPaused": false }`.

- **Fields:**
  - `verification` (**v1.22.0**): the session Candidate's own `alert_feed_candidate_verification` row, mapped field by field: `verifiedOn` (calendar date), `verificationBasis` (the caller's own text, as stored, trimmed), `updatedAt` (ISO date-time). `null` when the caller has no row. Another Candidate's row, the caller's own Hiring record and the legacy `alert_feed_verification` row never affect it. After the migration the Operator's row holds the copied values (see Migration).
  - `feeds`: the session Candidate's `alert_feed` rows, ordered `created_at`, then `id`. Unlike the Hiring list, `feeds` **can be non-empty while `verification` is `null`**: an invitee who registered feeds before EPIC-0008 keeps them (OD-7). The web keys the not-recorded state on `verification === null` and the body variant on `feeds.length` (design S1 steps 4 and 5).
  - `limit`: always `10`.
  - `globalPaused` (**r2, OWN-1**): `true` while the global pause is on. Source: `control_state.global_paused`, read inside the same `CandidateTx` as `verification` and `feeds` (the value `GET /v1/controls` returns as `globalPaused`). Pause flag only: no `globalPausedAt`, cost pause or spend data. The cost pause never sets it. Every Candidate gets it, Operator or invitee; an invitee needs no `spend` feature. The web's Alert feeds pause note reads it, not `GET /v1/controls`.
  - No role field. The body holds exactly `verification`, `feeds`, `limit` and `globalPaused` (`canRecordVerification`, `role` and `isOperator` never appear; the schema is strict).
- **Consistency:** `verification`, `feeds` and `globalPaused` are read in one `CandidateTx` (one snapshot).
- **Errors:** 401 `unauthenticated` / `session_expired`; 500 `internal_error`.
- **Notes:** no outbound request, no AI, no spend. Served during both pauses (global and cost); during the global pause `globalPaused` is `true`. The basis appears only in the caller's own response.
- **Tenancy:** forced RLS plus `where candidate_id = <session Candidate>` on every statement.

### `GET /v1/stack-posts/hiring-feeds` (r2: field added, OWN-1)

Path constant: `HIRING_ALERT_FEEDS_PATH` (EPIC-0007 v1.20.0). Everything in EPIC-0007 `api-contract.r1.md` is unchanged except: the `200` body (`hiringAlertFeedsResponseSchema`, strict) gains `globalPaused: boolean`, with the same source, scope and meaning as on `GET /v1/stack-posts/alert-feeds` above, read in the same `CandidateTx` as the Hiring `verification` and `feeds`. Served during both pauses, to every Candidate. `PUT /v1/stack-posts/hiring-feeds/verification` answers the same schema, so its `200` carries it too. Example: `{ "verification": null, "feeds": [], "limit": 10, "globalPaused": true }`. The Hiring Alert feeds pause note reads it, not `GET /v1/controls`.

### `PUT /v1/stack-posts/alert-feeds/verification` (behaviour change)

Path constant: `ALERT_FEED_VERIFICATION_PATH`.

- **Auth required:** Candidate session and the CSRF header. **No role check (v1.22.0):** every Candidate, Operator or invitee, records and updates their own record. The route never answers `404 not_found` and never answers `403` for a role.
- **Path and query parameters:** none. The row is keyed by the session `candidate_id` only. A query parameter or header naming another Candidate (for example `?candidateId=` or `X-Candidate-Id`) is ignored: the save writes the caller's row and answers 200.
- **Request body** (`alertFeedVerificationRequestSchema`, strict, unchanged):

  | Field | Type | Required | Rules |
  |---|---|---|---|
  | `verifiedOn` | string | yes | A real calendar date `YYYY-MM-DD`, not after today's calendar day in WAT (`Africa/Lagos`, UTC+1, no DST). |
  | `verificationBasis` | string | yes | Trimmed. 1 to 500 Unicode code points after trimming. TAB, LF and CR allowed. Refused: any other C0 control or DEL; C1 controls U+0080 to U+009F; bidi controls U+061C, U+200E, U+200F, U+202A to U+202E, U+2066 to U+2069; U+200B, U+2060, U+FEFF. ZWNJ, ZWJ and U+00A0 allowed. |

  Any other key (for example `candidateId` or `singleton`) makes the body invalid. Both fields are required, so a body cannot clear a record.

- **Server order (binding):**
  1. Session (401).
  2. CSRF (403).
  0. (SEC-E8H-02, corrected in v1.23.3) Before session and CSRF, the HTTP layer parses the body by media type. A request body whose `content-type` is missing, or is a type the app has no parser for (for example `application/vnd.api+json`, `application/merge-patch+json`, `application/jsonx`), answers `415 unsupported_media_type` (`The request body type is not supported.`) and writes nothing. This is the app-wide parser answer (see EPIC-0001 client errors), not a route rule.
  2a. (v1.23.1, SEC-E8-02) `content-type` must be `application/json` (any parameters, any case), as on the Hiring verification PUT. A parsed non-JSON body (`application/x-www-form-urlencoded`, `multipart/form-data`, `text/plain`), or a request with no body and no `content-type`, answers a plain 400 `bad_request` (no `fieldErrors`) and writes nothing.
  3. `verificationFieldErrors(body, today)` and `alertFeedVerificationRequestSchema.safeParse(body)`. `today` is the WAT calendar day from the server clock. If the schema fails or any field error exists, answer 400 `bad_request` with every field error at once. If the body is not a JSON object (array, string, number, `null`) or has an unknown key, answer a plain 400 with no `fieldErrors`.
  4. In one `CandidateTx` (`eve.candidate_id` = session Candidate):
     `insert into alert_feed_candidate_verification (candidate_id, verified_on, verification_basis, updated_at) values (<session>, <verifiedOn>, <trimmed basis>, <server now>) on conflict (candidate_id) do update set verified_on = excluded.verified_on, verification_basis = excluded.verification_basis, updated_at = excluded.updated_at`,
     then read back the caller's row and feeds in the same transaction.
  5. Log one line, `Stack posts feed verification saved for Candidate <candidateId>` (BE-1). The basis is never logged.
- **Success:** `200` `AlertFeedsResponse`, the same shape as `GET alert-feeds` (r2: including `globalPaused`), with `verification` set to the saved record (`updatedAt` = this save's server time) and the caller's current `feeds`. A first save and an update answer the same way.

  ```json
  { "verification": { "verifiedOn": "2026-10-27", "verificationBasis": "Read Google's Alerts RSS terms on 27 Oct.", "updatedAt": "2026-10-28T09:14:02.511Z" },
    "feeds": [], "limit": 10, "globalPaused": false }
  ```

- **Errors (exact):**

  | Situation | Status | `code` | `fieldErrors` |
  |---|---|---|---|
  | `content-type` is `application/x-www-form-urlencoded`, `multipart/form-data` or `text/plain`, or no body and no `content-type` (v1.23.1, SEC-E8-02) | 400 | `bad_request` | none |
  | A body with no `content-type`, or with a type the app cannot parse, including `+json` types (SEC-E8H-02); answered before session and CSRF | 415 | `unsupported_media_type` | none |
  | Body not a JSON object, or has an unknown key | 400 | `bad_request` | none |
  | `verifiedOn` missing, `""` or `null` | 400 | `bad_request` | `{ "field": "verifiedOn", "position": null, "problem": "missing" }` |
  | `verifiedOn` not a string, or not a real `YYYY-MM-DD` date (`2026-02-30`, `21/10/2026`) | 400 | `bad_request` | `verifiedOn` / `invalid` |
  | `verifiedOn` after today in WAT | 400 | `bad_request` | `verifiedOn` / `future_date` |
  | `verificationBasis` missing or `null` | 400 | `bad_request` | `verificationBasis` / `missing` |
  | `verificationBasis` not a string | 400 | `bad_request` | `verificationBasis` / `invalid` |
  | `verificationBasis` blank after trimming | 400 | `bad_request` | `verificationBasis` / `missing` |
  | `verificationBasis` holds a refused character | 400 | `bad_request` | `verificationBasis` / `invalid_characters` |
  | `verificationBasis` over 500 code points after trimming | 400 | `bad_request` | `verificationBasis` / `too_long` |
  | Session or CSRF failure | see Authentication | | |
  | Database failure, including a statement timeout | 500 | `internal_error` | none |

  For the basis, the first of `missing`, `invalid_characters`, `too_long` applies. Errors for both fields come in one response, `verifiedOn` first:

  ```json
  { "error": { "code": "bad_request", "message": "The request is not valid.", "fieldErrors": [
    { "field": "verifiedOn", "position": null, "problem": "future_date" },
    { "field": "verificationBasis", "position": null, "problem": "missing" }
  ] } }
  ```

  Boundary examples (server clock): at `2026-10-24T22:59:00Z` today in WAT is `2026-10-24`, so `2026-10-25` is `future_date`; at `2026-10-24T23:00:00Z` today is `2026-10-25`, so `2026-10-25` is accepted. 500 × "a", 500 × "😀" and 500 × "a" padded with spaces are accepted. 501 × "a", or 499 × "a" followed by "🇳🇬" (2 code points), is `too_long`.

- **Removed (v1.22.0):** `404 not_found` for a non-Operator, whether before validation or after it. The route has no role branch.
- **Problem → copy (dialog, design S2):**

  | `field` / `problem` | Copy key |
  |---|---|
  | `verifiedOn` / `missing` or `invalid` | C-SP-VERIFY-DATE-ERR |
  | `verifiedOn` / `future_date` | C-SP-VERIFY-DATE-FUTURE |
  | `verificationBasis` / `missing` or `invalid` | C-SP-VERIFY-BASIS-ERR |
  | `verificationBasis` / `too_long` | C-SP-VERIFY-BASIS-LONG |
  | `verificationBasis` / `invalid_characters` | C-SP-VERIFY-BASIS-ERR-CHARS |
  | other 4xx with a `message` | C-SP-ERR-API (the message verbatim) |
  | 5xx, network failure, 4xx without a message | C-SP-VERIFY-ERR-NET |
  | 401 | sign-in, as every write |

- **Notes:**
  - Idempotent: the same body twice leaves one row with the same date and basis and a newer `updatedAt`. Concurrent saves by the same Candidate serialise on that one row; the last to commit wins. No conflict code exists. Saves by different Candidates touch different rows and do not wait on each other.
  - Allowed during the global pause and the cost-ceiling pause. No outbound request, no AI call, no spend.
  - Writes only `alert_feed_candidate_verification`, and only the caller's row. Never reads or writes `hiring_feed_verification` or `alert_feed_verification`. Saving it never creates a Hiring record; saving the Hiring record never creates this one.
  - No route deletes or clears the record (see "Record cannot be deleted" below).
- **Tenancy:** forced RLS plus the explicit `candidate_id`. Another Candidate's row, registration gate and scheduled read are unchanged by this save.

### Record cannot be deleted (no endpoint)

There is no route that deletes or clears a Stack posts record. What a client gets when it tries:

| Request | Answer | Why |
|---|---|---|
| `DELETE /v1/stack-posts/alert-feeds/verification` | 400 `bad_request`, no `fieldErrors` | It matches the existing `DELETE /v1/stack-posts/alert-feeds/:id` route, and `verification` is not a UUID (BE-3). |
| `POST` or `PATCH /v1/stack-posts/alert-feeds/verification` | 404 `not_found` | No such route. |
| `PUT` with no fields, or with `null` values | 400 `bad_request` with `missing` field errors | Both fields are required. |

In every case the record is unchanged.

### `POST /v1/stack-posts/alert-feeds` (gate change)

Path constant: `ALERT_FEEDS_PATH`.

- **Auth required:** Candidate session and the CSRF header. No role check.
- **Request body** (`registerAlertFeedRequestSchema`, strict, unchanged): `url` (string, required; trimmed, then `^https://www\.google\.com/alerts/feeds/[0-9]+/[0-9]+$`, at most 512 characters) and `label` (string or null, optional; trimmed, blank means none, at most 60 code points, no C0/DEL, C1, bidi or invisible character).
- **Success:** `201` `RegisterAlertFeedResponse`, unchanged: `{ feed: AlertFeed & { url: string /* only in this response */ }, storedPosts: number }`.
- **Server check order (binding).** The first refusal that applies wins. Steps 1 to 7 make no outbound request.

  | # | Check | Refusal |
  |---|---|---|
  | 1 | Session | 401 `unauthenticated` / `session_expired` |
  | 2 | CSRF | 403 `csrf_invalid` |
  | 0 | (SEC-E8H-02) A body with no `content-type` or an unparsed type (for example `+json`), before session and CSRF | 415 `unsupported_media_type` |
  | 2a | **(v1.23.2, SEC-E8-02b)** `content-type` is `application/json` (any parameters, any case), as on `POST /v1/stack-posts/hiring-feeds`. `application/x-www-form-urlencoded`, `multipart/form-data` and `text/plain` bodies are refused here, after session and CSRF, before validation, with no request and no write | 400 `bad_request`, no `fieldErrors` |
  | 3 | Body shape, URL format and label rules, all field errors at once | 400 `bad_request` with `fieldErrors` (`url/invalid_format`, `label/invalid_characters`, `label/too_long`, `label/invalid`), or plain 400 for a non-object body or unknown key |
  | 4 | **(v1.22.0)** The caller has their own `alert_feed_candidate_verification` row | 409 `alert_feeds_not_verified` |
  | 5 | The caller has fewer than 10 Stack posts Alert feeds | 400 `bad_request`, `url/limit_reached` |
  | 6 | The URL is not already one of the caller's Stack posts Alert feeds | 400 `bad_request`, `url/duplicate` |
  | 7 | The URL is not one of the caller's Hiring Alert feeds | 400 `bad_request`, `url/in_other_list` |
  | 8 | One `GET` of the URL (ADR 0012 client, no retry, no redirect followed, 10 s, 1 MiB) | 400 `bad_request`, `url/<reason>`: `not_reachable`, `unexpected_response`, `redirected`, `not_a_feed`, `too_large`, `timed_out` |
  | 9 | One transaction under `REGISTER_FEED_TIMEOUTS` (3 s lock, 10 s statement): **(a)** `pg_advisory_xact_lock(FEED_REGISTRATION_LOCK_CLASS = 72_007_001, hashtext(candidate_id::text))`; **(b) (v1.22.0)** a plain read of the caller's own row in `alert_feed_candidate_verification` (no `FOR UPDATE`, no read of `alert_feed_verification`); **(c)** re-check 5, 6, 7 in that order; **(d)** insert the feed and its posts; **(e)** settle `first_seen_at` under the summary window lock | the same code as the failing re-check (409 `alert_feeds_not_verified`, or the 400 field problem) |
  | 9a | The transaction waited more than 3 s for a lock | 503 `service_unavailable`, header `Retry-After: 5`, nothing stored |

- **Error bodies (exact):**

  ```json
  { "error": { "code": "alert_feeds_not_verified", "message": "Record the permitted-use verification for Google Alerts feeds before registering a feed." } }
  { "error": { "code": "bad_request", "message": "The request is not valid.", "fieldErrors": [{ "field": "url", "position": null, "problem": "limit_reached" }] } }
  { "error": { "code": "service_unavailable", "message": "The service is unavailable. Try again shortly." } }
  ```

- **Locking change (v1.22.0, AR-4).** Before: advisory lock, then `select … from alert_feed_verification for update` (installation-wide, so every registration in the installation serialised). After: advisory lock only, then a plain read of the caller's own row. Consequences:
  - Lock order in every registration (Stack posts and Hiring): per-Candidate advisory lock, then the summary window lock. Fixed order, so no deadlock.
  - Registrations of different Candidates do not wait on each other, except on a `hashtext` collision, which delays but never changes a result.
  - A session holding a row lock on the legacy `alert_feed_verification` row does not delay registration.
  - Race with a first save: if the caller's save has not committed when step 9b runs, the registration gets 409 and stores nothing. If it has committed, the registration stores. A plain read is enough because no route deletes a record, so a row seen at 9b cannot vanish before commit. A future delete route must take the same advisory lock.
- **Notes:** allowed during both pauses. No AI, no spend. Another Candidate's record or feeds never cause or prevent any refusal, and no message reveals them. Logs carry the feed id and the masked URL only.
- **Problem → copy:** unchanged from EPIC-0005 and EPIC-0007. A 409 from a stale page shows C-SP-ERR-API (the server message verbatim), keeps the input, and refetches `GET alert-feeds`. A 503 shows C-SP-FEED-ERR-BUSY with no auto-retry.

### `DELETE /v1/stack-posts/alert-feeds/{id}` (unchanged)

Needs the session and CSRF, not a record. `204` for the caller's feed, an unknown id, or another Candidate's id (no change in the last case). 400 `bad_request` when `id` is not a UUID. The Candidate's record is never touched. An invitee with legacy feeds and no record can remove them (design S1 step 5).

### `GET /v1/stack-posts?page={n}` (unchanged)

Not gated by the record. A Candidate with no record still gets their stored Stack posts, so the web can show C-SP-POSTS-UNVERIFIED-NOTE when `verification === null && totalCount > 0`. The basis never appears here.

---

## Internal contracts (no HTTP route)

### Scheduled Stack posts read, per Candidate (AR-6, AR-10)

File: `apps/api/src/worker/stack-posts-jobs.ts`. Queue, cron and job options are unchanged: `stack-posts.read`, `0 2,8,14,20 * * *` in `Africa/Lagos`, `policy: "singleton"`, `retryLimit: 0`, `work({ batchSize: 1 })`. No code may call `boss.send` on this queue.

```ts
export type StackRunEntry = Readonly<{ candidateId: string; result: ReadRunResult | "not_active" | "failed" }>
export type HiringRunEntry = Readonly<{ candidateId: string; result: HiringReadRunResult | "not_active" | "failed" }> // unchanged
// ReadRunResult (unchanged) = { outcome: "completed" | "skipped_global_pause" | "skipped_unverified", feedsRead, feedsFailed, postsStored, postsDeleted }

runScheduled(): Promise<Readonly<{ stack: readonly StackRunEntry[]; hiring: readonly HiringRunEntry[] }>>
runStackReads(): Promise<StackRunEntry[]>   // replaces runRead(); asOperator is no longer used here
```

One scheduled run:

1. **Stack posts loop.** `tenant.eachCandidate` visits every Candidate id from the identity table, ordered by id, one after another, each in that Candidate's own scope. For each:
   - `candidateIdentity(id)?.state !== "active"` → `{ candidateId, result: "not_active" }`. No run row, no request.
   - Otherwise `StackPostsReader.runRead()`, unchanged: insert `stack_post_run`; global pause → `skipped_global_pause`; **own row in `alert_feed_candidate_verification` absent → `skipped_unverified`, no request**; otherwise GET each of the Candidate's feeds (EPIC-0005 retries), record reads and failures, apply retention, finish the run as `completed`. The cost-ceiling pause is not checked. (CR-E8-02, owner decision 2026-10-29) Both skip paths also apply EPIC-0005 retention for that Candidate (90 days, then the newest 2,000; run rows older than 90 days) before finishing the run, and record `posts_deleted`. Retention is housekeeping: it makes no request and reads no feed, so it runs during the global pause too. A Candidate who is not `active` still gets no run row and no retention.
   - Any error inside that Candidate's work is caught: log `Stack posts read for Candidate <candidateId> failed: <safeErrorSummary(error)>` (no feed URL, no basis) and return `{ candidateId, result: "failed" }`. The loop continues with the next Candidate.
2. **Hiring loop.** Unchanged (`runHiringReads`), except retention on skip: (OWN-4, owner decision 2026-10-29 17:29Z) both Hiring skip paths (`skipped_global_pause`, `skipped_unverified`) also apply EPIC-0007 Hiring retention for that active Candidate (90 days, then the newest 2,000; `hiring_post_run` rows older than 90 days) before finishing the run, and record `posts_deleted`. No request, so it runs during the global pause too. A Candidate who is not `active` still gets no Hiring run row and no retention.
3. **Whole-loop failure.** If the Stack posts loop itself throws (for example, the Candidate list query fails), the error is held, the Hiring loop still runs, and the held error is then rethrown so pg-boss marks the job failed. A Hiring whole-loop failure is logged (`Hiring posts reads failed: …`) and not rethrown (unchanged).
4. **Per-Candidate failures are not rethrown** (AR-10). The job resolves when only individual Candidates failed. (SEC-E8-05, 2026-10-29) A run with any failed Candidate then logs one error line, `Scheduled feed read finished with failed Candidates: event=scheduled_read_candidate_failures stack_failed=<n> hiring_failed=<n> candidates=<n>`, counts only, no Candidate id; operators alert on it (`docs/ops/monitoring.md`).
5. **Overrun warning** (unchanged text and 6-hour limit): the Candidate count is `Math.max(stack.length, hiring.length)`.

Duplicate-fire guard (AR-11, existing): pg-boss files one job per cron occurrence (same `singletonKey`, 60 s `singleton_on` slot, unique index `job_i4`); the singleton policy allows one active job per queue (`job_i2`); retries are off. Two firings of 08:00 give one job and one GET per feed.

### Daily summary gate (AR-7)

File: `apps/api/src/stack-posts/stack-posts-summary.ts`, inside the existing summary `CandidateTx`, at the place of today's shared-row read and before the window lock:

```ts
// CR-E8-01 (2026-10-29): an existence read, like the Hiring line; the summary selects candidate_id only, never the basis
const verified = (await db.selectFrom("alert_feed_candidate_verification").select("candidate_id")
  .where("candidate_id", "=", candidateId).executeTakeFirst()) !== undefined          // summary Candidate's own Stack posts row
const hiringVerified = /* unchanged: own hiring_feed_verification row */
```

- `StackPostsSummary.verified` keeps its name and type (`boolean`), so `email-content.ts` and its output are byte-identical for the same `verified` value.
- `verified` gates only the Stack posts parts: "New Stack posts: {n}" / "No new Stack posts.", "Failing Alert feeds", and the plain-text "{n} new Stack posts" count. `hiringVerified` gates only the Hiring posts part. Search links are always built.
- The summary never reads `alert_feed_verification` and never selects `verification_basis`.
- Who receives a summary is unchanged (the notification job still runs in the Operator's scope).

### Repository helper

```ts
/** The caller's own Stack posts record, or null. Always filters by candidate_id explicitly; RLS backs it up. */
export function ownStackRecordIn(trx: CandidateTx, candidateId: string): Promise<VerificationRow | null>
// VerificationRow (unchanged) = { verifiedOn: string; verificationBasis: string; updatedAt: Date }
```

Used by `GET alert-feeds`, the PUT read-back, the registration pre-check (step 4) and locked re-check (step 9b) and `StackPostsReader`. The summary does not use it (CR-E8-01): it reads `candidate_id` only, so it never selects `verification_basis`. `StackPostsRepository.isOperator` and `StackPostsService.isOperator` are deleted.

---

## Migration `0024-alert-feed-candidate-verification` (AR-1, AR-2)

File: `apps/api/src/db/migrations/0024-alert-feed-candidate-verification.ts`. Pure SQL; imports nothing from the app except `recordSchemaMarker`. Number is next-free at merge; renumber per D19 if another migration lands first.

Exports:

```ts
export const ALERT_FEED_CANDIDATE_VERIFICATION_MARKER = "0024-alert-feed-candidate-verification"
export const STACK_FEED_VERIFICATION_TABLES = ["alert_feed_candidate_verification"] as const
```

`up`, in Kysely's single migration transaction:

1. Create the table, enable and force RLS, add the policy:

   ```sql
   create table alert_feed_candidate_verification (
     candidate_id uuid primary key references candidate(id) on delete cascade,
     verified_on date not null,
     verification_basis text not null check (char_length(verification_basis) between 1 and 500),
     updated_at timestamptz not null
   );
   alter table alert_feed_candidate_verification enable row level security;
   alter table alert_feed_candidate_verification force row level security;
   create policy alert_feed_candidate_verification_candidate on alert_feed_candidate_verification for all
     using (candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)
     with check (candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid);
   ```

   The policy text is byte-equal to `hiring_feed_verification_candidate` (0021), which copies `stack_post_candidate` (0017). `updated_at` has no default.
2. Read `select id from candidate where role = 'operator'` and `select count(*) from alert_feed_verification`.
3. Only if exactly one Operator row **and** exactly one legacy row exist:

   ```sql
   select set_config('eve.candidate_id', :operatorId, true);
   insert into alert_feed_candidate_verification (candidate_id, verified_on, verification_basis, updated_at)
     select :operatorId::uuid, verified_on, verification_basis, updated_at from alert_feed_verification;
   select set_config('eve.candidate_id', '', true);
   ```

   Values are copied in-database, so they are byte-identical. The Operator's identity state is not checked (GH-3). Zero or several Operators, or no legacy row: nothing is copied and the migration succeeds.
4. `recordSchemaMarker(db, ALERT_FEED_CANDIDATE_VERIFICATION_MARKER)` last.

`down` (development only): delete the marker row, then `drop table alert_feed_candidate_verification`. Never touches `alert_feed_verification`. Up, down, up copies the same row again.

Registration: entry in `migrationsFor` (`apps/api/src/db/migrations/index.ts`) and its header comment; name appended to `SCHEMA_MARKERS` (`schema-markers.ts`), so api and worker refuse to start without it; last name and count bumped in `index.spec.ts` and `qa-migration-numbers.spec.ts` (0001 to 0024).

Unchanged by 0024: `alert_feed`, `stack_post`, `stack_post_run`, `alert_feed_verification` (rows and grants), and every EPIC-0007 table. It deletes nothing.

`schema.ts`: add `AlertFeedCandidateVerificationTable` and `alert_feed_candidate_verification` to `Database`; **remove** `alert_feed_verification` and `AlertFeedVerificationTable` from `Database`, so typed code cannot name the legacy table. Tests that seed or inspect it use raw `sql`.

Grants: from `migrate-and-grant` (runtime role: select, insert, update, delete) and `grantBackupAccess` (backup role: select). The legacy table keeps its runtime grant for one release (AR-5, rollback path A).

Deploy and rollback (DevOps): compose runs `migrate` to completion before `api` and `worker` start (`service_completed_successfully`), and both refuse to start without the 0024 marker. Never recreate `worker` with `--no-deps`. Rollback is path A: `delete from kysely_migration where name = '0024-alert-feed-candidate-verification'`, then start the previous image. The old code reads the untouched legacy row. `down` is not a production rollback.

---

## Authorization summary

| Route | Who | CSRF | Cross-Candidate behaviour |
|---|---|---|---|
| `GET /v1/stack-posts/alert-feeds` | any Candidate | no | own feeds and own record only; `globalPaused` is the shared flag, the same for every Candidate (r2) |
| `GET /v1/stack-posts/hiring-feeds` | any Candidate | no | own Hiring feeds and record; `globalPaused` as above (r2) |
| `PUT /v1/stack-posts/alert-feeds/verification` | any Candidate (v1.22.0; was Operator only) | yes | writes only the caller's row; no ID accepted |
| `POST /v1/stack-posts/alert-feeds` | any Candidate with their own record | yes | another's record never lifts the 409; another's URLs never refuse |
| `DELETE /v1/stack-posts/alert-feeds/{id}` | any Candidate | yes | foreign id → `204`, row kept |
| `GET /v1/stack-posts` | any Candidate | no | own posts only |

## Cross-Candidate registry (`apps/api/test/cross-candidate.cases.ts`)

Replace three entries with these exact values. The other entries are unchanged.

```ts
{ method: "GET", path: "/v1/stack-posts/alert-feeds", kind: "own list + own verification (EPIC-0008)", proof: "B sees B's feeds only; B's verification is null while A has a record" },
{ method: "PUT", path: "/v1/stack-posts/alert-feeds/verification", kind: "own record, no ID (EPIC-0008)", proof: "writes only the caller's row; another Candidate's row, their registration gate and their reads are unchanged" },
{ method: "POST", path: "/v1/stack-posts/alert-feeds", kind: "create for session Candidate", proof: "A's record never lifts B's 409; a URL A registered is accepted for B once B has their own record; B's limit counts B's feeds" },
```

`cross-candidate.int-spec.ts` proofs: GET, B's `verification` is `null` while A has a row. PUT, B's save answers 200 with B's record; A's row is byte-equal, A still registers, and A's read is unaffected. POST, with A recorded and B not, B gets 409; after B records, B's registration of a URL A holds is 201.

## Tenancy and source guards

- `alert_feed_candidate_verification` is Candidate data: in `RLS_TABLES` of `row-level-security.int-spec.ts` (through `STACK_FEED_VERIFICATION_TABLES`), in the Candidate-deletion cascade test and in the isolation lists. `alert_feed_verification` stays in `SHARED_TABLES`, commented "legacy, unread since EPIC-0008, dropped later".
- `stack-posts-separation.spec.ts` adds: (a) no file under `apps/api/src/` outside `db/migrations/` names `alert_feed_verification`; (b) no `stack-posts/*.ts` file names `isOperator`; (c) only `db/schema.ts`, `stack-posts/stack-posts.repository.ts` and `stack-posts/stack-posts-summary.ts` name `alert_feed_candidate_verification`, and only the repository writes it; (d) the Hiring files name neither Stack posts verification table.

## Backend risks

- **Unbounded lists:** none. Feeds at most 10 per list per Candidate; posts paged at 50.
- **Indexes:** the new table's primary key is `candidate_id`, the only lookup key.
- **N+1:** the scheduled loop is one read per Candidate by design (sequential, bounded by Candidate count). Worst case about 43 Candidates fit the 6-hour gap with every feed failing (architecture "Scalability"); the existing overrun warning signals it.
- **Secrets in logs:** the basis is never logged; feed URLs are logged masked; the per-Candidate failure line uses `safeErrorSummary`.
- **Legacy grant kept:** the runtime role can still write `alert_feed_verification`. The removed Kysely type and source guard (a) are the controls (AR-5).

## Contract version

**v1.22.0.** r1 was documentation only. **r2 (OWN-1):** `alertFeedsResponseSchema` and `hiringAlertFeedsResponseSchema` each gain a required `globalPaused: z.boolean()` (both stay `.strict()`); no other schema, constant or exported type changes in `@eve/contracts`. The version lives in doc comments of `packages/contracts/src/stack-posts.ts` (the package.json version is unused). Exact edits:

- File header: add `v1.22.0 (EPIC-0008): each Candidate has their own Stack posts Alert feed verification. The verification PUT has no role check and writes the caller's own record; GET alert-feeds returns it.`
- The v1.20.0 block: replace `the shared EPIC-0005 record governs Stack posts only (D15)` with `v1.22.0: Stack posts also use a per-Candidate record (EPIC-0008); the two records are separate`.
- On `ALERT_FEED_VERIFICATION_PATH`: `/** v1.22.0 (EPIC-0008): the session Candidate's own Stack posts feed verification. Any Candidate; no role check. */`
- On `alertFeedsResponseSchema.verification`: `/** v1.22.0: the caller's own record, or null. Feeds may be non-empty while null (feeds saved before EPIC-0008). */`

The only removed response is `404` from the PUT, which the web never special-cased. r2 is additive for the API but not backward compatible for a strict client: both response schemas are `.strict()`, so a web bundle built before r2 rejects the new `globalPaused` key, and a bundle built after r2 rejects a response without it. See "Release and deploy notes" (CR-F3).

## Changelog

| Version | Date | Changes |
|---|---|---|
| v1.23.3 | 2026-10-29 (hardening) | SEC-E8H-02, documentation only: both verification `PUT`s (`alert-feeds/verification`, `hiring-feeds/verification`) and both registration `POST`s answer `415 unsupported_media_type` for a body with no `content-type` or with an unparsed type such as `application/vnd.api+json`, before session and CSRF. v1.23.1 said 400 for these; the app has always answered 415. 400 stays for parsed form, multipart and text bodies. No code change. |
| v1.23.2 | 2026-10-29 (hardening) | SEC-E8-02b: `POST /v1/stack-posts/alert-feeds` is JSON only (step 2a), as `POST /v1/stack-posts/hiring-feeds` already was; a form, multipart or text body is a plain `400 bad_request` after session and CSRF, with no request and no write. Both use the shared `require-json.ts`. No schema, code or message change. The web client already sends `application/json`. |
| v1.23.1 | 2026-10-29 (hardening) | SEC-E8-02: `PUT /v1/stack-posts/alert-feeds/verification` accepts only `content-type: application/json`; any other content type is a plain `400 bad_request` with no write, matching `PUT /v1/stack-posts/hiring-feeds/verification`. No schema, code or message change. `POST /v1/stack-posts/alert-feeds` is unchanged. |
| v1.22.0 | at merge (written 2026-10-28) | `PUT /v1/stack-posts/alert-feeds/verification` opens to every Candidate for their own record (no `404`). `GET /v1/stack-posts/alert-feeds` `verification` is the caller's own record. `POST /v1/stack-posts/alert-feeds` gates on the caller's own record and drops the installation-wide row lock. Migration `0024-alert-feed-candidate-verification`. r2 (OWN-1): `GET /v1/stack-posts/alert-feeds` and `GET /v1/stack-posts/hiring-feeds` (and both verification `PUT` responses) gain `globalPaused: boolean`, the global pause flag only. No code or message change. |
| v1.20.1 | EPIC-0007 hardening | `stackPostSchema.canonicalUrl` LinkedIn prefix (unchanged here). |

## Gherkin responsibility map

173 scenarios (32 Outlines). Backend 127, Frontend 19, Both 27. "Both" means the backend owns the status and body and the frontend owns what the page does with them. IDs are `file:line` of the `Scenario` line on `8d01aba`.

| File | Backend | Frontend | Both |
|---|---|---|---|
| `stack-feed-own-record.feature` | 20 | 7 | 14 |
| `stack-feed-registration-gate.feature` | 16 | 2 | 3 |
| `stack-feed-scheduled-reads.feature` | 28 | 0 | 0 |
| `daily-summary-stack-gate.feature` | 16 | 0 | 0 |
| `stack-feed-migration.feature` | 24 | 3 | 6 |
| `stack-feed-isolation.feature` | 16 | 0 | 1 |
| `stack-feed-copy-and-unchanged.feature` | 7 | 7 | 3 |

| ID | Tags | Scenario | Owner | Handling |
|---|---|---|---|---|
| `stack-feed-own-record:35` | happy ac-1.1 ac-1.3 | (Outline) Any Candidate records her own Stack posts check from the Alert feeds section | Both | PUT verification 200 (no role); web S1/S2 flow, toast, recorded line |
| `stack-feed-own-record:52` | happy ac-1.1 | "Record permitted use" opens the EPIC-0005 dialog with an empty basis | Frontend | S2 dialog, empty basis, today in WAT |
| `stack-feed-own-record:65` | happy ac-1.3 | The basis is stored trimmed | Backend | PUT stores trimmed basis |
| `stack-feed-own-record:73` | happy ac-1.1 | With her own record the section shows her date and an Update button, and not the basis | Frontend | recorded line from GET `verification`; basis not printed |
| `stack-feed-own-record:82` | happy ac-1.1 | "Update" opens the dialog pre-filled with her own record | Frontend | dialog pre-fill from GET `verification` |
| `stack-feed-own-record:90` | happy ac-1.3 | (Outline) A save from "Update" replaces her earlier record | Both | PUT upsert (one row, last save wins); web toast and line |
| `stack-feed-own-record:104` | happy ac-1.3 | Updating her record keeps her Stack posts Alert feeds and Stack posts | Backend | PUT response carries caller's feeds (masked); feeds/posts untouched |
| `stack-feed-own-record:113` | happy ac-1.1 | Cancel discards edits in the dialog | Frontend | Cancel sends no request |
| `stack-feed-own-record:123` | happy ac-1.5 | The Alert feeds list returns her own record as verification | Backend | GET `verification` = caller's own row, ISO `updatedAt` |
| `stack-feed-own-record:129` | empty-state ac-1.5 | (Outline) The Alert feeds list returns verification null when she has no record, whatever other records exist | Both | GET `verification: null` from own row only; web not-recorded panel, no form |
| `stack-feed-own-record:146` | happy ac-1.5 ac-6.2 r2 | The Alert feeds list has exactly the fields verification, feeds, limit and globalPaused and no role field | Backend | GET strict shape `{verification, feeds, limit, globalPaused}` (r2, OWN-1); no `globalPausedAt` or spend data |
| `stack-feed-own-record:153` | happy ac-1.5 | Another Candidate's update never changes her Alert feeds list | Backend | PUT writes only the caller's row (RLS + explicit candidate_id) |
| `stack-feed-own-record:162` | permission ac-1.4 | The Stack posts permitted-use save has no role check | Backend | PUT has no role check; 200 for every Candidate |
| `stack-feed-own-record:169` | permission ac-1.4 | An invited Candidate who saves a valid record is not told the record was not found | Both | PUT 200 for invitee; web shows no not-found text |
| `stack-feed-own-record:177` | validation ac-1.2 ac-1.4 | (Outline) Field errors are returned to every Candidate, Operator or invitee | Backend | PUT 400 field errors, all at once, never 404 |
| `stack-feed-own-record:201` | validation ac-1.2 | (Outline) A refused field shows its error in the dialog, keeps the input and saves nothing | Both | PUT 400 problems; web maps problem → copy key, keeps input |
| `stack-feed-own-record:220` | validation ac-1.2 | Every field error is shown at once after one submit | Both | PUT returns both field errors; web renders both |
| `stack-feed-own-record:229` | validation ac-1.2 ac-1.3 | An invalid update keeps her earlier record | Both | PUT 400 `verifiedOn/invalid`, row unchanged; web keeps input |
| `stack-feed-own-record:237` | validation ac-1.2 | (Outline) A malformed save body is refused as a plain bad request | Backend | PUT plain 400 (no fieldErrors) for non-object or unknown key |
| `stack-feed-own-record:254` | boundary ac-1.2 | (Outline) The date may be today in WAT but not tomorrow in WAT | Backend | PUT `future_date` against WAT calendar day |
| `stack-feed-own-record:269` | boundary ac-1.2 | (Outline) Basis length is measured in code points after trimming | Backend | PUT code-point length after trim; TAB/LF kept |
| `stack-feed-own-record:287` | sad ac-1.2 | (Outline) A failed save shows the right message, keeps the input and changes nothing | Frontend | dialog failure branches (C-SP-VERIFY-ERR-NET, C-SP-ERR-API) |
| `stack-feed-own-record:305` | permission ac-1.3 | (Outline) A save without a session or a valid CSRF token is refused and records nothing | Backend | global AuthGuard: 401 `unauthenticated`, 403 `csrf_invalid` |
| `stack-feed-own-record:318` | permission ac-1.3 | A save with an expired session is refused and records nothing | Backend | global AuthGuard: 401 `session_expired` (see BLOCKER[gherkin] G-1) |
| `stack-feed-own-record:326` | permission ac-1.3 | A Candidate whose access is revoked cannot save a Stack posts record | Backend | no session after EPIC-0002 revocation: 401 (see BLOCKER[gherkin] G-1) |
| `stack-feed-own-record:334` | permission ac-1.5 | The Stack posts Alert feeds list without a session is refused | Backend | GET 401 `unauthenticated` |
| `stack-feed-own-record:342` | boundary ac-1.3 | Her recorded Stack posts check cannot be deleted | Both | no delete route: DELETE 400 `bad_request` with no field errors (BE-3), POST and PATCH 404 `not_found`, PUT with missing or null fields 400 with both `missing` field errors ("Record cannot be deleted"); record unchanged; web offers no delete |
| `stack-feed-own-record:352` | happy ac-1.3 | (Outline) The Stack posts permitted-use save works during both pauses | Both | PUT allowed under both pauses; web toast |
| `stack-feed-own-record:364` | happy ac-1.3 ac-8.1 | Recording or updating the check makes no outbound request, calls no AI and spends nothing | Backend | PUT makes no outbound request, no AI, no spend |
| `stack-feed-own-record:375` | permission ac-1.6 | The basis is never logged | Backend | log line names Candidate id, never the basis |
| `stack-feed-own-record:384` | permission ac-1.6 ac-6.1 | The basis is returned only to its author | Backend | basis only in caller's GET/PUT; never in posts list or summary |
| `stack-feed-own-record:393` | permission ac-1.6 | The success toast does not contain the basis | Frontend | toast text fixed, no basis |
| `stack-feed-own-record:401` | happy ac-6.2 | Saving her Stack posts record never creates or changes her Hiring record | Both | Stack PUT never touches `hiring_feed_verification`; web Hiring panel unchanged |
| `stack-feed-own-record:409` | happy ac-6.2 | Updating her Stack posts record leaves her Hiring record unchanged | Both | Stack PUT leaves Hiring row; web Hiring line unchanged |
| `stack-feed-own-record:416` | happy ac-6.2 | Saving her Hiring record never creates or changes her Stack posts record | Both | Hiring PUT never touches the new table; web Stack panel unchanged |
| `stack-feed-own-record:424` | happy ac-6.2 | Updating her Hiring record leaves her Stack posts record unchanged | Backend | Hiring PUT leaves the Stack row byte-equal |
| `stack-feed-own-record:430` | happy ac-6.2 | (Outline) Each list's section state follows only its own record | Frontend | each section keyed on its own GET `verification` |
| `stack-feed-own-record:446` | duplicate ac-1.3 | Saving the same record twice leaves one record with a newer update time | Backend | PUT upsert: one row, newer `updated_at` |
| `stack-feed-own-record:453` | duplicate ac-1.3 | Double-activating "Save permitted use" leaves one record | Both | web disables submit while pending; PUT idempotent upsert |
| `stack-feed-own-record:463` | concurrent ac-1.3 | When two saves of her record race, the last successful save wins with no conflict prompt | Both | PUT last write wins, no conflict code; web no prompt |
| `stack-feed-own-record:471` | concurrent ac-1.3 ac-6.1 | Two Candidates saving at the same moment each get only their own record | Backend | per-Candidate rows; upsert takes no installation-wide lock |
| `stack-feed-registration-gate:27` | happy ac-2.1 | (Outline) A Candidate with her own Stack posts record registers a Stack posts Alert feed | Both | POST 201 after own record; web toast and list |
| `stack-feed-registration-gate:42` | happy ac-2.1 ac-2.3 | An invited Candidate registers with her own record while the legacy shared record does not exist | Backend | POST gate reads own row only, legacy row irrelevant |
| `stack-feed-registration-gate:50` | happy ac-2.1 | Recording her own check unlocks registration without a reload | Frontend | refetch GET after PUT; form appears, focus Feed URL |
| `stack-feed-registration-gate:60` | sad ac-2.1 | Registering without her own record is refused with 409 and nothing is fetched | Backend | POST 409 `alert_feeds_not_verified` before any fetch |
| `stack-feed-registration-gate:68` | sad ac-2.1 ac-7.2 | Without her own record the registration form is unavailable and the section offers the record action | Frontend | no form while `verification === null`; C-SP-VERIFY-MISSING-BODY |
| `stack-feed-registration-gate:76` | sad ac-2.1 | A registration refused for no own record from a stale page shows the API message and re-reads the list | Both | POST 409 with fixed message; web C-SP-ERR-API, refetch GET |
| `stack-feed-registration-gate:86` | sad ac-2.3 ac-6.1 | (Outline) No record other than her own enables her registration | Backend | POST 409 regardless of other records |
| `stack-feed-registration-gate:103` | sad ac-2.3 | The Operator is refused like anyone else when she has no Stack posts record of her own | Backend | POST 409 for Operator without own row |
| `stack-feed-registration-gate:113` | validation ac-2.1 | (Outline) When several refusals apply, the own-record 409 comes before limit, duplicate and in_other_list | Backend | POST check order: 409 → limit → duplicate → in_other_list → fetch |
| `stack-feed-registration-gate:130` | validation ac-2.1 | A registration with both a field error and no own record is refused for the field error first | Backend | POST field errors (step 3) before 409 (step 4) |
| `stack-feed-registration-gate:137` | permission ac-2.1 | (Outline) Session and CSRF refusals come before the own-record refusal | Backend | AuthGuard before 409 |
| `stack-feed-registration-gate:151` | boundary ac-2.1 | An invited Candidate with her own record reaches the 10th feed and is refused the 11th | Backend | POST `url/limit_reached` at 11th |
| `stack-feed-registration-gate:158` | boundary ac-2.1 ac-6.1 | Another Candidate's 10 feeds do not count toward her limit | Backend | limit counts caller's feeds only |
| `stack-feed-registration-gate:168` | concurrent ac-2.2 | A registration racing her first Stack posts save never stores a feed without her record | Backend | locked plain re-read of own row after advisory lock |
| `stack-feed-registration-gate:177` | concurrent ac-2.2 | Over 20 simultaneous save-and-register pairs, a feed is never half-stored | Backend | same, 20 concurrent pairs |
| `stack-feed-registration-gate:184` | concurrent ac-2.2 | Registrations of different Candidates never wait on each other | Backend | lock is per-Candidate advisory lock only |
| `stack-feed-registration-gate:193` | concurrent ac-2.2 | The registration no longer locks the legacy shared record | Backend | no `FOR UPDATE` on `alert_feed_verification` |
| `stack-feed-registration-gate:202` | concurrent ac-2.2 | The cross-list race between Stack posts and Hiring registration stays closed | Backend | shared advisory lock with Hiring; `in_other_list` re-check |
| `stack-feed-registration-gate:211` | concurrent ac-2.2 | Two registrations competing for her 10th slot leave at most 10 Alert feeds | Backend | limit re-check under lock |
| `stack-feed-registration-gate:220` | duplicate ac-2.1 | Double-submitting a registration with her own record stores one feed | Both | web disables Add while pending; POST `url/duplicate` under lock |
| `stack-feed-registration-gate:227` | duplicate ac-2.1 ac-6.1 | The same feed URL registered by two Candidates on their own records is stored for each | Backend | same URL stored per Candidate |
| `stack-feed-scheduled-reads:26` | happy ac-3.1 ac-6.4 | An invited Candidate's verified feeds are read in the same run as the Operator's, each into her own posts | Backend | worker Stack loop over active Candidates, own scope |
| `stack-feed-scheduled-reads:36` | happy ac-3.1 | Reads run at 02:00, 08:00, 14:00 and 20:00 WAT for every verified Candidate, one GET per feed per run | Backend | cron unchanged; one GET per feed per run |
| `stack-feed-scheduled-reads:44` | happy ac-3.1 | Candidates' Stack posts reads run one after another, not in parallel | Backend | sequential `eachCandidate` |
| `stack-feed-scheduled-reads:51` | happy ac-3.1 ac-3.2 | Within a Candidate's run the feeds are read with the EPIC-0005 order and finish | Backend | `StackPostsReader.runRead` order unchanged |
| `stack-feed-scheduled-reads:63` | sad ac-3.2 | A Candidate without her own record is skipped_unverified with no request | Backend | `skipped_unverified` from own row, no request |
| `stack-feed-scheduled-reads:72` | sad ac-3.4 ac-6.1 | (Outline) No record other than her own lets Eve read her feeds | Backend | reader reads own row only |
| `stack-feed-scheduled-reads:88` | sad ac-3.4 | The Operator's feeds are not read on the legacy shared record alone | Backend | legacy row never read |
| `stack-feed-scheduled-reads:96` | happy ac-3.1 ac-3.2 | Her feeds are read from the first scheduled run after she records her check | Backend | own row read at run start |
| `stack-feed-scheduled-reads:105` | happy ac-3.2 | Updating her record keeps her feeds read on schedule | Backend | update keeps row present |
| `stack-feed-scheduled-reads:112` | empty-state ac-3.1 ac-3.2 | A Candidate with her own record and no feeds gets a completed run and no request | Backend | `completed`, 0 feeds |
| `stack-feed-scheduled-reads:119` | empty-state ac-3.1 | A run where no Candidate has her own record makes no request | Backend | every active Candidate `skipped_unverified` |
| `stack-feed-scheduled-reads:129` | permission ac-3.1 | (Outline) A Candidate who is not active is skipped with no run row and no request | Backend | `not_active`: no run row, no request |
| `stack-feed-scheduled-reads:144` | happy ac-3.1 | A Candidate restored to active is read again at the next run | Backend | state re-checked each run |
| `stack-feed-scheduled-reads:154` | happy ac-3.2 | During the global pause each active Candidate's run is skipped_global_pause before her record is checked | Backend | `skipped_global_pause` before record check |
| `stack-feed-scheduled-reads:163` | happy ac-3.2 | A cost-ceiling pause does not stop per-Candidate Stack posts reads | Backend | cost pause not checked by reader |
| `stack-feed-scheduled-reads:173` | sad ac-3.3 | (Outline) One Candidate's Stack posts read failure does not stop another Candidate's Stack posts read | Backend | per-Candidate try/catch → `failed`, loop continues |
| `stack-feed-scheduled-reads:188` | sad ac-3.3 | (Outline) Stack posts read failures and Hiring read failures never stop each other | Backend | Stack loop and Hiring loop isolated |
| `stack-feed-scheduled-reads:203` | sad ac-3.3 | Listing the active Candidates for the Stack posts loop fails, and the Hiring reads still run | Backend | whole-loop failure: Hiring still runs, error rethrown after |
| `stack-feed-scheduled-reads:211` | sad ac-3.3 | A Candidate's failed read is logged with her Candidate id and no feed URL or basis | Backend | log `Stack posts read for Candidate {id} failed: {safeErrorSummary}` |
| `stack-feed-scheduled-reads:221` | sad ac-3.3 | A failing feed of one Candidate is marked failing for her only and the others continue | Backend | `recordFailure` per feed per Candidate |
| `stack-feed-scheduled-reads:230` | sad ac-3.3 | A Candidate whose read failed is read again at the next run | Backend | retryLimit 0; next cron run reads |
| `stack-feed-scheduled-reads:239` | permission ac-6.1 ac-6.4 | The same feed URL registered by two Candidates is read once for each, into separate posts and state | Backend | per-Candidate feed rows and posts |
| `stack-feed-scheduled-reads:249` | permission ac-6.1 | A Candidate's run reads and writes only her own scope | Backend | CandidateTx per Candidate (RLS) |
| `stack-feed-scheduled-reads:258` | happy ac-8.1 | Per-Candidate reads request only the allowed Google Alerts feed host | Backend | ADR 0012 client unchanged |
| `stack-feed-scheduled-reads:270` | happy ac-3.5 | No code comment or document says the Stack posts read is Operator-only | Backend | comment in `stack-posts-jobs.ts` replaced |
| `stack-feed-scheduled-reads:279` | duplicate ac-3.1 | A scheduled time that fires twice does not read a Candidate's feeds twice in one window | Backend | pg-boss cron slot + singleton queue; no `send` |
| `stack-feed-scheduled-reads:288` | concurrent ac-3.2 | A record saved while the run is reading another Candidate takes effect in the same run or the next, never half | Backend | own row read once at run start |
| `stack-feed-scheduled-reads:296` | concurrent ac-3.2 | A feed removed during her run is not read after its removal | Backend | BE-9: `feedExists(feed.id)` before each feed's first request (one indexed read per feed per run, at most 10 per Candidate), plus the EPIC-0005 `stillWanted` check between retries; a removed feed gets no request (CR-E8-04, 2026-10-29) |
| `daily-summary-stack-gate:25` | happy ac-4.1 | With her own Stack posts record the summary shows her new posts and failing feeds | Backend | summary `verified` from summary Candidate's own row |
| `daily-summary-stack-gate:34` | happy ac-4.1 | With her own Stack posts record and no new posts the part says so | Backend | same, empty part |
| `daily-summary-stack-gate:41` | happy ac-4.1 | An invited Candidate's summary shows her Stack posts parts on her own record | Backend | same, invitee rendered directly |
| `daily-summary-stack-gate:51` | sad ac-4.1 ac-4.2 | (Outline) Without her own Stack posts record the Stack posts parts are left out, whatever other records exist | Backend | `verified = false` without own row |
| `daily-summary-stack-gate:68` | sad ac-4.2 | The summary reads no shared verification row | Backend | no statement on `alert_feed_verification` |
| `daily-summary-stack-gate:77` | sad ac-4.2 | The summary renders when the legacy shared record is unreadable | Backend | summary never reads legacy table |
| `daily-summary-stack-gate:86` | happy ac-4.1 | (Outline) The search links are built whatever the records say | Backend | links built before the gate |
| `daily-summary-stack-gate:102` | happy ac-4.1 ac-6.2 | (Outline) The Stack posts parts follow only her Stack posts record and the Hiring posts part only her Hiring record | Backend | `verified` and `hiringVerified` independent |
| `daily-summary-stack-gate:118` | happy ac-4.1 | With her own Stack posts record the Stack posts parts are byte-identical to EPIC-0005's verified output | Backend | email output unchanged for `verified = true` |
| `daily-summary-stack-gate:125` | happy ac-4.1 | Without her own Stack posts record the summary is byte-identical to EPIC-0005's unverified output | Backend | email output unchanged for `verified = false` |
| `daily-summary-stack-gate:134` | permission ac-4.1 ac-6.1 | Another Candidate's Stack posts record does not add Stack posts parts to her summary | Backend | other Candidate's row ignored |
| `daily-summary-stack-gate:142` | permission ac-4.1 ac-6.1 | Her missing record does not remove the Stack posts parts from another Candidate's summary | Backend | other Candidate's missing row ignored |
| `daily-summary-stack-gate:149` | permission ac-6.1 | Each Candidate's summary lists only her own Stack posts and failing feeds | Backend | summary reads in summary Candidate's scope |
| `daily-summary-stack-gate:159` | permission ac-1.6 | No summary contains a permitted-use basis | Backend | basis never selected for summary |
| `daily-summary-stack-gate:167` | boundary ac-4.1 | A record saved just before the summary is built gates that summary | Backend | row read inside summary CandidateTx |
| `daily-summary-stack-gate:176` | concurrent ac-4.1 | A Stack post stored by her own read while her summary renders appears in exactly one summary | Backend | summary window lock unchanged |
| `stack-feed-migration:21` | happy ac-5.2 | The legacy row is copied unchanged into the single Operator's own record | Backend | 0024 in-database copy to the one Operator |
| `stack-feed-migration:30` | happy ac-5.2 | (Outline) No invited Candidate gets a copied record | Backend | 0024 copies to Operator only |
| `stack-feed-migration:43` | happy ac-5.3 | After the migration the Operator's section shows her original date and basis | Both | GET returns copied row; web recorded line 30 Sep 2026 |
| `stack-feed-migration:53` | happy ac-5.3 | The Operator's live feeds are read at the next scheduled run with no action from her | Backend | reader finds copied row |
| `stack-feed-migration:63` | happy ac-5.3 | The Operator can still register a new feed after the migration with no new record | Backend | POST gate finds copied row |
| `stack-feed-migration:72` | happy ac-5.2 ac-5.3 | The Operator's copied record does not touch her Hiring record | Backend | 0024 touches no Hiring table |
| `stack-feed-migration:82` | sad ac-5.2 ac-5.7 | With no legacy row the migration creates no record | Both | 0024 no copy without legacy row; web not-recorded panel |
| `stack-feed-migration:90` | sad ac-5.2 | (Outline) With other than exactly one Operator the migration copies nothing | Backend | 0024 copies only when Operator count = 1 |
| `stack-feed-migration:104` | sad ac-5.2 | Without a copied record the Operator records her check once, like everyone else | Backend | no later backfill; own record then read |
| `stack-feed-migration:113` | sad ac-5.2 | An Operator whose identity state is not active still gets the copy | Backend | 0024 ignores Operator state |
| `stack-feed-migration:122` | happy ac-5.4 | An invitee's feeds registered before the migration are kept and are not read | Backend | legacy feeds kept; `skipped_unverified` |
| `stack-feed-migration:133` | happy ac-5.4 ac-7.2 | An invitee with legacy feeds sees the saved-feeds panel and a read-only feed list | Both | GET returns feeds with `verification: null`; web read-only list |
| `stack-feed-migration:143` | happy ac-5.4 | (Outline) The saved-feeds panel body counts her feeds, singular and plural | Frontend | C-SP-VERIFY-MISSING-BODY-HASFEEDS singular/plural |
| `stack-feed-migration:155` | happy ac-5.4 | Removing a legacy feed without a record works, and removing the last one switches the panel body | Both | DELETE 204 without a record; web panel body switch |
| `stack-feed-migration:163` | happy ac-5.4 | After she records her check, the read-only list gains the form | Frontend | form appears after PUT + refetch |
| `stack-feed-migration:170` | happy ac-5.4 | Legacy Stack posts without a record show a note above the list on every page | Both | GET /v1/stack-posts not gated by record; web note on every page |
| `stack-feed-migration:177` | happy ac-5.4 | With her own record the Posts note is not shown | Frontend | note hidden with record |
| `stack-feed-migration:183` | happy ac-5.4 | After the invitee records her own check, the next scheduled run reads her legacy feeds | Backend | reader reads after own row exists |
| `stack-feed-migration:193` | happy ac-5.4 | An invitee's legacy feeds count toward her limit of 10 | Backend | limit counts legacy feeds |
| `stack-feed-migration:201` | happy ac-5.4 | The migration deletes no Alert feed, Stack post or read run | Backend | 0024 deletes nothing |
| `stack-feed-migration:211` | happy ac-5.5 | The legacy shared row is left unchanged by the migration | Backend | 0024 never writes legacy table |
| `stack-feed-migration:217` | happy ac-5.5 | No application request or job reads or writes the legacy shared record after EPIC-0008 | Backend | no app statement names legacy table (type + source guard) |
| `stack-feed-migration:226` | happy ac-5.5 | A save of her own record never changes the legacy shared row | Backend | PUT writes new table only |
| `stack-feed-migration:233` | happy ac-5.5 | Deleting the legacy shared row has no effect on any Candidate after EPIC-0008 | Both | legacy row irrelevant to reads and GET; web line unchanged |
| `stack-feed-migration:244` | happy ac-5.6 | The down migration drops the new table and leaves the legacy row as it was | Backend | 0024 `down` drops new table only |
| `stack-feed-migration:252` | happy ac-5.6 | Up, down, up leaves the same copied record | Backend | up/down/up deterministic copy |
| `stack-feed-migration:261` | validation ac-5.1 | (Outline) The per-Candidate table enforces the EPIC-0005 column rules | Backend | column checks, FK (see note N-2) |
| `stack-feed-migration:276` | duplicate ac-5.1 | The table holds at most one row per Candidate | Backend | primary key `candidate_id` |
| `stack-feed-migration:284` | happy ac-5.1 ac-6.3 | Deleting a Candidate deletes her Stack posts record | Backend | `on delete cascade` |
| `stack-feed-migration:291` | permission ac-5.1 ac-6.1 | The per-Candidate table has forced row-level security with one Candidate policy | Backend | forced RLS, one policy, grants from migrate-and-grant |
| `stack-feed-migration:301` | happy ac-5.7 | The migration runs in the normal deploy with no manual step | Backend | 0024 in `migrationsFor`; compose migrate-first (DevOps) |
| `stack-feed-migration:309` | duplicate ac-5.7 | Running migrations again after EPIC-0008 changes nothing | Backend | Kysely runs 0024 once |
| `stack-feed-migration:319` | concurrent ac-5.3 | A scheduled run that starts while the deploy migrates reads the Operator either on the old rule or the new, never neither | Backend | migrate-first order + marker check + singleton queue (DevOps) |
| `stack-feed-isolation:18` | permission ac-6.1 | A Candidate-scoped database session sees only her own Stack posts record | Backend | RLS policy |
| `stack-feed-isolation:25` | permission ac-6.1 | A database session with no Candidate scope reads no Stack posts record | Backend | RLS with empty `eve.candidate_id` |
| `stack-feed-isolation:31` | permission ac-6.1 | (Outline) A write in her scope that names another Candidate is refused | Backend | RLS `with check` |
| `stack-feed-isolation:45` | permission ac-6.1 | The table owner role is not used at runtime to bypass the policy | Backend | runtime role not owner, no BYPASSRLS (existing) |
| `stack-feed-isolation:53` | permission ac-6.3 | The save takes no id and writes only the caller's row | Backend | PUT keyed by session only |
| `stack-feed-isolation:62` | permission ac-6.3 | (Outline) An attempt to aim the save at another Candidate is refused and changes nothing | Backend | strict body 400; query and headers ignored |
| `stack-feed-isolation:76` | permission ac-6.1 | The Alert feeds list never shows or counts another Candidate's record | Backend | GET reveals nothing about others |
| `stack-feed-isolation:85` | permission ac-6.2 | The Stack posts and Hiring records are stored separately per Candidate | Backend | two tables, two GETs |
| `stack-feed-isolation:92` | permission ac-6.2 | A save of either record reads nothing from the other | Backend | Stack PUT never names Hiring table |
| `stack-feed-isolation:101` | permission ac-6.3 | The RLS coverage test lists the per-Candidate Stack posts verification table | Backend | `STACK_FEED_VERIFICATION_TABLES` in RLS catalog test |
| `stack-feed-isolation:107` | permission ac-6.3 | The cross-Candidate isolation suite includes the Stack posts save and list | Backend | registry entries updated (this contract) |
| `stack-feed-isolation:114` | permission ac-6.3 | EPIC-0002 Candidate deletion removes her Stack posts record with her other data | Backend | cascade on Candidate deletion |
| `stack-feed-isolation:123` | permission ac-6.4 | A records and B is still refused and not read on A's record | Backend | A's row never gates B (POST 409, reader skip) |
| `stack-feed-isolation:134` | permission ac-6.4 | B records and both are read in the same scheduled run, each into her own Stack posts | Backend | both read in one run into own posts |
| `stack-feed-isolation:144` | permission ac-6.1 ac-6.4 | A Candidate never sees another Candidate's Stack posts or Alert feeds | Both | GETs return own data; web lists it |
| `stack-feed-isolation:155` | happy ac-8.2 | Tests that asserted the Operator-only save or the shared row now assert the per-Candidate rule | Backend | test rewrites (QA lists them) |
| `stack-feed-isolation:164` | happy ac-8.2 | Every EPIC-0005 and EPIC-0007 test that does not depend on the shared row or the Operator-only save passes unchanged | Backend | unchanged suites pass |
| `stack-feed-copy-and-unchanged:28` | permission ac-7.1 ac-7.3 | (Outline) No Stack posts surface names another person or a shared record | Frontend | banned-wording test on Stack posts surfaces |
| `stack-feed-copy-and-unchanged:46` | permission ac-7.1 | The 409 alert_feeds_not_verified message names no other person or shared record | Backend | 409 message unchanged, list-neutral |
| `stack-feed-copy-and-unchanged:54` | permission ac-7.1 | (Outline) The Stack posts parts of the daily summary name no other person or shared record | Backend | `STACK_COPY` unchanged; banned-word test |
| `stack-feed-copy-and-unchanged:66` | permission ac-7.1 | The Stack posts copy object holds no banned wording | Frontend | `stackPostsCopy` banned-word unit test |
| `stack-feed-copy-and-unchanged:72` | permission ac-7.1 | The Stack posts Alert feeds section has no control or link that points to another person or the Hiring record | Frontend | no Hiring/other-person control in section |
| `stack-feed-copy-and-unchanged:81` | empty-state ac-7.2 | The not-recorded state says she has not recorded her own check and offers the record action | Frontend | not-recorded panel copy |
| `stack-feed-copy-and-unchanged:91` | empty-state ac-7.2 | The Posts empty state before her own record points to her own record action | Frontend | Posts empty state copy and link |
| `stack-feed-copy-and-unchanged:101` | permission ac-7.1 | The global pause note does not tell an invitee to resume automation | Frontend | C-SP-PAUSED text |
| `stack-feed-copy-and-unchanged:110` | permission ac-7.2 | The Operator and an invited Candidate without a record see the same not-recorded text and action | Frontend | no role branch in UI |
| `stack-feed-copy-and-unchanged:119` | happy ac-8.1 | (Outline) Across every Stack posts action the only outbound host is the Google Alerts feed host | Both | PUT/POST/reader outbound only to feed host; web search links make no request |
| `stack-feed-copy-and-unchanged:134` | happy ac-8.1 | The EPIC-0008 changes call no AI and record no spend | Backend | no AI client, no spend rows |
| `stack-feed-copy-and-unchanged:141` | happy ac-8.1 | The outbound allowlist and separation tests pass unchanged | Backend | allowlist and separation suites pass |
| `stack-feed-copy-and-unchanged:149` | happy ac-6.2 | Hiring Alert feed registration still follows only her own Hiring record | Backend | Hiring POST unchanged |
| `stack-feed-copy-and-unchanged:156` | happy ac-6.2 | Hiring reads still follow only her own Hiring record | Backend | Hiring reader unchanged |
| `stack-feed-copy-and-unchanged:163` | happy ac-6.2 r2 | The Hiring permitted-use panel, save and response are unchanged | Both | Hiring PUT/GET unchanged except `globalPaused` (r2, OWN-1); Hiring panel unchanged |
| `stack-feed-copy-and-unchanged:171` | happy ac-6.2 | The EPIC-0008 migration changes no Hiring record, Hiring Alert feed or Hiring post | Backend | 0024 touches no Hiring table |
| `stack-feed-copy-and-unchanged:178` | happy ac-6.2 | The EPIC-0007 Hiring suites pass unchanged except the shared-record scenarios EPIC-0008 supersedes | Both | EPIC-0007 suites pass except listed rewrites |

Notes on the map:

- **N-1 (revoked Candidate, `stack-feed-own-record:326`).** The refusal comes from the session being gone. EPIC-0002's revocation deletes the Candidate's sessions; on `8d01aba` no revocation code path exists in `apps/api/src`, so the test produces the state by setting `candidate.state = 'revoked'` and deleting that Candidate's `dashboard_session` rows. The guard does not read `candidate.state`; adding that check is out of scope.
- **N-2 (`stack-feed-migration:261`, row "a verification_basis of "" after trimming").** The table refuses `""` (`char_length` between 1 and 500). A whitespace-only basis passes the table check, as in `hiring_feed_verification` and the legacy table; the API trims before writing. QA inserts `""` for that row.
- **DevOps-owned parts** of `stack-feed-migration:301` and `:319` are the compose order and the marker check, both existing.

### r2 rows (Gherkin r2, `33e157e`)

Line numbers in the table above are from `8d01aba`; Gherkin r2 moved lines in `stack-feed-own-record.feature` and `stack-feed-copy-and-unchanged.feature`. Its two new Outlines (175 scenarios, 34 Outlines):

| Scenario | Tags | Owner | Handling |
|---|---|---|---|
| `stack-feed-own-record` (Outline) The Alert feeds list carries the global pause flag for every Candidate | happy ac-1.5 r2 | Backend | GET `globalPaused` = `control_state.global_paused` in the caller's `CandidateTx`; invitee needs no `spend` feature; the cost pause leaves it `false` |
| `stack-feed-copy-and-unchanged` (Outline) The Alert feeds and Hiring Alert feeds pause notes follow the header pause control without a reload | happy ac-7.1 r2 | Frontend | after the header pause or resume succeeds, refetch both feeds queries so C-SP-PAUSED and C-HP-PAUSED follow `globalPaused` (CR-F1); no API change |

## Release and deploy notes

- **CR-F3, strict schemas and mixed versions.** `alertFeedsResponseSchema` and `hiringAlertFeedsResponseSchema` are `.strict()`, and `globalPaused` is required. While a deploy rolls out, a browser tab that still holds the pre-r2 bundle parses the new api's response, rejects the unknown `globalPaused` key, and shows the load error on the "Alert feeds" and "Hiring Alert feeds" sections. A new bundle against an old api fails the same way on the missing key. Nothing is lost and nothing is written; a reload of the tab fixes it. The window depends on how the web is shipped (not confirmed in `docker-compose.yml` or `docs/ops/deploy.md`). Accepted for this release; release note owner: DevOps. Whether strict response schemas should tolerate additive fields is a product owner decision, not part of this contract.
- **SEC-E8F-01, the 0024 binding lasts for the rest of the migration batch.** Kysely runs every pending migration in one transaction, and `bind_candidate()` cannot be undone inside it. After `0024` binds the Operator for its copy, any later migration in the same batch runs bound to the Operator. This fails safe: a later `bind_candidate()` for another Candidate raises `42501` and rolls back the whole batch, so nothing is mis-attributed. Rule: a later data migration that needs a different `bind_candidate()` binding must ship in its own deploy, not in the same pending batch as `0024` (or run its per-Candidate copies in a dedicated transaction). Today `0024` is the last migration, so this deploy is not affected.

## Blockers

- `BLOCKER[gherkin]`: G-1. `stack-feed-own-record:318` ("A save with an expired session…") and `:326` ("A Candidate whose access is revoked…") expect code `unauthenticated`. The existing guard answers **401 `session_expired`** when a cookie is present but its session row is idle-expired or deleted (`session.service.ts:47-50`, EPIC-0005 `stack-posts-page.feature:134`). This contract keeps the existing guard. Required correction: change both `Then` steps to `session_expired` (or "401"). Does not block Frontend (every 401 goes to sign-in) or implementation; it blocks those two QA assertions as written. Recorded as BE-4.

## Cost reporting

Mode: `reporting_only`. Estimate: **Estimate unavailable** (no model pricing or token telemetry in this environment). Actual: **Actual cost unavailable**. The feature makes no AI calls.

## TL;DR for downstream agents

v1.22.0 is a behaviour change; r2 (OWN-1) adds `globalPaused` to the Alert feeds and Hiring feeds responses. `PUT /v1/stack-posts/alert-feeds/verification` keeps its strict body (`verifiedOn`, `verificationBasis`), its field errors and its `200 AlertFeedsResponse`, but has no role check: every Candidate upserts their own row in the new `alert_feed_candidate_verification` table, and the `404 not_found` is gone. `GET /v1/stack-posts/alert-feeds` returns `{ verification, feeds, limit: 10, globalPaused }` with `verification` = the caller's own row or `null` and `globalPaused` the global pause flag only (r2); `GET /v1/stack-posts/hiring-feeds` gains the same `globalPaused`. Both schemas are strict: an old-bundle tab shows a load error on both feeds sections until reload (CR-F3); `feeds` can be non-empty while `verification` is `null` (legacy invitee feeds). Registration keeps its check order (session → CSRF → body → own record 409 `alert_feeds_not_verified` with the unchanged message → `limit_reached` → `duplicate` → `in_other_list` → one fetch → locked re-check), takes only the per-Candidate advisory lock and re-reads the caller's row with a plain read; the legacy row is never locked or read. The worker runs `StackPostsReader` once per active Candidate in their own scope, each in its own try/catch (`"not_active"`, `"failed"` entries), before the unchanged Hiring loop; only a whole-loop failure is rethrown. The summary's Stack posts parts use the summary Candidate's own row (`verified`, field name kept). Migration `0024` creates the table (forced RLS, policy copied from 0021) and copies the legacy row to the Operator only when exactly one Operator and the row exist; the legacy table stays, unread. Frontend: key the not-recorded panel on `verification === null` and its body on `feeds.length`; treat any 401 as sign-in; no 404 handling is needed. One Gherkin fix is open (G-1, `session_expired`). Full scenario-by-scenario map above; the backend-spec repeats it with test columns.
