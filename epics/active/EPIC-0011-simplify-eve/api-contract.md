# API contract handoff: Simplify Eve (EPIC-0011, v1.28.0)

Base: branch `epic-0011/simplify-eve` at `b4a15bbf` (from main `5c24f151`). Single writer: Backend Engineer (contract task, Opus). Inputs: `prd.r1.md` (approved), `gherkin/` (9 files, 179 scenarios), `architecture.md`, `design-spec.md`, `overnight-decisions.md` (owner approved API-C4 and "Closed from Interview or Offer records `rejection`").

This document is self-contained for Backend implementation, Frontend, QA, DevOps and Security. It extends the v1.27.0 handoff (`epics/active/EPIC-0010-pasted-job-description/api-contract.r1.md`) and, through it, the EPIC-0001 handoff. Everything not named here is unchanged. It makes exactly four additive changes: **C1** the `offer` Outcome type, **C2** the per-user Advanced flag, **C3** manual-complete from a prepared Draft, and **C4** read-only board fields on `GET /v1/applications`. Nothing is renamed or removed (AC-4.4).

Cost reporting (AGENTS.md): mode `reporting_only`. Estimate unavailable: no per-role telemetry or defensible price data for this run (`overnight-decisions.md`). Actual cost unavailable for this task.

## Version

`v1.28.0`, after v1.27.0 (EPIC-0010). D19 applies: if another contract merges first, renumber at the merge. The same rule applies to migration `0033-simplify-eve`.

## Base URL

Unchanged. Same origin as the SPA: `/v1/...`. Locally `http://localhost:5173` proxies `/v1` to the api; production serves both from one host.

## Authentication

Unchanged (ADR 0007, 0010). Session cookie `__Host-ja_session` from Google sign-in (invite-only). Every non-GET needs header `x-csrf-token` equal to `csrfToken` from `GET /v1/session`. No session: `401 unauthenticated` (or `session_expired`). Missing or wrong CSRF: `403 csrf_invalid`. Both are checked before the body is read, so nothing is validated or stored. Every route below acts only on the session Candidate's own rows, through `TenantDatabase.run` (RLS bound to that Candidate). No route takes a Candidate ID. JSON responses send `cache-control: no-store`.

| Route | Who can call | Converted-feature guard |
|---|---|---|
| `GET /v1/me` (C2 fields) | any signed-in Candidate | none |
| `PUT /v1/me/advanced` (C2) | any signed-in Candidate | none |
| `POST /v1/me/notes/{note}/dismiss` (C2) | any signed-in Candidate | none |
| `PUT /v1/submission/automatic` (C2 side effect) | unchanged: Operator until `submission` is converted | `@ConvertedFeature("submission")`, unchanged |
| `POST /v1/applications/{id}/manual-complete` (C3) | any signed-in Candidate for the Draft path; the `blocked` path needs the `submission` capability | **removed from this route**; the service checks the capability on the `blocked` path |
| `POST /v1/applications/{id}/outcomes`, `PATCH /v1/outcomes/{id}`, `GET /v1/applications/{id}/outcomes` (C1) | any signed-in Candidate (unchanged) | none |
| `GET /v1/applications` (C4 fields) | any signed-in Candidate (unchanged) | none |

## Common response envelope

None. Success bodies are the documented objects.

## Error format

Unchanged envelope (`apiErrorResponseSchema`, strict):

```json
{ "error": { "code": "<ApiErrorCode>", "message": "<string>" } }
```

`feature` (`"submission"`) is present only on `feature_not_yet_available`, as today. No other optional key is added.

### New error code (v1.28.0)

| Code | Status | Message (byte for byte) | When |
|---|---|---|---|
| `advanced_locked` | 409 | `Advanced stays on while automatic applying is on. Turn off automatic applying first.` | `PUT /v1/me/advanced` with `{"enabled": false}` while the caller's `activation_state.automatic_enabled` is true (AC-3.9, D4). Nothing is written. |

Export the message as `ADVANCED_ERROR_MESSAGES.advanced_locked` from `packages/contracts/src/errors.ts`. The api sends it, and MSW handlers import it. The web does not normally show it: the switch is disabled while locked (AC-3.5) and shows the copy-deck note instead. If the web ever receives it (for example, automatic was turned on from another device), it shows the copy-deck "could not save" error and refetches `GET /v1/me`. Exhaustive maps over `ApiErrorCode` must add `advanced_locked`.

Existing codes reused (unchanged messages): `bad_request` (400), `unauthenticated` (401, `Sign in to continue.`), `csrf_invalid` (403), `not_found` (404, `Not found.`), `application_state_conflict` (409, `This Application can't do that in its current state.`), `feature_not_yet_available` (409, `This feature isn't available for your account yet.`, with `feature: "submission"`), `gate_requirements_unmet` (409, unchanged), `internal_error` (500), `service_unavailable` (503).

## Endpoints

### C1. `offer` Outcome type

**Schema.** `outcomeTypeSchema` in `packages/contracts/src/records.ts` becomes:

```ts
z.enum(["confirmation", "rejection", "interview_invitation", "request_for_action", "offer"])
```

`offer` is appended last, so no existing value moves. This is the only change to any existing enum in this contract (ST:158).

**Routes that accept it (shapes unchanged otherwise):**

`POST /v1/applications/{id}/outcomes`
- **Auth:** session + CSRF. Any Candidate, own Applications only.
- **Request body** (`outcomeRequestSchema`, strict): `{ "type": OutcomeType }`. Any other value, a missing `type` or an extra key → `400 bad_request` (BRD:149: `"promotion"` → 400).
- **Success:** `201 Outcome` (unchanged status; the Gherkin "200" in BRD:143 means success, and QA asserts 201).
- **Errors:** `400 bad_request`; `401`; `403 csrf_invalid`; `404 not_found` (id not a UUID, or not the caller's Application); `409 application_state_conflict` (details deleted, minimal record).
- **Notes:** not idempotent. Each call adds one Outcome row. The board always derives its column from the newest Outcome (C4), so a double click adds a second identical Outcome and the column is still correct.

`PATCH /v1/outcomes/{id}`
- **Auth:** session + CSRF. Own Outcomes only.
- **Request body:** `{ "type": OutcomeType }`, strict, as above.
- **Success:** `200 Outcome`. Only `type` and `updatedAt` change. `createdAt` does not change, so an edit never reorders the Outcomes (C4 ordering).
- **Errors:** `400`, `401`, `403`, `404 not_found` (not a UUID, not the caller's, or deleted with detailed records).
- **Notes:** idempotent: the same type again returns 200 with the same values except `updatedAt`.

`GET /v1/applications/{id}/outcomes`: unchanged, now may return `type: "offer"`.

**There is no Outcome delete endpoint, and this contract adds none.** A backward board move edits the placing Outcome (architecture D8). See "Move-to mapping" under C4.

**Other readers.**
- `MinimalRecord.finalStatus` (a free string) may now be `"offer"` when the newest Outcome was `offer` at deletion. The web maps it to the Offer word.
- The daily summary email renders no Outcome types, and there is no data export in this release. No email or export change is needed for C1.
- Database: migration 0033 widens the `outcome.type` check (see "Migration 0033").

**Example.**

```json
POST /v1/applications/3c9a2f1e-5b6d-4c1a-9e2f-7a8b9c0d1e2f/outcomes
{ "type": "offer" }

201
{ "id": "a1b2c3d4-0000-4000-8000-000000000001", "applicationId": "3c9a2f1e-5b6d-4c1a-9e2f-7a8b9c0d1e2f",
  "type": "offer", "source": "candidate", "excerpt": null,
  "createdAt": "2026-11-07T10:00:00.000Z", "updatedAt": "2026-11-07T10:00:00.000Z" }

POST …/outcomes { "type": "promotion" }
400 { "error": { "code": "bad_request", "message": "<unchanged bad_request message>" } }
```

### C2. Advanced: automatic applying (per-user visibility flag)

The flag only changes what the web shows. Writing it never changes `automaticEnabled`, the Activation Gate, cap, pause, cost ceiling, queue or any Application (AC-3.4). The server enforces **`automatic_enabled ⇒ advanced_enabled`** in both directions (D4).

**Storage.** New table `candidate_view_setting`, one row per Candidate (migration 0033). A missing row reads as the defaults: `advancedEnabled false`, `simplerNoteDue false`, `improveListDismissed false`. Invite creation seeds nothing.

**Lock order (D4).** Every writer of `advanced_enabled` or `activation_state.automatic_enabled` in this contract takes, in one transaction: `activation_state` row `FOR UPDATE` (absent row: nothing to lock, reads as automatic off), then the `candidate_view_setting` row (upsert). This is appended after the existing order (preferences → application → posting → submission_day → controls), so two concurrent writers cannot deadlock or leave the invariant broken.

#### `GET /v1/me` (changed)

- **Auth:** session. Any Candidate. Reads only the caller's identity row, `candidate_view_setting` row and `activation_state` row.
- **Path helper:** `ME_PATH` (unchanged).
- **Success:** `200`, `meResponseSchema` (still `.strict()`), with four new **required** keys:

```ts
{
  candidateId: string /* uuid */,
  email: string | null,
  isOperator: boolean,
  capabilities: { submission: "available" | "not_yet", notifications: "available" | "not_yet", spend: "available" | "not_yet" },
  // v1.28.0 (C2):
  advancedEnabled: boolean,       // candidate_view_setting.advanced_enabled; false when no row
  advancedLocked: boolean,        // activation_state.automatic_enabled; false when no activation_state row
  simplerNoteDue: boolean,        // candidate_view_setting.simpler_note_due; false when no row
  improveListDismissed: boolean,  // candidate_view_setting.improve_list_dismissed_at IS NOT NULL; false when no row
}
```

- **Invariant visible to clients:** `advancedLocked === true` implies `advancedEnabled === true`. If stored data ever breaks this (legacy row, see migration step 3), the response still reports the stored `advancedEnabled`, and the web treats `advancedLocked` as forcing the Advanced view on and the switch locked.
- **How the web uses each field:**
  - `advancedEnabled`: nav group, Home automation cards, setup checklist, hidden-route note (AC-3.2, 3.2a, 3.6).
  - `advancedLocked`: switch disabled with the copy-deck note and a link to `/pause-and-cost#automatic` (AC-3.5). This is the only source of the lock for non-Operators, because `GET /v1/submission/status` returns 409 to them.
  - `simplerNoteDue`: show the "Eve is simpler now" note on Home when `simplerNoteDue && !advancedEnabled` (AC-7.3).
  - `improveListDismissed`: hide "Improve your results" (AC-2.5).
- **Errors:** `401 unauthenticated` (session-ending path, as today); `500 internal_error`. On any non-401 failure the web renders the safe view `{ advancedEnabled: false, advancedLocked: false, isOperator: false, simplerNoteDue: false, improveListDismissed: false }` with Needs-you still shown (AC-3.8, D3).
- **Notes:** read-only, no side effect. One primary-key read per table. The web caches it as the `viewer` query (`staleTime` 5 minutes) and replaces it with the body of any write below.

Example:

```json
GET /v1/me
200
{ "candidateId": "5f1e7c2a-1111-4a2b-8c3d-000000000002", "email": "bisi@example.com", "isOperator": false,
  "capabilities": { "submission": "not_yet", "notifications": "not_yet", "spend": "not_yet" },
  "advancedEnabled": false, "advancedLocked": false, "simplerNoteDue": true, "improveListDismissed": false }
```

#### `PUT /v1/me/advanced` (new)

- **Auth:** session + CSRF. Any Candidate; writes only the caller's row.
- **Path helper:** `ME_ADVANCED_PATH = "/v1/me/advanced"`.
- **Request body** (`setAdvancedRequestSchema`, strict): `{ "enabled": boolean }`. A missing or non-boolean `enabled`, `null`, or any extra key (for example `candidateId`) → `400 bad_request`, nothing written. Query parameters are ignored.
- **Processing, one transaction:**
  1. Lock the caller's `activation_state` row `FOR UPDATE`. An absent row means automatic is off.
  2. If `enabled` is false and `automatic_enabled` is true → `409 advanced_locked`. Nothing is written.
  3. Upsert `candidate_view_setting` for the caller: `insert (candidate_id, advanced_enabled, updated_at) … on conflict (candidate_id) do update set advanced_enabled = excluded.advanced_enabled, updated_at = excluded.updated_at`. `simpler_note_due` and `improve_list_dismissed_at` are never changed by this route (a new row takes their defaults).
  4. Read and return the `/v1/me` body.
- **Success:** `200 MeResponse` (the full `GET /v1/me` body after the write).
- **Errors:** `400 bad_request`; `401`; `403 csrf_invalid`; `409 advanced_locked`; `500 internal_error`.
- **Idempotency:** setting the current value again returns 200 with the same body (ADV:110: `true` while automatic is on → 200). Only `updated_at` may change.
- **Side effects:** none outside `candidate_view_setting`. It reads `activation_state` but never writes it (AC-3.4).

Examples:

```json
PUT /v1/me/advanced   (x-csrf-token: …)
{ "enabled": true }
200 { …, "advancedEnabled": true, "advancedLocked": false, "simplerNoteDue": true, "improveListDismissed": false }

PUT /v1/me/advanced   (Operator with automaticEnabled true)
{ "enabled": false }
409 { "error": { "code": "advanced_locked", "message": "Advanced stays on while automatic applying is on. Turn off automatic applying first." } }

PUT /v1/me/advanced
{ "enabled": false, "candidateId": "…" }
400 { "error": { "code": "bad_request", "message": "<unchanged bad_request message>" } }
```

#### `POST /v1/me/notes/{note}/dismiss` (new)

- **Auth:** session + CSRF. Any Candidate; writes only the caller's row.
- **Path helper:** `meNoteDismissPath(note: MeNote) => \`/v1/me/notes/${note}/dismiss\``; `meNoteSchema = z.enum(["simpler_now", "improve_results"])`.
- **Path parameter `note`:**
  - `simpler_now`: the "Eve is simpler now" note (AC-7.3). Sets `simpler_note_due = false`.
  - `improve_results`: the "Improve your results" list (AC-2.5). Sets `improve_list_dismissed_at = coalesce(improve_list_dismissed_at, now())`.
  - Any other value → `404 not_found`. Nothing is written.
- **Request body:** none. A body, if sent, is ignored.
- **Processing:** upsert the caller's `candidate_view_setting` row, changing only the named column (a new row takes the defaults for the others, so `advanced_enabled` stays false). It does not lock `activation_state`, because it never touches `advanced_enabled`.
- **Success:** `200 MeResponse`.
- **Errors:** `401`; `403 csrf_invalid`; `404 not_found`; `500 internal_error`.
- **Idempotency:** repeating it returns 200 with the same body. The first dismissal time is kept.
- **No un-dismiss route.** The design spec's Undo toast for "Improve your results" (`home.improve.dismissed`) is a web behaviour: the web hides the list at once and sends this request when the toast closes without Undo (or on navigation away). Undo cancels the pending request. No contract change.

Example:

```json
POST /v1/me/notes/improve_results/dismiss   (x-csrf-token: …)
200 { …, "advancedEnabled": false, "advancedLocked": false, "simplerNoteDue": true, "improveListDismissed": true }

POST /v1/me/notes/everything/dismiss
404 { "error": { "code": "not_found", "message": "Not found." } }
```

#### `PUT /v1/submission/automatic` (changed side effect, same shapes)

- **Auth:** unchanged: session + CSRF, then `@ConvertedFeature("submission")`. A non-Operator gets `409 feature_not_yet_available` (`feature: "submission"`) before anything else, as today.
- **Request and response:** unchanged (`{ "enabled": boolean }` → `200 SubmissionStatus`; `409 gate_requirements_unmet` when enabling before the gate passed, with nothing written).
- **New behaviour for `{ "enabled": true }`:** in one transaction, lock `activation_state` `FOR UPDATE`, set `automatic_enabled = true`, then upsert `candidate_view_setting.advanced_enabled = true` (other columns unchanged; a new row takes the defaults). Both writes commit together or not at all.
- **`{ "enabled": false }`:** unchanged. The Advanced flag is never touched (it stays on; the switch unlocks).
- **Web:** after either call, invalidate the `viewer` query (the response is `SubmissionStatus`, not `MeResponse`).

### C3. `POST /v1/applications/{id}/manual-complete` (changed)

The route now has two paths. The **Draft path** (no submission state) is new and open to every Candidate; it is board tracking, spends nothing and never counts toward the daily cap. The **blocked path** is exactly as today, and only callers with the `submission` capability (the Operator until slice E) can use it.

- **Auth:** session + CSRF. The method-level `@ConvertedFeature("submission")` decorator is **removed from this route only** (every other submission route keeps it). The service checks `capabilityFor("submission", isOperator)` itself on the blocked path. Security reviews this split.
- **Path helper:** `manualCompletePath(id)` (unchanged).
- **Request body:** none (unchanged).
- **Processing order, one transaction.** The first refusal ends the request, and nothing is written on any refusal.
  1. Session and CSRF (`401`, `403`).
  2. `id` is not a UUID → `404 not_found`.
  3. Read the caller's Application `FOR UPDATE` (`candidate_id` = session Candidate). None → `404 not_found`. This covers another Candidate's Application for **every** caller (BRD:124). Before v1.28.0, a non-Operator got `409 feature_not_yet_available` here; now they get 404.
  4. `submission_state = 'manual'` → `200`, no write (idempotent, unchanged).
  5. `submission_state = 'blocked'`:
     - caller lacks the `submission` capability → `409 feature_not_yet_available` with `feature: "submission"`;
     - otherwise, as today: set `submission_state = 'manual'`, `manual_completed_at = now`, `submitted_local_day = null`, `updated_at = now` → `200`.
  6. `submission_state IS NULL` (Draft path, any caller):
     - `details_deleted_at IS NOT NULL` (minimal record) → `409 application_state_conflict`;
     - `sample_state IS NOT NULL` (a sample awaiting review, approved and waiting to be sent, or rejected) → `409 application_state_conflict`. This keeps Activation Gate samples and their counts untouched;
     - otherwise set `submission_state = 'manual'`, `manual_completed_at = now`, `submitted_local_day = null`, `updated_at = now` → `200`. `submission_kind` stays null. Any `ApplicationState` is accepted (`prepared`, `generating`, `documents_ready`, `documents_blocked`, `documents_failed`): the user may have applied with their own documents.
  7. Any other state (`queued`, `submit_claimed`, `submitting`, `confirmed`, `uncertain`, `declined`, `not_submitted`) → `409 application_state_conflict`.
- **Success:** `200 Submission` (`submissionSchema`, unchanged), read after the write. For the Draft path: `state: "manual"`, `kind: null`, `manualCompletedAt` set, `submittedWatDay: null`, `sample: null`.
- **Errors:** `401`; `403 csrf_invalid`; `404 not_found`; `409 feature_not_yet_available` (blocked path only); `409 application_state_conflict`; `500`.
- **Idempotency and concurrency:** the row lock serialises this route with queue, sample, the worker claim and detail deletion. A second call returns 200 with the same `manualCompletedAt` and writes no second record (BRD:118). Queue after a Draft completion is refused by its existing state check.
- **Daily cap:** `submitted_local_day` stays null, so the Application never counts toward `todayCount` or the cap (BRD:91).
- **One-way.** No route turns `manual` back into no submission state. The web confirms first (AC-6.3, BRD:75).

Examples:

```json
POST /v1/applications/3c9a…/manual-complete   (non-Operator, Draft, x-csrf-token: …)
200
{ "state": "manual", "kind": null, "attemptNumber": 0, "submittedAt": null, "submittedWatDay": null, "evidence": null,
  "captchaAfterSubmit": false, "blockedReason": null, "blockedSubReason": null, "blockedDetail": null, "blockedQuestion": null,
  "blockedAt": null, "queuedForWatDay": null, "sample": null, "declinedReason": null, "declinedAt": null,
  "markedNotSubmittedAt": null, "manualCompletedAt": "2026-11-07T10:05:00.000Z", "override": null }

POST …/manual-complete   (queued)
409 { "error": { "code": "application_state_conflict", "message": "This Application can't do that in its current state." } }

POST …/manual-complete   (non-Operator, own blocked Application)
409 { "error": { "code": "feature_not_yet_available", "message": "This feature isn't available for your account yet.", "feature": "submission" } }

POST …/manual-complete   (another Candidate's Application, any caller)
404 { "error": { "code": "not_found", "message": "Not found." } }
```

### C4. Board fields on `GET /v1/applications` (changed, read-only)

- **Auth:** session. Any Candidate, own Applications only (unchanged).
- **Query parameters:** unchanged (`retention=due|waiting` optional; anything else ignored). The cap of 500 rows, newest first (or earliest expiry first with `retention`), is unchanged.
- **Response:** `applicationsResponseSchema` becomes `{ applications: ApplicationListItem[] }` (strict), where `ApplicationListItem = ApplicationSummary` plus five **required** keys:

```ts
{
  ...ApplicationSummary,                       // every v1.27.0 field, unchanged
  submissionState: SubmissionState | null,     // application.submission_state, as stored; submissionStateSchema values
  submissionKind: "automatic" | "sample" | null,   // application.submission_kind, as stored
  sampleState: "awaiting_review" | "approved" | "rejected" | null,   // application.sample_state; sampleStateSchema values
  latestOutcome: { id: string /* uuid */, type: BoardOutcomeType, createdAt: string /* ISO datetime */ } | null,
  requestForAction: boolean,
}
// BoardOutcomeType = "confirmation" | "rejection" | "interview_invitation" | "offer"
//   (boardOutcomeTypeSchema = outcomeTypeSchema.exclude(["request_for_action"]))
```

- **Field rules:**
  - `latestOutcome`: the caller's newest Outcome for this Application by `(created_at desc, id desc)` whose type is **not** `request_for_action`; null when there is none.
  - `requestForAction`: true exactly when the newest Outcome overall, by the same order, is `request_for_action`.
  - Minimal record (`detailsDeletedAt` set): Outcomes were deleted with the details, so `latestOutcome` is null and `requestForAction` is false. The three submission fields keep their stored values.
  - A manual Application has `submissionState: "manual"` and `submissionKind: null`. The Gherkin rows "submissionKind manual" (BRD:52, ST:71) mean `submissionState: "manual"`.
  - Every value is the caller's own data, from one query with a lateral join on `outcome` (index `outcome_application_idx (candidate_id, application_id, created_at)` exists). No N+1.
- **Scope:** only `GET /v1/applications` gains these keys. `ApplicationSummary` itself is **unchanged**, so `GET /v1/applications/{id}` (`ApplicationDetail`), `POST /v1/applications`, `GET /v1/submissions` and the sample lists keep their v1.27.0 shapes. The architecture says "`applicationSummarySchema` gains these fields". This contract scopes them to the list instead, because the summary is reused by five routes, and the board reads only the list. If a later screen needs them on the detail, that is a contract change.
- **Schema placement:** `submission.ts` already imports `documents.ts`, so `documents.ts` must not import `submission.ts`. Define `applicationListItemSchema`, `boardOutcomeTypeSchema` and `applicationsResponseSchema` in one module that may import both (for example a new `packages/contracts/src/application-board.ts`), remove the old `applicationsResponseSchema` from `documents.ts`, and re-export it from the package root under the same name, so `import { applicationsResponseSchema } from "@eve/contracts"` still works.
- **Errors:** unchanged (`401`, `500`).

#### Placement and Move-to mapping (web, documented here so Frontend and QA share one reading)

The board is derived on the web (`boardColumn`, `moveAction`; architecture D6 to D8). The API only supplies the fields and the writes. First match wins:

1. Safety override: `submissionState ∈ {blocked, uncertain}` or `sampleState = "awaiting_review"` → **Needs you**, whatever the flag (AC-3.7).
2. `latestOutcome.type`: `offer` → Offer, `interview_invitation` → Interview, `rejection` → Closed, `confirmation` → Applied.
3. `submissionState`: `manual` or `confirmed` → Applied; `declined` or `not_submitted` → Closed; `queued`, `submit_claimed`, `submitting` → Sending when `advancedEnabled`, otherwise Draft with the "waiting to send automatically" reason line.
4. Otherwise Draft, with the reason from `state` and `failure`.

`requestForAction` adds the "Employer asked for something" line in whatever column the card is in.

| Move | Write | Notes |
|---|---|---|
| Draft → Applied ("I applied") | `POST /v1/applications/{id}/manual-complete` (C3), after the confirm dialog | Offer it only when `submissionState === null && sampleState === null && detailsDeletedAt == null`. Otherwise the server answers `409 application_state_conflict`. |
| Applied → Interview / Offer / Closed; Interview → Offer / Closed; Offer → Closed | `POST /v1/applications/{id}/outcomes` with `interview_invitation` / `offer` / `rejection` | Closed from Interview or Offer records `rejection` (owner decision, 2026-11-07). |
| Interview / Offer / Closed (placed by `latestOutcome`) → an earlier column | `PATCH /v1/outcomes/{latestOutcome.id}` with the target type (Applied = `confirmation`) | No delete endpoint exists. Editing keeps `createdAt`, so the edited Outcome stays the newest. |
| Applied → Draft; Closed placed by `declined` / `not_submitted` → anywhere | refused in the web, with a one-line reason | Not reversible on the server. |
| Into or out of Sending or Needs you | refused in the web; link to `/blocked`, `/uncertain` or `/activation` | AC-6.7. |
| Undo toast after an Outcome move | `PATCH /v1/outcomes/{createdOrEditedId}` back to the previous placing type (`confirmation` when the previous column was Applied) | Undo leaves one extra Outcome row in the history. The column is correct. |

**Stale board (BRD:218).** The API has no version precondition on these writes. Before it resolves a move, the web refetches `GET /v1/applications` (or uses data under 5 seconds old) and recomputes `moveAction` from the fresh card. If the move is no longer valid, it shows the copy-deck conflict line and does not write. A `409` or `404` from the write also triggers a refetch and the same line.

Example list row:

```json
GET /v1/applications
200
{ "applications": [
  { "id": "3c9a…", "jobPostingId": "8b0e…", "company": "Paystack", "roleTitle": "Senior Frontend Engineer",
    "requisitionId": "4012345", "applicationUrl": "https://boards.greenhouse.io/paystack/jobs/4012345",
    "pastedDescription": false, "manualOnly": false, "state": "documents_ready", "careerProfileVersion": 3,
    "blockedDocument": null, "blockedClaim": null, "failure": null, "coverLetterStatus": "not_submitted",
    "createdAt": "2026-11-01T09:00:00.000Z", "updatedAt": "2026-11-07T10:05:00.000Z",
    "detailsDeletedAt": null, "expiresOn": "2027-11-01", "override": null,
    "submissionState": "manual", "submissionKind": null, "sampleState": null,
    "latestOutcome": { "id": "a1b2…", "type": "interview_invitation", "createdAt": "2026-11-06T12:00:00.000Z" },
    "requestForAction": true },
  { "id": "9d1f…", "…": "…", "state": "prepared",
    "submissionState": null, "submissionKind": null, "sampleState": null, "latestOutcome": null, "requestForAction": false }
] }
```

## Migration 0033 (`0033-simplify-eve`)

Frozen pure SQL, one transaction, importing nothing from the app. Register it in `migrations/index.ts`, `SCHEMA_MARKERS` and `qa-migration-numbers.spec.ts`. If another branch merges a 0033 first, renumber to the next free number (D19); never rename after production.

1. **Table.**
   ```sql
   create table candidate_view_setting (
     candidate_id uuid primary key references candidate(id) on delete cascade,
     advanced_enabled boolean not null default false,
     simpler_note_due boolean not null default false,
     improve_list_dismissed_at timestamptz null,
     updated_at timestamptz not null
   );
   alter table candidate_view_setting enable row level security;
   alter table candidate_view_setting force row level security;
   create policy candidate_view_setting_candidate on candidate_view_setting for all
     using (candidate_id = (select public.bound_candidate()) and candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid)
     with check (candidate_id = (select public.bound_candidate()) and candidate_id = nullif(current_setting('eve.candidate_id', true), '')::uuid);
   ```
   The policy text is copied from 0024 (and 0022). Grants come from `migrate-and-grant`, as for every Candidate table (app role: select, insert, update).
2. **Seed (AC-7.2, AC-7.3).** For each row of `select id, role from candidate where role = 'operator' or state = 'active'`: bind as 0024 does (`select set_config('eve.candidate_id', id, true), public.bind_candidate(id::uuid)`), then
   `insert into candidate_view_setting (candidate_id, advanced_enabled, simpler_note_due, updated_at) values (id, role = 'operator', role <> 'operator', now()) on conflict (candidate_id) do nothing`.
   Clear the setting at the end (`set_config('eve.candidate_id', '', true)`). The Operator gets Advanced on with no note. Every other active Candidate gets Advanced off with the note due. Revoked or deleting Candidates and Candidates created later get no row, which reads as off with no note. There is no automation detection (OQ-1, UPG:36). `on conflict do nothing` means a rerun never overwrites a flag a user set (UPG:47).
3. **Invariant check, log only.** `raise notice` the count of `activation_state` rows with `automatic_enabled = true` whose Candidate is not an Operator. The expected count is 0, because `submission` is Operator-only. Nothing is changed. If it is ever non-zero, `GET /v1/me` reports `advancedLocked: true` for them, and the web forces the Advanced view on.
4. **Outcome type.** Drop the existing check on `outcome.type` (Postgres default name `outcome_type_check`; the migration reads the name from `pg_constraint` for `conrelid = 'outcome'::regclass` on column `type` and fails if it finds none or more than one), then
   `alter table outcome add constraint outcome_type_check check (type in ('confirmation', 'rejection', 'interview_invitation', 'request_for_action', 'offer'))`.
5. `recordSchemaMarker(db, "0033-simplify-eve")` as the last statement.
6. **`down` (development only).** Refuse (raise) if any `outcome` row has `type = 'offer'`. Otherwise restore the four-value check and drop `candidate_view_setting`.

AC-7.1 holds: no existing row in any other table is inserted, updated or deleted. QA proves it with row checksums of every other table before and after (UPG:11).

**Rollback.** Image-only. Old code never reads `candidate_view_setting`. Once `offer` rows exist, an older web cannot parse those Outcomes (strict enum), so the fix is forward, not a data rewrite. DevOps takes a verified backup before the constraint change.

## MSW handlers (Frontend)

Derive from the schemas in `packages/contracts`, and import `ADVANCED_ERROR_MESSAGES`.

- `GET /v1/me`: fixtures for the Operator (`advancedEnabled: true`, `advancedLocked` true or false, `simplerNoteDue: false`), an existing invitee (`advancedEnabled: false`, `simplerNoteDue: true`), a new invitee (all four false), a 2-second delay variant (NAV:136, NAV:144) and a 500 variant (NAV:152).
- `PUT /v1/me/advanced`: parse with `setAdvancedRequestSchema` (else 400). `enabled: false` while the fixture's `advancedLocked` is true → `409 advanced_locked`. Otherwise update the fixture and return it. Add a 500 variant (ADV:162).
- `POST /v1/me/notes/:note/dismiss`: `simpler_now` / `improve_results` update the fixture; anything else → 404.
- `PUT /v1/submission/automatic`: Operator `enabled: true` also sets the `/v1/me` fixture's `advancedEnabled` and `advancedLocked` true; `enabled: false` sets `advancedLocked` false only. Non-Operator → `409 feature_not_yet_available` (`feature: "submission"`).
- `POST /v1/applications/:id/manual-complete`: follow the processing order above, keyed by fixture state, including the non-Operator blocked → `409 feature_not_yet_available` and sample → `409 application_state_conflict` cases. Add a 500 variant (BRD:212).
- `POST /v1/applications/:id/outcomes` → `201 Outcome`; `PATCH /v1/outcomes/:id` → `200 Outcome`. Both accept `offer`, update the list fixture's `latestOutcome` and `requestForAction`, and return 400 for an unknown type.
- `GET /v1/applications`: every fixture gains the five C4 keys. Include one per board column, a `request_for_action` after `interview_invitation`, a queued one, a blocked one, an uncertain one, a sample `awaiting_review`, a rejected sample with null submission state, and a minimal record.

## Compatibility and breaking changes for consumers

- Strict schemas gained required keys: `MeResponse` (+4) and the `GET /v1/applications` row (+5). Every web fake, api response builder and test fixture must add them. A stale browser bundle fails to parse `/v1/me` (it falls back to the safe view) and `/v1/applications` (page error until reload). Deploy web and API together, as with every strict additive bump.
- `outcomeTypeSchema` gains `offer`. Exhaustive maps typed `Record<OutcomeType, …>` must add it (`entities/outcome`, `entities/requisition-record`, minimal record `finalStatus` copy).
- `ApiErrorCode` gains `advanced_locked`.
- Behaviour change on an existing route: `manual-complete` answers a non-Operator's request for another Candidate's Application with `404 not_found` (was `409 feature_not_yet_available`), and accepts a non-Operator's own Draft. The blocked path's answers are unchanged.
- New paths: `ME_ADVANCED_PATH`, `meNoteDismissPath`, `meNoteSchema`, `setAdvancedRequestSchema`, `boardOutcomeTypeSchema`, `applicationListItemSchema` (type `ApplicationListItem`).
- Unchanged: `ApplicationSummary`, `ApplicationDetail`, `Submission`, `SubmissionStatus`, every posting schema, and every query parameter and tab value. "Not a match" is served by the existing `tab=skipped` and `tab=excluded_family` queries, each with its own cursor (architecture Data flow 3). No API-C is needed for it (ST:188).

## Known risks and trade-offs

- **The C3 guard split is the safety-critical change.** Dropping `@ConvertedFeature` from one route means the capability check moves into the service. A future edit that reorders steps 5 and 6 could let a non-Operator complete a blocked automatic Application. Integration tests must cover the non-Operator blocked → 409 case and the Draft → 200 case, and Security reviews the split.
- **Draft completion refuses every sample** (`sampleState` not null), including rejected ones. This is stricter than the architecture's "`submission_state IS NULL`". It protects Activation Gate counts and the pending send of an approved sample. A user with a rejected sample they applied to by hand cannot track it as Applied. 📌 POST-LAUNCH: allow `rejected` if users ask.
- **C4 scoped to the list.** The detail page cannot place a card on its own. That is fine for now, but it is a later contract change if a screen needs it.
- **Unpaged list.** `GET /v1/applications` returns at most 500 rows, and the board inherits that cap. Board paging per column is a later contract change.
- **No optimistic concurrency on Outcome writes.** Two devices can edit the same Outcome; the last write wins. The web refetches before each move (BRD:218).

## Changelog

| Version | Date | Changes |
|---|---|---|
| v1.28.0 | 2026-11-07 | EPIC-0011 Simplify Eve, four additive changes. **C1:** `outcomeTypeSchema` adds `offer` (DB check widened in 0033). **C2:** `GET /v1/me` adds required `advancedEnabled`, `advancedLocked`, `simplerNoteDue`, `improveListDismissed`; new `PUT /v1/me/advanced` (`{enabled}` → `MeResponse`; `409 advanced_locked` turning off while automatic is on); new `POST /v1/me/notes/{simpler_now|improve_results}/dismiss` (idempotent, → `MeResponse`); `PUT /v1/submission/automatic` with `enabled: true` also sets Advanced on in the same transaction. **C3:** `POST /v1/applications/{id}/manual-complete` accepts an Application with no submission state and no sample (open to every Candidate, never counts toward the cap; minimal record or sample → `409 application_state_conflict`). The blocked path keeps the `submission` capability check, now in the service; another Candidate's Application is `404` for every caller. **C4:** `GET /v1/applications` rows add required `submissionState`, `submissionKind`, `sampleState`, `latestOutcome` (newest non-`request_for_action` Outcome) and `requestForAction`; `ApplicationSummary` is unchanged. New code `advanced_locked` (409). Migration `0033-simplify-eve`: `candidate_view_setting` (forced RLS), seeded Operator on and active invitees off with the note due. |
| v1.27.0 r1 | 2026-11-02 | (EPIC-0010) CT-01 docs only. See that handoff. |
| v1.27.0 | 2026-11-02 | (EPIC-0010) Pasted job descriptions. See that handoff. |
| v1.26.0 | 2026-11-01 | ATS scoring (PR #71). |

## Gherkin scenario coverage

Responsibility owners: **BE** = Backend implementation [5a]; **FE** = Frontend [5b]; **QA** = QA test authoring [5e] and gate [6a] (e2e, regression, audits); **SEC** = Security [5d]/[7]. "existing" means behaviour this epic does not change, and the owner proves it still holds. The test path and observed result are `pending` for every row (contract task). No backend scenario is without an endpoint or handler.

### navigation.feature (NAV, 15)

| ID | AC | Scenario | Owner | Endpoint or responsibility | Test | Result |
|---|---|---|---|---|---|---|
| NAV:21 | AC-3.2 | Advanced off: six items in order | FE | `nav-groups` from `GET /v1/me.advancedEnabled` (C2) | pending | pending |
| NAV:30 | AC-3.2a | Advanced on: six items plus the group | FE | as above | pending | pending |
| NAV:39 | AC-3.2a | Each group item opens its page | FE | routes | pending | pending |
| NAV:52 | AC-3.2a | Pause and cost shows cost and pause | FE | `/pause-and-cost` reads the existing `GET /v1/submission/status` and spend | pending | pending |
| NAV:59 | AC-5.7 | Each default item opens its page | FE | routes | pending | pending |
| NAV:74 | AC-6.8 | Documents, Job Sources, Stack posts and others leave the nav | FE | `nav-groups` | pending | pending |
| NAV:86 | OQ-8 | Data and privacy from account menu and Settings | FE | links | pending | pending |
| NAV:95 | AC-3.7 | Needs you with Advanced off | FE | existing `GET /v1/submissions/summary` (409 reads as zero) | pending | pending |
| NAV:111 | AC-3.7 | Needs you counts all kinds | FE | as above | pending | pending |
| NAV:119 | AC-3.7 | No Needs you when nothing needs the user | FE | as above | pending | pending |
| NAV:126 | AC-3.7 | Needs you disappears after resolving | FE, BE existing | existing `mark-confirmed`; FE invalidates the summary | pending | pending |
| NAV:136 | AC-3.8 | No hidden item before the flag is read | FE | `RequireSession` waits for `/v1/me` | pending | pending |
| NAV:144 | AC-3.8 | Advanced-on user, no flash | FE | as above | pending | pending |
| NAV:152 | AC-3.8 | `/v1/me` read fails: safe view plus Needs you | FE | safe viewer on non-401 errors | pending | pending |
| NAV:165 | AC-3.8 | Signed out: sign-in, no nav | FE | existing session redirect | pending | pending |

### paste-front-door.feature (FD, 19)

| ID | AC | Scenario | Owner | Endpoint or responsibility | Test | Result |
|---|---|---|---|---|---|---|
| FD:16 | AC-1.1 | Paste control leads Home | FE | layout | pending | pending |
| FD:22 | AC-1.2 | Result shows word, Match, prepare | FE | existing `POST /v1/job-postings/links`, `GET /v1/job-postings/{id}` | pending | pending |
| FD:30 | AC-1.2 | Prepare uses existing request | FE, BE existing | `POST /v1/applications` unchanged | pending | pending |
| FD:37 | AC-1.2 | Checking, no percentage | FE | `postingWord` | pending | pending |
| FD:43 | AC-1.2 | Couldn't check plus Check again | FE | existing re-check route | pending | pending |
| FD:49 | AC-1.3 | Not a match: plain reason, one confirm | FE, BE existing | `POST /v1/applications` with `acknowledgement` (v1.24.0) | pending | pending |
| FD:59 | AC-1.3 | Non-overridable exclusions: no prepare | FE | existing `applyAnyway` null | pending | pending |
| FD:72 | AC-1.4 | At most 5 recent applications | FE | `GET /v1/applications` (first 5) | pending | pending |
| FD:79 | AC-1.4 | Empty recent list | FE | copy | pending | pending |
| FD:85 | AC-1.4 | Improve list shows until dismissed | FE, BE | `GET /v1/me.improveListDismissed` (C2) | pending | pending |
| FD:91 | AC-1.5 | Advanced off hides automation cards | FE | `advancedEnabled` | pending | pending |
| FD:104 | AC-1.5 | Advanced on shows them | FE | as above | pending | pending |
| FD:110 | AC-1.6 | Pause banner whatever the switch | FE | existing `use-automation-banner` | pending | pending |
| FD:125 | AC-1.6 | Banner link turns Advanced on | FE, BE | `PUT /v1/me/advanced {enabled:true}` (C2) | pending | pending |
| FD:132 | AC-1.6 | No pause, no banner | FE | as FD:110 | pending | pending |
| FD:137 | AC-1.6a | Non-Operator waits with reason | FE, BE existing | paste `waitingReason: checks_not_enabled` (v1.27.0) | pending | pending |
| FD:147 | AC-1.6a | Prepare refused: no failing control | FE | `pastedPrepareOffered` / posting status | pending | pending |
| FD:154 | AC-1.7 | No consent or profile: one link | FE | existing career-profile and AI-approval reads | pending | pending |
| FD:166 | AC-1.1 | Signed out to sign-in | FE | existing | pending | pending |

### onboarding.feature (ONB, 22)

| ID | AC | Scenario | Owner | Endpoint or responsibility | Test | Result |
|---|---|---|---|---|---|---|
| ONB:12 | AC-2.1 | First sign-in lands on Upload | FE | `/dashboard` → `/welcome` | pending | pending |
| ONB:19 | AC-2.1 | Drafted facts on the same screen | FE | existing career-profile routes | pending | pending |
| ONB:24 | AC-2.2 | Operator consent line | FE, BE existing | `POST /v1/ai-provider/approval` (`@OperatorOnly`, unchanged) | pending | pending |
| ONB:33 | AC-2.2 | No AI call before approval | BE existing, QA | existing model-gateway check | pending | pending |
| ONB:40 | AC-2.2a | Non-Operator truthful line | FE | `GET /v1/me.isOperator` | pending | pending |
| ONB:46 | AC-2.2a | Non-Operator never meets a 403 control | FE | as above | pending | pending |
| ONB:52 | AC-2.3 | Use this profile | FE, BE existing | existing approval endpoint | pending | pending |
| ONB:60 | AC-2.3 | Never implicit | FE | | pending | pending |
| ONB:67 | AC-2.3 | Drafting fails | FE, BE existing | existing `resume_unreadable` | pending | pending |
| ONB:73 | AC-2.1 | Upload validation | FE, BE existing | existing upload refusals | pending | pending |
| ONB:84 | AC-2.4 | Improve list replaces the checklist | FE | | pending | pending |
| ONB:96 | AC-2.4 | Preferences item says defaults apply | FE | | pending | pending |
| ONB:101 | AC-2.4 | Each item links to its screen | FE | | pending | pending |
| ONB:114 | AC-2.5 | Done / Not done from `setup-items.ts` | FE | | pending | pending |
| ONB:133 | AC-2.5 | Dismiss and stay dismissed | BE, FE | `POST /v1/me/notes/improve_results/dismiss` (C2) | pending | pending |
| ONB:139 | AC-2.5 | Dismissal flagged as a contract change | BE | this contract, C2 (additive) | pending | pending |
| ONB:144 | AC-2.5 | All done still dismissible | FE | | pending | pending |
| ONB:150 | AC-2.6 | Advanced on: checklist returns | FE | | pending | pending |
| ONB:157 | AC-2.6 | Advanced off removes it | FE | | pending | pending |
| ONB:163 | AC-2.7 | Profile in use lands on Home | FE | | pending | pending |
| ONB:169 | AC-2.7 | Direct `/welcome` redirects | FE | | pending | pending |
| ONB:175 | AC-2.1 | No invite, no sign-in | BE existing, QA | existing `sign-in-decision` | pending | pending |

### advanced-switch.feature (ADV, 22)

| ID | AC | Scenario | Owner | Endpoint or responsibility | Test | Result |
|---|---|---|---|---|---|---|
| ADV:16 | AC-3.1 | Settings section, one switch | FE | `features/toggle-advanced` | pending | pending |
| ADV:23 | AC-3.1 | Off for a new account | BE, FE | no row → `advancedEnabled: false` | pending | pending |
| ADV:29 | AC-3.2 | Controls leave nav, Home, Settings | FE | | pending | pending |
| ADV:47 | AC-3.3 | Discovery never hidden | FE | | pending | pending |
| ADV:60 | AC-3.4 | Turning on shows all | BE, FE | `PUT /v1/me/advanced` | pending | pending |
| ADV:66 | AC-3.4 | Turning off hides again | BE, FE | as above | pending | pending |
| ADV:72 | AC-3.4 | Visibility only | BE, QA | route writes only `candidate_view_setting`; integration test compares `activation_state`, controls, queue and Applications before and after | pending | pending |
| ADV:78 | AC-3.5 | Locked while automatic is on | BE, FE | `advancedLocked` | pending | pending |
| ADV:85 | AC-3.5 | Unlocks when automatic is off | BE, FE | as above | pending | pending |
| ADV:92 | AC-3.5 | Turn on, enable automatic, stays locked | BE, FE | `PUT /v1/submission/automatic` sets Advanced (D4). A non-Operator gets 409 on that route today, so BE proves it at integration level by seeding `automatic_enabled` for a non-Operator, and e2e uses the Operator. | pending | pending |
| ADV:97 | AC-3.9 | Server refuses off while automatic is on | BE | `409 advanced_locked`, flag unchanged | pending | pending |
| ADV:104 | AC-3.9 | Server accepts off when automatic is off | BE | 200, `advancedEnabled: false` | pending | pending |
| ADV:110 | AC-3.9 | True while automatic is on is idempotent | BE | 200 | pending | pending |
| ADV:116 | AC-3.6 | Hidden route loads with note | FE | `advanced-route-note` | pending | pending |
| ADV:132 | AC-3.6 | Turn on Advanced from a hidden route | FE, BE | `PUT /v1/me/advanced` | pending | pending |
| ADV:139 | AC-3.6 | Email link to Blocked with Advanced off | FE | | pending | pending |
| ADV:145 | AC-3.8 | Stored per user, every device | BE | server row | pending | pending |
| ADV:151 | AC-3.8 | Only the session Candidate | BE, SEC | no Candidate parameter; extra body keys → 400; RLS on `candidate_view_setting`; other Candidate's row unchanged | pending | pending |
| ADV:157 | AC-3.8 | Signed out → 401 | BE, SEC | global session guard | pending | pending |
| ADV:162 | AC-3.8 | Save fails: switch reverts | FE | | pending | pending |
| ADV:169 | AC-3.7 | Needs you on Home with Advanced off | FE | existing summary | pending | pending |
| ADV:183 | AC-7.4 | Automation unchanged with Advanced on | QA | existing automation suites | pending | pending |

### status-words.feature (ST, 26)

| ID | AC | Scenario | Owner | Endpoint or responsibility | Test | Result |
|---|---|---|---|---|---|---|
| ST:14 | AC-4.1 | Each posting state, one word | FE | `postingWord` | pending | pending |
| ST:37 | AC-4.1 | Waiting reason line | FE | | pending | pending |
| ST:42 | AC-4.1 | Only five posting words | FE, QA | audit | pending | pending |
| ST:47 | AC-4.1 | Couldn't check plus Check again | FE | | pending | pending |
| ST:52 | AC-4.1 | Reason line in new terms | FE | | pending | pending |
| ST:58 | AC-4.1 | No Manual Application badge | FE | | pending | pending |
| ST:64 | AC-4.1 | Rule labels unchanged | FE | | pending | pending |
| ST:71 | AC-4.2 | Each Application, one column word | FE, BE | `boardColumn` over the C4 fields | pending | pending |
| ST:100 | AC-4.2 | Sub-states in the reason line | FE | | pending | pending |
| ST:111 | AC-4.2 | Flags are lines | FE | | pending | pending |
| ST:123 | AC-4.2 | Override line hidden with Advanced off | FE | | pending | pending |
| ST:128 | AC-4.2 | Employer asked for something stays | BE, FE | C4 `requestForAction`, `latestOutcome` excludes `request_for_action` | pending | pending |
| ST:133 | AC-4.2 | Newest Outcome decides | BE, FE | C4 ordering `(created_at, id)` | pending | pending |
| ST:138 | AC-4.3 | No Sending or Needs you with Advanced off | FE | | pending | pending |
| ST:153 | AC-4.4 | No API rename | QA, BE | contract diff against main | pending | pending |
| ST:158 | AC-4.4 | Only enum change is `offer` | BE, QA | C1 | pending | pending |
| ST:165 | AC-4.5 | Tabs renamed | FE | | pending | pending |
| ST:170 | AC-4.5 | Not a match: skipped and excluded | FE | existing `tab=skipped` and `tab=excluded_family` | pending | pending |
| ST:176 | AC-4.5 | Hidden-count line stays | FE | existing `hiddenCounts` | pending | pending |
| ST:182 | AC-4.5 | Paging across the merged tab | FE, QA | one cursor per section | pending | pending |
| ST:188 | AC-4.5 | Existing queries reused or flagged | BE | this contract: existing queries, no API-C | pending | pending |
| ST:193 | AC-4.5 | Empty Not a match | FE | | pending | pending |
| ST:201 | AC-4.6 | Daily summary uses new words | BE | notification daily-summary copy only; no contract shape change | pending | pending |
| ST:208 | AC-4.6 | Other emails unchanged | BE, QA | regression | pending | pending |
| ST:213 | AC-4.7 | Copy audit lists every status string | QA, FE | audit script | pending | pending |
| ST:219 | AC-4.7 | Word counts meet metrics | QA | | pending | pending |

### find-jobs.feature (FJ, 20)

| ID | AC | Scenario | Owner | Endpoint or responsibility | Test | Result |
|---|---|---|---|---|---|---|
| FJ:12 | AC-5.1 | Sections in order | FE | | pending | pending |
| FJ:18 | AC-5.1 | Hiring and practitioner links | FE | existing search links | pending | pending |
| FJ:23 | AC-5.2 | Set up alerts content and order | FE | | pending | pending |
| FJ:30 | AC-5.2 | Plain wording | FE | | pending | pending |
| FJ:35 | AC-5.2a | Non-Operator: no Job Sources sub-section | FE | `GET /v1/me.isOperator` | pending | pending |
| FJ:40 | AC-5.2a | Non-Operator Job Sources writes → 403 | BE existing, QA, SEC | existing `@OperatorOnly` | pending | pending |
| FJ:51 | AC-5.2a | Operator writes still work | FE, BE existing | existing routes | pending | pending |
| FJ:56 | AC-5.3 | Stack posts stay available | FE | | pending | pending |
| FJ:61 | AC-5.4 | Permitted-use step first | FE, BE existing | existing gate | pending | pending |
| FJ:68 | AC-5.4 | Add feed without permitted use refused | BE existing, QA | | pending | pending |
| FJ:74 | AC-5.4 | After confirming, add a feed | BE existing, FE | | pending | pending |
| FJ:80 | AC-5.5 | Employer list gates 08:00 discovery | BE existing, QA | worker unchanged | pending | pending |
| FJ:86 | AC-5.5 | Paste works without approval | BE existing, QA | | pending | pending |
| FJ:92 | AC-5.5 | No Job Sources table, route or job deleted | QA | schema and route diff | pending | pending |
| FJ:97 | AC-5.6 | `/stack-posts` and `/sources` redirect | FE | | pending | pending |
| FJ:108 | AC-5.6 | Non-Operator `/sources` | FE | | pending | pending |
| FJ:114 | AC-5.7 | Jobs stays its own item | FE | | pending | pending |
| FJ:119 | AC-5.1 | Hiring posts empty state | FE | | pending | pending |
| FJ:125 | AC-5.1 | Section failure isolated | FE | | pending | pending |
| FJ:132 | AC-5.1 | Signed out to sign-in | FE | | pending | pending |

### applications-board.feature (BRD, 28)

| ID | AC | Scenario | Owner | Endpoint or responsibility | Test | Result |
|---|---|---|---|---|---|---|
| BRD:16 | AC-6.1 | Five columns | FE | | pending | pending |
| BRD:21 | AC-6.1 | List view and delete toolbar | FE | existing `delete-details` | pending | pending |
| BRD:26 | AC-6.1 | Sending and Needs you columns | FE, BE | C4 `submissionState`, `sampleState` | pending | pending |
| BRD:40 | AC-6.1 | Needs you with Advanced off | FE, BE | C4 | pending | pending |
| BRD:46 | AC-6.1 | Empty board | FE | | pending | pending |
| BRD:52 | AC-6.2 | Placement from existing data | BE, FE | C4 fields and ordering; FE `boardColumn` | pending | pending |
| BRD:75 | AC-6.3 | I applied after confirm | FE, BE | C3 Draft path | pending | pending |
| BRD:84 | AC-6.3 | Cancel sends nothing | FE | | pending | pending |
| BRD:91 | AC-6.3 | Draft accepted, 200, manual, not counted | BE | C3 step 6 | pending | pending |
| BRD:99 | AC-6.3 | Blocked path unchanged | BE, SEC | C3 step 5 (Operator 200; non-Operator 409 `feature_not_yet_available`) | pending | pending |
| BRD:105 | AC-6.3 | Queued or in flight refused | BE | C3 step 7, 409 `application_state_conflict` | pending | pending |
| BRD:118 | AC-6.3 | Twice: no double record | BE | C3 step 4 | pending | pending |
| BRD:124 | AC-6.3 | Another user's Application → 404 | BE, SEC | C3 step 3 | pending | pending |
| BRD:130 | AC-6.4 | Applied → Interview, Offer, Closed | FE, BE | `POST …/outcomes` (C1) | pending | pending |
| BRD:143 | API-C1 | Outcome endpoints accept `offer` | BE | `201 Outcome` (the Gherkin "200" means success); no export exists and the daily summary renders no Outcomes | pending | pending |
| BRD:149 | API-C1 | Unknown type → 400 | BE | strict enum | pending | pending |
| BRD:154 | AC-6.5 | Moving back edits the placing Outcome | FE, BE existing | `PATCH /v1/outcomes/{id}` to `confirmation`; no delete endpoint (see Blockers) | pending | pending |
| BRD:161 | AC-6.5 | Offer back to Interview edits | FE | `PATCH` to `interview_invitation` | pending | pending |
| BRD:167 | AC-6.5 | No Applied → Draft | FE | | pending | pending |
| BRD:174 | AC-6.6 | Keyboard Move to | FE | | pending | pending |
| BRD:180 | AC-6.6 | Drag optional | FE | | pending | pending |
| BRD:184 | AC-6.7 | No moves into or out of Sending or Needs you | FE | | pending | pending |
| BRD:196 | AC-6.7 | Links to Blocked or Uncertain | FE | | pending | pending |
| BRD:201 | AC-6.8 | Card → detail → documents | FE | | pending | pending |
| BRD:207 | AC-6.8 | `/documents` resolves | FE | | pending | pending |
| BRD:212 | AC-6.3 | Failed move rolls back | FE | | pending | pending |
| BRD:218 | AC-6.2 | Stale card refreshes before moving | FE | refetch, then `moveAction`; no server precondition | pending | pending |
| BRD:225 | AC-6.1 | Signed out to sign-in | FE | | pending | pending |

### upgrade-and-compat.feature (UPG, 19)

| ID | AC | Scenario | Owner | Endpoint or responsibility | Test | Result |
|---|---|---|---|---|---|---|
| UPG:11 | AC-7.1 | Upgrade changes no stored data | BE, QA | migration 0033; row checksums of every other table | pending | pending |
| UPG:18 | AC-7.2 | Operator on at upgrade | BE | 0033 step 2 | pending | pending |
| UPG:24 | AC-7.2 | Off for every other account | BE | 0033 step 2 (invitee with no profile also gets a row, off) | pending | pending |
| UPG:36 | AC-7.2 | No detection logic | BE | 0033 step 2 | pending | pending |
| UPG:42 | AC-7.2 | New account after upgrade off | BE | no row → defaults | pending | pending |
| UPG:47 | AC-7.2 | Rerun keeps a user's flag | BE | `on conflict do nothing`; schema marker runs it once | pending | pending |
| UPG:53 | AC-7.2a | Non-Operator automation → 409 | BE existing, QA | existing guards | pending | pending |
| UPG:59 | AC-7.2a | Non-Operator Needs you | FE | | pending | pending |
| UPG:65 | AC-7.2a | Non-Operator locked while automatic is on | BE, FE | `advancedLocked`; integration test seeds `automatic_enabled` (route is Operator-only today) | pending | pending |
| UPG:70 | AC-7.3 | Simpler note once | BE, FE | `simplerNoteDue` seeded true | pending | pending |
| UPG:76 | AC-7.3 | Dismiss stays dismissed | BE, FE | `POST /v1/me/notes/simpler_now/dismiss` | pending | pending |
| UPG:81 | AC-7.3 | No note for Advanced-on or new accounts | BE, FE | seed and defaults; FE rule `simplerNoteDue && !advancedEnabled` | pending | pending |
| UPG:92 | AC-7.4 | Automatic submission values unchanged | BE, QA | 0033 writes no existing row | pending | pending |
| UPG:99 | AC-7.4 | Existing automation suites pass unedited | QA | | pending | pending |
| UPG:116 | AC-7.4 | Advanced can't be turned off; sends continue | BE, QA | `409 advanced_locked`; regression | pending | pending |
| UPG:122 | AC-7.5 | Every route resolves | FE, QA | | pending | pending |
| UPG:145 | AC-7.5 | Email links work | FE, QA | | pending | pending |
| UPG:157 | AC-7.5 | Unknown route not found | FE | | pending | pending |
| UPG:162 | AC-7.5 | Signed-out email link returns after sign-in | FE | existing return path | pending | pending |

### self-explaining-screens.feature (EXP, 8)

| ID | AC | Scenario | Owner | Endpoint or responsibility | Test | Result |
|---|---|---|---|---|---|---|
| EXP:11 | AC-8.1 | One-sentence description per screen | FE | copy deck | pending | pending |
| EXP:28 | AC-8.1 | Exactly one sentence | QA | copy audit | pending | pending |
| EXP:33 | AC-8.2 | Empty states | FE | | pending | pending |
| EXP:48 | AC-8.3 | Domain term explained nearby | FE, QA | | pending | pending |
| EXP:62 | AC-8.3 | Exceptions listed | QA | Copywriter audit | pending | pending |
| EXP:66 | AC-8.3 | Vocabulary and nav names only | QA | | pending | pending |
| EXP:72 | AC-8.4 | No automation concept on the default path | FE, QA | | pending | pending |
| EXP:84 | AC-8.4 | Pause banner explains itself | FE | | pending | pending |

Security focus (SEC): the C3 guard split (BRD:99, BRD:124), RLS and grants on `candidate_view_setting` (ADV:151), that `GET /v1/me` reads only the caller's rows (ADV:151, ADV:157), the D4 invariant under concurrency (`PUT /v1/me/advanced` against `PUT /v1/submission/automatic`), and that the existing Job Sources write guards still hold (FJ:40).

## Blockers

None stop Frontend, Backend, DevOps, Security or QA from starting. Two Gherkin wording corrections go through the Revision loop:

- `BLOCKER[gherkin]`: BRD:154. The Then step says "the placing Outcome is deleted through the existing endpoint". No Outcome delete endpoint exists, and the architecture (D8) and this contract move cards back by editing (`PATCH /v1/outcomes/{id}` to `confirmation`). Proposed wording: "the placing Outcome is edited to confirmation through the existing endpoint". The scenario name already says "edits or deletes". QA asserts the edit until the wording is corrected.
- `BLOCKER[gherkin]` (precision, low): BRD:143 says "response is 200", but `POST …/outcomes` answers 201, unchanged. It also names "the export", which does not exist in this release. ADV:92 and UPG:65 have the non-Operator "bisi" enable automatic submission, which returns `409 feature_not_yet_available` today. Backend proves these at integration level with seeded state, and e2e uses the Operator.

Notes for the Designer and Frontend (not blockers): the Undo toast for "Improve your results" is a deferred write, because no un-dismiss route exists. Outcome-move Undo is a `PATCH` back. "I applied" is offered only when `submissionState`, `sampleState` and `detailsDeletedAt` are all null.

## TL;DR for downstream agents

Contract v1.28.0 for EPIC-0011 makes four additive changes and renames nothing.

- **C1:** `offer` joins `outcomeTypeSchema`, and migration 0033 widens the DB check. `POST /v1/applications/{id}/outcomes` stays `201` and `PATCH /v1/outcomes/{id}` stays `200`. No delete endpoint exists, so backward board moves edit the placing Outcome.
- **C2:**
  - `GET /v1/me` gains required `advancedEnabled`, `advancedLocked` (equal to `automatic_enabled`), `simplerNoteDue` and `improveListDismissed`.
  - New `PUT /v1/me/advanced {enabled}` returns `MeResponse`, or `409 advanced_locked` when turning off while automatic is on.
  - New idempotent `POST /v1/me/notes/{simpler_now|improve_results}/dismiss`.
  - `PUT /v1/submission/automatic {enabled:true}` also sets Advanced on in the same transaction, with lock order `activation_state` then `candidate_view_setting`.
- **C3:** `manual-complete` loses its route guard. The Draft path (no submission state, no sample, details present) is open to every Candidate and never counts toward the cap. The blocked path still needs the `submission` capability (`409 feature_not_yet_available` otherwise). Another Candidate's Application is 404 for every caller.
- **C4:** only `GET /v1/applications` rows gain `submissionState`, `submissionKind`, `sampleState`, `latestOutcome` (newest non-`request_for_action`) and `requestForAction`. `ApplicationSummary` is unchanged. This scope is a deliberate narrowing of the architecture wording.
- **Migration 0033:** adds `candidate_view_setting` (forced RLS, cascade). It seeds the Operator on, and active invitees off with the note due. It writes no other existing row.
- **Gherkin:** two wording BLOCKER[gherkin] items (BRD:154 delete vs edit; BRD:143, ADV:92, UPG:65 precision) block no task.
