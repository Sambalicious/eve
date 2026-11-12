# EPIC-0014 Outreach messages: API contract handoff

Task: `contract`. Author: Backend Engineer, contract mode. Contract version: **v1.31.0** (the next free minor after v1.30.0, EPIC-0009; renumber at merge if another epic publishes v1.31.0 first, per D19). This document is self-contained and is passed unchanged to Backend implementation, Frontend, DevOps, Security and QA test authoring.

Inputs, read in full: `.agents/backend-engineer.md`, `AGENTS.md` (handoff rules, revision loop, cost reporting policy), `prd.r1.md`, `architecture.r1.md` (binding), `design-spec.r1.md`, `copy-deck.md`, `CURRENT.md` (orchestrator decisions), every `.feature` file in `gherkin/`, `packages/contracts/src/{errors,documents,controls,session,index}.ts`, the EPIC-0001 `api-contract.md` (base URL, auth, error format), `apps/api/src/http/api-exception.ts`, `apps/api/src/documents/document-generation.ts` (`CONTROL_CHARACTERS`) and `apps/web/src/shared/testing/` (MSW conventions). No product code, migration or contract package file was changed.

Source of truth for types once implemented: `packages/contracts/src/outreach.ts` (`@eve/contracts`). Import schemas, constants and helpers from the package. Never retype them.

---

## 1. Base URL

| Environment | Base URL |
|---|---|
| Production | `https://<PUBLIC_ORIGIN>/v1`. One origin serves the dashboard and the API (ADR 0004, ADR 0007) |
| Local, Docker Compose | `http://localhost:${API_HOST_PORT}/v1` (default port 3000) |
| Local, Vite dev server | `/v1` on the Vite origin, through the existing dev proxy to the api process |

All three routes are new, private dashboard routes. Public routes changed: **no**.

## 2. Authentication, authorisation and CSRF

| Rule | Value |
|---|---|
| Mechanism | Existing server-side session: cookie `__Host-ja_session` (`HttpOnly; Secure; SameSite=Lax; Path=/`). No token refresh; activity extends the 14-day idle window |
| Who may call | Any signed-in Candidate, on that Candidate's own Applications only. The request runs under the Candidate's `TenantDatabase` binding (ADR 0009) and forced RLS on `outreach_message` and `application` |
| Feature guard | None. The routes are not behind `ConvertedFeatureGuard`, so `feature_not_yet_available` is never returned |
| No session | `401 unauthenticated`. Unknown or expired session: `401 session_expired` (clears the cookie). Nothing is read or written |
| CSRF | `POST …/write` and `PUT …/reader-name` must send header `x-csrf-token` (`CSRF_HEADER`) equal to `csrfToken` from `GET /v1/session`. Missing or wrong: `403 csrf_invalid`, checked after the session. `GET` needs no token |
| Caching | Every response, success or error, sends `cache-control: no-store` |

### The 404 rule

Every outreach route answers **`404 not_found`** with the standard body, byte for byte the same as for an Application id that does not exist, when any of these holds:

| Case | Why it is 404 |
|---|---|
| `:id` is not a well-formed uuid | Existing uuid rule |
| `:kind` is not `referral-request`, `introduction` or `application-note` (exact, lower case, kebab) | Unknown path segment |
| No Application with that id exists | Missing |
| The Application belongs to another Candidate | RLS hides it (AC 12.4). No text, name, cause, sentence or hint of existence is returned |
| The Application's details are deleted (`details_deleted_at` set, by hand or by expiry) | AC 12.1 and the orchestrator decision (architecture open decision 4). This differs on purpose from `POST …/documents/generate`, which answers 409 |

```json
{ "error": { "code": "not_found", "message": "Not found." } }
```

No outreach route ever answers 409. A request that arrives while the details are being deleted waits on the Application row lock (the route takes `FOR SHARE`, deletion takes `FOR UPDATE`) and then answers either normally (deletion had not committed) or 404 (it had).

### Order of checks (first failure wins)

| # | Check | Failure |
|---|---|---|
| 1 | Session | 401 `unauthenticated` or `session_expired` |
| 2 | CSRF (POST, PUT only) | 403 `csrf_invalid` |
| 3 | Path: uuid shape, known `:kind` slug | 404 `not_found` |
| 4 | Body: content type, size, JSON, schema (PUT only) | 415 `unsupported_media_type`, 413 `payload_too_large`, 400 `bad_request` |
| 5 | Reader name validator (PUT only) | 422 `outreach_reader_name_invalid` |
| 6 | Application live and owned (read under `FOR SHARE`) | 404 `not_found` |
| 7 | Handler | 200, 202 or 500 `internal_error` |

Step 5 before step 6 leaks nothing: the validator reads no data.

## 3. Common response envelope and error format

No envelope. Success bodies are the bare objects defined below. Errors use the existing strict envelope `apiErrorResponseSchema`; outreach errors never carry `reason`, `fields`, `fieldErrors`, `feature`, `currentVersion` or `timeZoneLockedUntil`, and never echo a submitted value.

| `code` | HTTP | `message` (exact) | Outreach routes |
|---|---|---|---|
| `unauthenticated` | 401 | `Sign in to continue.` | all |
| `session_expired` | 401 | `Your session ended. Sign in with Google again to continue where you left off.` | all |
| `csrf_invalid` | 403 | `The request is missing a valid CSRF token.` | POST, PUT |
| `not_found` | 404 | `Not found.` | all |
| `bad_request` | 400 | `The request is not valid.` | PUT |
| `unsupported_media_type` | 415 | `The request body type is not supported.` | PUT |
| `payload_too_large` | 413 | `The request body is too large.` | PUT (and POST, if a body over 1 MiB is sent) |
| **`outreach_reader_name_invalid`** (new, v1.31.0) | **422** | `Use letters, spaces, hyphens, apostrophes and full stops, up to 40 characters.` | PUT |
| `internal_error` | 500 | `Something went wrong.` | all |

The new message is `C-OM-37` from `copy-deck.md`, byte for byte, exported as `OUTREACH_ERROR_MESSAGES.outreach_reader_name_invalid`.

```json
{ "error": { "code": "outreach_reader_name_invalid", "message": "Use letters, spaces, hyphens, apostrophes and full stops, up to 40 characters." } }
```

---

## 4. Endpoints

`:id` is the Application uuid. `:kind` is the kebab path slug. JSON `kind` values are snake case.

| Path slug | JSON `kind` | Copy label |
|---|---|---|
| `referral-request` | `referral_request` | Referral request |
| `introduction` | `introduction` | Introduction |
| `application-note` | `application_note` | Application note |

### 4.1 `GET /v1/applications/:id/outreach`

| Item | Value |
|---|---|
| Purpose | Read the three Outreach items for one Application and the Candidate's current approved Career Profile version. The only read of texts, names, causes and first failed sentences |
| Auth | Session. No CSRF |
| Request | No query, no body |
| Success | `200 OutreachResponse` (section 5.3). Always exactly three items, in the fixed order `referral_request`, `introduction`, `application_note`. An Application with no outreach rows returns three Not written items (synthesised, nothing is inserted) |
| Errors | `401 unauthenticated`, `401 session_expired`, `404 not_found`, `500 internal_error` |
| Side effects | None. No model call, no spend, no write, no log line with content (AC 10.6) |
| Idempotency | Safe and idempotent |
| Cost | One indexed read of at most 3 rows plus one read of the approved version |

`approvedProfileVersion` is read on every call from the single approved `career_profile_version` row; `null` when none is approved. It is not read in the same transaction as the items; a version approved between the two reads shows on the next poll.

**Stale running rows.** A row stored as `running` whose `run_started_at` is more than 10 minutes old is reported as `status: "idle"`, `lastFailure: "interrupted"`, `firstFailedSentence: null`, with its text fields as stored. This is a read-time mapping only (no write). It matches the 10-minute rule the claim and the deletion busy check use (architecture D3, D10), so the page never polls forever after a failed boot recovery.

### 4.2 `POST /v1/applications/:id/outreach/:kind/write`

| Item | Value |
|---|---|
| Purpose | Start a Run (Write or Write again) for one Kind. The Run executes in the background in the api process |
| Auth | Session and `x-csrf-token` |
| Request | **No body.** Send no body and no `content-type`. The server reads no body; there is no field for a Reader name or any other input (decision G4) |
| Success | `202 OutreachItem` (section 5.2) with `status: "running"` |
| Errors | `401`, `403 csrf_invalid`, `404 not_found`, `413 payload_too_large` (only if a body over 1 MiB is sent), `500 internal_error` |
| Never returned | `409` of any kind, `422`, `ai_provider_not_approved`, `ai_provider_not_configured`, `contact_details_missing`, or any pause error. Approval, key, profile and pauses are decided inside the Run and reported through the item (section 6) |

**Claim.** One atomic statement on `(candidate, application, kind)`:

| Situation | Response | Effect |
|---|---|---|
| No row, or row `idle` | `202`, the item with `status: "running"`, `lastFailure: null`, `firstFailedSentence: null`, and the previous `text`, `profileVersion`, `writtenAt`, `readerName` unchanged | A Run starts. The earlier cause and first failed sentence are cleared in the claim itself (AC 7.4, 7.10) |
| Row `running`, started under 10 minutes ago (double click, second tab, another tab's Run) | `202`, the current item, `status: "running"` | **Nothing starts.** No model call, no reservation, no write (AC 7.6, `C-OM-38`) |
| Row `running`, started 10 minutes ago or more | `202`, as the first row | Takeover: a new Run starts; the stale Run's late finisher writes nothing |

**Idempotency.** Idempotent only while a Run for that Kind is in flight. Once it has ended, every further `POST` starts a **new paid Run**. No idempotency key is accepted.

**Retry behaviour.**
- Server: no automatic retry and no automatic regeneration. A Run makes one generation call and at most one meaning-check call (AC 2.10).
- Client: **never retry this request automatically.** On a network failure or a 5xx, show `C-OM-29` inline (not stored) and refetch `GET …/outreach`; that read shows whether a Run started. Retry only on an explicit Write again. A `404` means the details are gone: switch to the minimal record view.

**Polling (the 202 write).**
1. After the `202`, put the returned item into the cached `OutreachResponse`.
2. Poll `GET /v1/applications/:id/outreach` every **2,000 ms** while **any** item has `status: "running"`. Stop polling when none does. Other Kinds' results arrive in the same read (AC 7.7).
3. A failed poll keeps the last good data on screen and keeps polling; it never replaces a text or the writing line with an error (design spec, Load error row).
4. The Run's outcome is read from the first poll in which the item is `idle` (section 6.2).
5. A Run takes about 25 to 60 seconds. The server bounds it: 90 s for the write call, 60 s for the judge, and the 10-minute stale rule above.

### 4.3 `PUT /v1/applications/:id/outreach/:kind/reader-name`

| Item | Value |
|---|---|
| Purpose | Save or clear the Reader name for one Kind of one Application |
| Auth | Session and `x-csrf-token` |
| Request | `content-type: application/json`, body `ReaderNameRequest` (section 5.4) |
| Success | `200 OutreachItem` with `readerName` as saved and `text` recomposed with the new greeting |
| Errors | `400 bad_request`, `401`, `403 csrf_invalid`, `404 not_found`, `413 payload_too_large`, `415 unsupported_media_type`, `422 outreach_reader_name_invalid`, `500 internal_error` |
| Allowed when | Always: during the global pause, the cost pause, and a Run in flight for the same Kind (AC 5.5). The response then has `status: "running"` |
| Side effects | Upsert of `reader_name` (creates the row if none). Never writes text, run or cause columns. No model call, no spend, no log line (AC 5.4, 5.8, 10.6). If the stored first failed sentence contains the new name (case-folded, whole-word comparison under the row lock, architecture D13), the sentence is set to `null` in the same write; `lastFailure` stays `"blocked"` |
| Idempotency | Idempotent. The same body twice gives the same state and the same response |
| Retry | Safe to retry, but the client does not retry automatically. On a network failure or 5xx show `C-OM-48`; on 422 show `C-OM-37` beside the field |

**400 cases:** malformed JSON; a body that is not an object; `readerName` missing; an unknown extra key; `readerName` not a string or null; a string over 500 UTF-16 units (the raw input cap). **422 cases:** everything the validator refuses (section 7.1). The web runs `validateReaderName` before sending and never sends a value it refused, so the Candidate sees `C-OM-37` for an over-long paste, never a 400.

**Write with an unsaved name (decision G4).** Two requests, in order: `PUT …/reader-name`, await `200`, then `POST …/write`. If the field equals the saved name, send only the `POST`. A local refusal or a `422` sends no `POST`. A failed `PUT` (network, 5xx) shows `C-OM-48` and sends no `POST`.

---

## 5. Schemas

All objects are `.strict()`: an unknown key is rejected on both sides.

### 5.1 Constants

| Export | Value |
|---|---|
| `OUTREACH_KINDS` | `["referral_request", "introduction", "application_note"] as const` (fixed order) |
| `OUTREACH_KIND_SLUGS` | `{ referral_request: "referral-request", introduction: "introduction", application_note: "application-note" }` |
| `OUTREACH_BUDGETS` | `{ referral_request: { total: 600, body: 550 }, introduction: { total: 800, body: 750 }, application_note: { total: 500, body: 450 } }` (code points) |
| `OUTREACH_GREETING_RESERVE` | `50` |
| `READER_NAME_MAX` | `40` (code points) |
| `READER_NAME_RAW_MAX` | `500` (UTF-16 units, request bound only) |
| `OUTREACH_FIRST_FAILED_SENTENCE_MAX` | `400` (code points) |
| `OUTREACH_FAILURE_CAUSES` | `["not_approved", "not_configured", "no_career_profile", "provider_error", "timed_out", "invalid_output", "blocked", "over_budget", "interrupted", "unexpected"] as const` (typing and narrowing only, never the wire type) |
| `OUTREACH_CAUSE_PATTERN` | `/^[a-z][a-z_]{0,39}$/` |
| `OUTREACH_MAILTO_MAX` | `2000` (characters of the whole encoded `href`; web only) |

### 5.2 `OutreachItem`

```ts
export const outreachKindSchema = z.enum(OUTREACH_KINDS)
export const outreachRunStatusSchema = z.enum(["idle", "running"])

export const outreachItemSchema = z
  .object({
    kind: outreachKindSchema,
    status: outreachRunStatusSchema,
    readerName: z.string().min(1).max(READER_NAME_MAX * 2).nullable(),
    text: z.string().min(1).nullable(),
    profileVersion: z.int().positive().nullable(),
    writtenAt: z.iso.datetime({ offset: true }).nullable(),
    lastFailure: z.string().regex(OUTREACH_CAUSE_PATTERN).nullable(),
    firstFailedSentence: z.string().min(1).max(OUTREACH_FIRST_FAILED_SENTENCE_MAX * 2).nullable(),
  })
  .strict()
export type OutreachItem = z.infer<typeof outreachItemSchema>
```

| Field | Type | Closed or open | Meaning and guarantees |
|---|---|---|---|
| `kind` | enum | **Closed**: `referral_request`, `introduction`, `application_note` | Which Kind |
| `status` | enum | **Closed**: `idle`, `running` | The run status (`runStatus` in the design spec). `running` means a Run is in flight and under 10 minutes old. A pause is never a status |
| `readerName` | string or null | | As saved: trimmed, spaces collapsed, case untouched, not Unicode-normalised. 1 to 40 code points. `null` when none. The UTF-16 cap of 80 is a parse bound only |
| `text` | string or null | | The Ready text exactly as copied: greeting, `"\n\n"`, body; or the body alone for an Application note with no name. Plain text, `\n` line breaks only, never HTML or Markdown. `null` when no Ready text exists. Composed by the server with `composeOutreachText` on every response, so a name change shows at once. `outreachLength(text) <= OUTREACH_BUDGETS[kind].total`. No Zod max: the budget is in code points, checked by the database and `outreachLength` |
| `profileVersion` | int or null | | Approved Career Profile version the Ready text was written from. Non-null exactly when `text` is non-null |
| `writtenAt` | ISO datetime or null | | When the Ready text was stored. Non-null exactly when `text` is non-null |
| `lastFailure` | string or null | **Open string** on the wire (`^[a-z][a-z_]{0,39}$`). Today one of `OUTREACH_FAILURE_CAUSES` | Why the last Run ended without a new text. `null` when the last Run succeeded, was stopped by a pause, a Run is in flight, or no Run has ended. Persists until the next Run starts or succeeds. A client maps any value outside `OUTREACH_FAILURE_CAUSES` to `C-OM-29` (AC 11.3) |
| `firstFailedSentence` | string or null | | **Required key, nullable value, present on every item.** Non-null **only** when `lastFailure === "blocked"` and a sentence was stored. Verbatim model text trimmed of surrounding whitespace, 1 to 400 code points. It may hold `"`, `&`, `<`, `>`, an em dash, a `{role_phrase}` token, a URL-shaped or phone-shaped string, any script, and bidirectional characters. Never part of `text`. Never accepted by any route |

**Invariants the api guarantees** (database checks plus the response mapper; tested in the api, not refined in Zod, so an api bug cannot make the page fail to parse):

| # | Invariant |
|---|---|
| I1 | `text`, `profileVersion`, `writtenAt` are all null or all non-null |
| I2 | `status === "running"` implies `lastFailure === null` and `firstFailedSentence === null` |
| I3 | `firstFailedSentence !== null` implies `lastFailure === "blocked"` and `status === "idle"`. The mapper returns `null` for every other cause even if a row held a value |
| I4 | `lastFailure === "blocked"` with `firstFailedSentence === null` is valid: no sentence failed (a Referral request or Introduction whose reply held no Ask), the sentence was withheld for the Reader name, or no whole word fit the cap |
| I5 | A Run that drops sentences but still writes leaves no trace: `lastFailure` and `firstFailedSentence` are `null` (AC 2.11) |

**How the web must narrow `firstFailedSentence`.** Use the contract helper, never the raw field:

```ts
/** The quote to render, or null. Rules: AC 11.3 and CURRENT.md decision 8. */
export function quotableFailedSentence(item: OutreachItem): string | null
// Returns item.firstFailedSentence only when item.lastFailure === "blocked",
// the value is non-null, and it holds no unfilled "{...}" placeholder token
// (/\{[^{}\s]*\}/u). Otherwise null: show the cause line alone, with no label.
```

Render a non-null quote as a text node with `white-space: pre-wrap`, `dir="auto"`, `unicode-bidi: isolate` and `overflow-wrap: anywhere`, never as a link (architecture D4, D9).

### 5.3 `OutreachResponse` (GET)

```ts
export const outreachResponseSchema = z
  .object({
    items: z.array(outreachItemSchema).length(3),
    approvedProfileVersion: z.int().positive().nullable(),
  })
  .strict()
export type OutreachResponse = z.infer<typeof outreachResponseSchema>
```

The api always sends the fixed order. The web still selects items by `kind`, never by index. **Stale** (`C-OM-33`) is computed on the client: `item.profileVersion !== null && approvedProfileVersion !== null && approvedProfileVersion > item.profileVersion`; `{n}` is `item.profileVersion`, `{m}` is `approvedProfileVersion`. The design spec's `latestApprovedVersion` is this field.

### 5.4 `ReaderNameRequest` (PUT)

```ts
export const readerNameRequestSchema = z
  .object({ readerName: z.string().max(READER_NAME_RAW_MAX).nullable() })
  .strict()
export type ReaderNameRequest = z.infer<typeof readerNameRequestSchema>
```

`readerName: null`, `""`, or a string made only of spaces and tabs clears the name and returns `200`.

### 5.5 Example JSON

**GET, three kinds in three states** (Referral request Ready with a name, Introduction blocked with a quote and no earlier text, Application note Not written):

```json
{
  "items": [
    {
      "kind": "referral_request",
      "status": "idle",
      "readerName": "Amara Okafor",
      "text": "Hi Amara Okafor,\n\nI built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. Would you be open to referring me for the Senior Frontend Engineer role at Northwind Labs, with no pressure at all if the answer is no?",
      "profileVersion": 1,
      "writtenAt": "2026-11-01T09:14:03.000Z",
      "lastFailure": null,
      "firstFailedSentence": null
    },
    {
      "kind": "introduction",
      "status": "idle",
      "readerName": null,
      "text": null,
      "profileVersion": null,
      "writtenAt": null,
      "lastFailure": "blocked",
      "firstFailedSentence": "I led the Zorvex billing migration."
    },
    {
      "kind": "application_note",
      "status": "idle",
      "readerName": null,
      "text": null,
      "profileVersion": null,
      "writtenAt": null,
      "lastFailure": null,
      "firstFailedSentence": null
    }
  ],
  "approvedProfileVersion": 1
}
```

**Application note, Ready, blank name (no greeting line):**

```json
{
  "kind": "application_note",
  "status": "idle",
  "readerName": null,
  "text": "I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. I mentored 6 junior developers.",
  "profileVersion": 1,
  "writtenAt": "2026-11-09T15:02:41.000Z",
  "lastFailure": null,
  "firstFailedSentence": null
}
```

**Referral request, blocked with an earlier Ready text kept (Ready with notice and quote):**

```json
{
  "kind": "referral_request",
  "status": "idle",
  "readerName": "Amara Okafor",
  "text": "Hi Amara Okafor,\n\nI built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. Would you be open to referring me for the Senior Frontend Engineer role at Northwind Labs, with no pressure at all if the answer is no?",
  "profileVersion": 1,
  "writtenAt": "2026-11-01T09:14:03.000Z",
  "lastFailure": "blocked",
  "firstFailedSentence": "I built the merchant dashboard in Angular."
}
```

**Introduction, blocked with no sentence (no Ask in the reply):**

```json
{
  "kind": "introduction",
  "status": "idle",
  "readerName": null,
  "text": null,
  "profileVersion": null,
  "writtenAt": null,
  "lastFailure": "blocked",
  "firstFailedSentence": null
}
```

**POST 202, Run started over an earlier text (the earlier blocked cause and quote are cleared):**

```json
{
  "kind": "referral_request",
  "status": "running",
  "readerName": "Amara Okafor",
  "text": "Hi Amara Okafor,\n\nI built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. Would you be open to referring me for the Senior Frontend Engineer role at Northwind Labs, with no pressure at all if the answer is no?",
  "profileVersion": 1,
  "writtenAt": "2026-11-01T09:14:03.000Z",
  "lastFailure": null,
  "firstFailedSentence": null
}
```

**PUT 200, name cleared on an Introduction with a Ready text (greeting becomes `Hello,`):**

```json
{
  "kind": "introduction",
  "status": "idle",
  "readerName": null,
  "text": "Hello,\n\nI built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd. I cut the release cycle from 2 weeks to 3 days. Would you be open to a short conversation about the Senior Frontend Engineer role at Northwind Labs?",
  "profileVersion": 1,
  "writtenAt": "2026-11-09T15:10:12.000Z",
  "lastFailure": null,
  "firstFailedSentence": null
}
```

**Item from an api with a future cause (renders `C-OM-29`):**

```json
{
  "kind": "referral_request",
  "status": "idle",
  "readerName": null,
  "text": null,
  "profileVersion": null,
  "writtenAt": null,
  "lastFailure": "gremlins",
  "firstFailedSentence": null
}
```

---

## 6. States a client must render

### 6.1 Item to state

| State (PRD AC 8, design spec section 3) | Condition on the item | Notice |
|---|---|---|
| Not written | `status` idle, `text` null, `lastFailure` null | none |
| Writing | `status` running (`text` may be non-null: the earlier text stays copyable) | `C-OM-14` |
| Ready | `text` non-null, `lastFailure` null | none |
| Ready with notice | `text` non-null, `lastFailure` non-null | cause notice plus `C-OM-30` |
| Not written with notice | `text` null, `lastFailure` non-null | cause notice alone |
| Stale | `text` non-null and the stale comparison (5.3) holds; combines with Ready and Ready with notice | `C-OM-33` |
| Unavailable | Any outreach route answers 404 | Section not rendered; minimal record view |

| `lastFailure` | Notice | Quote |
|---|---|---|
| `not_approved` | `C-OM-20` | never |
| `not_configured` | `C-OM-21` | never |
| `provider_error` | `C-OM-22` | never |
| `timed_out` | `C-OM-23` | never |
| `invalid_output` | `C-OM-24` | never |
| `no_career_profile` | `C-OM-25` | never |
| `blocked` | `C-OM-26` | label `C-OM-53` plus the quote, only when `quotableFailedSentence(item)` is non-null |
| `over_budget` | `C-OM-27` (`{max}` from `OUTREACH_BUDGETS[kind].total`) | never |
| `interrupted` | `C-OM-28` | never |
| `unexpected` or any unknown string | `C-OM-29` | never, even if a sentence is present |

### 6.2 Deriving the outcome of a Write (pauses are not stored)

A pause leaves no cause, so the page derives the pause notice. Before `POST`, keep the item's `writtenAt`. When the polled item returns to `idle`:

| Observation | Outcome shown |
|---|---|
| `writtenAt` changed | Ready (`C-OM-49` announced) |
| `lastFailure` non-null | That cause (6.1) |
| `writtenAt` unchanged and `lastFailure` null | Stopped by a pause. Read `GET /v1/controls`: `globalPaused` true shows `C-OM-31`; else `costPause` non-null shows `C-OM-32` with the link to `/pause-and-cost#cost`; else `C-OM-29`. Global wins when both are on (decision pause-order) |

The pause note is page-session state: it is not stored and is gone after a reload (`outreach-pause-and-cost.feature`). Any earlier blocked cause and quote were cleared when the Run was claimed, including a Run stopped by a pause before its first call.

---

## 7. Validation rules the client can rely on

### 7.1 Reader name (`validateReaderName`, one function in contracts; the api is the authority)

Signature: `validateReaderName(input: string | null): { ok: true; value: string | null } | { ok: false }`. `value: null` means clear. Steps in order, first refusal wins:

| # | Rule | Result |
|---|---|---|
| 1 | `input` is `null`, or consists only of U+0020 and U+0009 (the empty string included) | ok, clear |
| 2 | Contains any of U+0000 to U+001F (tab, LF, CR included), U+007F to U+009F, U+2028, U+2029 | refused |
| 3 | Trim U+0020 at both ends; collapse runs of U+0020 to one | (transform) |
| 4 | `outreachLength(value)` is 1 to 40 | else refused |
| 5 | Every code point is `\p{L}`, `\p{M}`, U+0020, `-`, `'`, `’` (U+2019) or `.` | else refused (digits, `@`, `/`, `:`, brackets, emoji, NBSP, zero-width and bidirectional controls) |
| 6 | At least one `\p{L}` | else refused |
| 7 | Does not match `/\p{L}{2,}\.\p{L}{2,}/u` (link-shaped: `ada.dev`, `www.amara.dev`) | else refused. `J.R.`, `St. John` and `Dr.` pass |
| 8 | Accept `value` as is: no case change, no Unicode normalisation | ok |

A refusal on the api is `422 outreach_reader_name_invalid` and nothing is saved; the stored name stays as it was. On the web it is `C-OM-37` beside the field, never a toast. Examples: `"  Amara   Okafor  "` saves `Amara Okafor`; `"Alexandria Wilhelmina Montgomery-Smithes"` (40) saves; the same with one more letter (41) is refused; `"Amara\nOkafor"` is refused; `"\t"` clears. Known limit: names that need a zero-width joiner must be typed without it.

### 7.2 Kind values

Path slugs and JSON values are the closed lists in section 4. Any other slug, including the snake form in a path, is `404`.

### 7.3 Counting: one function everywhere

`outreachLength(text: string): number` returns `Array.from(text).length`: Unicode code points, equal to Postgres `char_length`. A line break counts as one. It measures the budgets, the character count shown (`C-OM-39`: `{n}` is `outreachLength(item.text)`, `{max}` is the total budget), the Reader name limit and the first failed sentence limit. Api, web and tests import it. Never use `.length` (UTF-16) or grapheme counting for any figure in this epic. The Zod `.max()` bounds in this contract are UTF-16 parse bounds set to twice the code-point limit, so they never reject a legal value.

### 7.4 Greeting composition

`composeOutreachText({ kind, readerName, body }): string`:

| Name | Kind | Text |
|---|---|---|
| set | any | `Hi {name},` + `\n\n` + body |
| null | `referral_request`, `introduction` | `Hello,` + `\n\n` + body |
| null | `application_note` | body |

The server applies it on every response; the web never recomposes `item.text`. The longest greeting with its blank line is 46 code points, inside the 50 reserved.

### 7.5 `mailto:` and Copy: client only

| Rule | Value |
|---|---|
| Server role | None. No route builds, receives or logs a subject, body or link |
| Builder | `outreachMailtoHref({ kind, text, roleTitle, company }): string \| null` in contracts. Shape `mailto:?subject=<s>&body=<b>`; no recipient, cc or bcc |
| Subject | `outreachSubject(kind, roleTitle, company)`: copy deck `C-OM-44` to `C-OM-46`, the first form whose inputs are usable (`usableTarget`) and whose filled length is at most 120 code points, in the order role and company, no role, no company, neither. CR, LF and control characters collapsed to one space. The role is never shortened |
| Encoding | `encodeURIComponent` on subject and body, then `%0A` in the body becomes `%0D%0A` |
| Limit | **2,000 characters of the whole encoded `href`** (`OUTREACH_MAILTO_MAX`; the string is ASCII after encoding, so `.length` is exact). At 2,000 the link is offered; at 2,001 the builder returns `null`, the link is not rendered and `C-OM-36` shows beside Copy |
| Copy | `navigator.clipboard.writeText(item.text)`. Nothing added |
| Never | `firstFailedSentence` is never an input to Copy, the subject, the body or the link. No `fetch`, XHR or beacon on Copy or on following the link (AC 6.5) |

---

## 8. PRD acceptance criteria to endpoint and field

"Server internal" means the behaviour has no contract surface beyond the fields named; the api implementation and its tests own it. "Client" means the web owns it from the named inputs.

| AC | Satisfied by |
|---|---|
| 1.1 | Client: section and tablist. Order from `OUTREACH_KINDS`; `GET` items in fixed order |
| 1.2 | `GET` 200 for any live Application in any state; 404 when details are deleted (section not rendered) |
| 1.3 | No route or field outside the three new routes |
| 1.4 | `GET` item: `text`, `profileVersion`, `writtenAt`, `readerName`, `outreachLength(text)` against `OUTREACH_BUDGETS`; blocked quote from `quotableFailedSentence` |
| 1.5 | `text` and `firstFailedSentence` are plain strings; client renders text nodes; Copy and the link read `text` only |
| 2.1 | `profileVersion`; server internal (approved version at claim time) |
| 2.2 | Server internal (the prompt never holds `readerName` or a stored `firstFailedSentence`); `POST` has no body |
| 2.3 | Server internal; `text` never holds a removed sentence; `firstFailedSentence` is the only exception |
| 2.4 | Server internal; `GET` item fields; `firstFailedSentence` only with `blocked` |
| 2.5 to 2.8 | Server internal (claim check, posting guard); observable only through `text` and `lastFailure` |
| 2.9 | `lastFailure: "blocked"`, `text` unchanged, `firstFailedSentence` set or null (I4) |
| 2.10 | Server internal; no retry; observable through metering |
| 2.11 | Invariant I5 |
| 3, 3.1 to 3.4 | Server internal; `text` content; `firstFailedSentence` for the blocked row cases |
| 4.1 | `outreachLength(text) <= OUTREACH_BUDGETS[kind].total`; the shown count uses the same function |
| 4.2 to 4.6 | Server internal; `lastFailure: "over_budget"` with `firstFailedSentence: null` |
| 5.1 | `readerName` null until the Candidate saves; no route derives a name |
| 5.2 | `PUT` validator (7.1), `422 outreach_reader_name_invalid`, `400` for malformed bodies |
| 5.3 | `readerName` stored as validated; the `text` greeting uses it unchanged |
| 5.4 | `PUT` 200 returns recomposed `text`; no model call; `profileVersion`, `writtenAt` unchanged |
| 5.5 | `PUT` allowed during pauses and with `status: "running"` |
| 5.6 | `PUT` before `POST` (G4); greeting composed at read time |
| 5.7 | `readerName` per (Application, Kind) on `GET`; no Run writer touches it |
| 5.8 | Server internal (no prompt, log or email); deletion removes the row |
| 6.1 to 6.5, 6.7 | Client, from `item.text`, `outreachSubject`, `outreachMailtoHref`; no request |
| 6.6 | Server internal; no route sends anything |
| 7.1 | Atomic `finishReady`; every `GET` satisfies I1 and sees either the old or the new record |
| 7.2 | `lastFailure` per cause; `text`, `profileVersion`, `writtenAt`, `readerName` unchanged; `firstFailedSentence` only for `blocked` |
| 7.3 | `text` plus `lastFailure` on `GET`; client notice plus `C-OM-30` |
| 7.4 | `lastFailure` and `firstFailedSentence` persist on `GET` until a claim (`POST` 202 clears both) or success |
| 7.5 | `status: "running"` with `text` still present |
| 7.6 | `POST` 202 `running` on conflict, nothing started |
| 7.7 | Independent items; one `GET` reflects all |
| 7.8 | `profileVersion` against `approvedProfileVersion` |
| 7.9 | `lastFailure: "interrupted"` after boot recovery, or the stale read mapping |
| 7.10 | `firstFailedSentence` (I2 to I4) |
| 8 | Section 6.1 table |
| 9.1 to 9.3 | `GET` and `POST` work in every Application and submission state |
| 9.4 | No outreach route writes `application`; summary and detail unchanged |
| 9.5 | Rows keyed by Application; `GET` per Application |
| 9.6 | Server internal (`usableTarget`); client subject fallbacks |
| 10.1, 10.5 | Server internal (gateway, purposes `outreach_message` and `outreach_meaning_check`, category `ai`); visible in the existing `GET /v1/controls` `spend.byCategory.ai` |
| 10.2 | `lastFailure` `not_approved`, `not_configured`, `no_career_profile` |
| 10.3, 10.4 | No stored cause; client derivation 6.2 with `GET /v1/controls` |
| 10.6 | `GET` and `PUT` make no model call |
| 11 table, 11.1 to 11.3 | `lastFailure` open string; client mapping 6.1; unknown to `C-OM-29`; quote only with `blocked` |
| 11.4 | `firstFailedSentence` verbatim, at most 400 code points, cut rule server side; client renders it as received |
| 11.5 | `text` plus `lastFailure: "blocked"` plus `firstFailedSentence`; `POST` sends nothing back to the model |
| 11.6, 12.5 | Server internal (`logOutreach`, no other reader of the table) |
| 12.1, 12.2 | `deleteDetailsLocked`; all three routes 404 afterwards |
| 12.3 | Server internal: a `running` item makes the existing deletion route answer `409 application_state_conflict`, and expiry skip; a finisher after deletion writes nothing |
| 12.4 | The 404 rule for foreign Applications; RLS |
| 12.6 | Server internal (tenant binding) |
| 13.1 | No documents route or schema changes |
| 13.2 | `applicationSummarySchema` and `applicationDetailSchema` untouched; separate routes |

---

## 9. Gherkin responsibility map

Behaviour level, by Rule, so a revision patch to scenario counts does not invalidate it. Test columns stay `pending` until implementation. B is Backend, F is Frontend.

| Feature file | Behaviour (Rule) | Owner | Endpoints and contract fields | Backend test | Frontend test |
|---|---|---|---|---|---|
| `outreach-section.feature` | Section, tablist, fixed order, block contents, count | F | `GET` items; `text`, `profileVersion`, `writtenAt`, `outreachLength`, `OUTREACH_BUDGETS` | pending | pending |
| | Plain text; the quote in its own field, never in `text` | B, F | `GET`; `text`, `firstFailedSentence` | pending | pending |
| | Shell, board, Home and Documents unchanged; documents `names_target` unchanged | B, F | none (no route change) | pending | pending |
| | Summary and detail carry no outreach field; an older web keeps working | B | `GET /v1/applications`, `GET /v1/applications/:id` unchanged | pending | n/a |
| `outreach-availability.feature` | Section in every Application state and type; all Kinds writable | B, F | `GET`, `POST` | pending | pending |
| | Nothing leaves the server without approval, key or profile | B, F | `POST` 202, then `lastFailure` `not_approved`, `not_configured`, `no_career_profile` | pending | pending |
| | A Run changes nothing about the Application; each Application has its own texts; missing posting text | B | `POST`, `PUT`; `application` untouched | pending | n/a |
| | Details deleted: no section; the next request is 404 | B, F | all three routes, 404 | pending | pending |
| | Another Candidate's Application, a missing id, signed out | B | all three routes; identical 404 body; 401 | pending | n/a |
| `outreach-kinds-and-budgets.feature` | Kind shapes, no minimum, blocked shapes with or without a quote | B, F | `POST`, `GET`; `text`, `lastFailure: "blocked"`, `firstFailedSentence` | pending | pending |
| | Prompt states the body budget; budget arithmetic; whole-sentence removal; `over_budget` | B | `lastFailure: "over_budget"`, `firstFailedSentence: null`, `outreachLength` | pending | pending (count) |
| `outreach-truth-rule.feature` | Approved version only; prompt contents; claim rules; Asks; role and company; the posting lends nothing; injection; every AC 3 row; brackets; English | B | `POST` (background Run); observable in `text`, `profileVersion`, `lastFailure`, `firstFailedSentence` | pending | n/a |
| `outreach-reader-name.feature` | Optional name; validator; trimming; 1 to 40; refusals; whitespace clears | B, F | `PUT`, `422 outreach_reader_name_invalid`, `validateReaderName`; `readerName` | pending | pending |
| | Greeting composition and recomposition, free of charge | B, F | `PUT` 200 `text`; `composeOutreachText` | pending | pending |
| | Save during a pause or a Run; per Application and Kind; survives reload and rewrite | B | `PUT` with `status: "running"`; `GET` `readerName` | pending | pending |
| | Write saves a typed name first (G4) | F | `PUT` then `POST`; no `POST` after a refusal | n/a | pending |
| | The name never reaches Anthropic, logs or emails | B | server internal | pending | n/a |
| `outreach-copy-and-email.feature` | Copy, Copied, clipboard refusal | F | `text` only | n/a | pending |
| | `mailto:` shape, subjects and fallbacks, the 2,000 limit | F | `outreachSubject`, `outreachMailtoHref`, `OUTREACH_MAILTO_MAX` | n/a (contract unit) | pending |
| | Copy and the link wait for an unsaved name (G3) | F | `readerName` against the field value | n/a | pending |
| | Blocked items: Copy and the link carry the text only | F | `text`, never `firstFailedSentence` | n/a | pending |
| | No request on Copy or the link; Eve sends nothing; copying records nothing | B, F | no route | pending | pending |
| `outreach-write-again.feature` | Atomic replacement; a read sees the whole old or the whole new record | B | `POST`, `GET`; I1 | pending | n/a |
| | Previous text kept beside each non-blocked cause; notice alone without a text; unknown cause | B, F | `lastFailure` values; `C-OM-29` fallback | pending | pending |
| | The cause persists until the next Run starts or succeeds | B, F | `POST` claim clears; `GET` | pending | pending |
| | Writing state; tabs; a second request starts nothing; Kinds run concurrently | B, F | `status: "running"`; `POST` 202 on conflict; polling | pending | pending |
| | Stale line | F | `profileVersion`, `approvedProfileVersion` | pending (value) | pending |
| | Restart recovery; one call plus at most one judge, no retry | B | `lastFailure: "interrupted"`; stale read mapping | pending | n/a |
| `outreach-pause-and-cost.feature` | Gateway metering and ledger purposes | B | server internal; `GET /v1/controls` spend | pending | n/a |
| | Global pause and cost pause: no Run, nothing stored, note derived | B, F | `POST` 202, the item returns to `idle` with no cause; `GET /v1/controls` | pending | pending |
| | Reading costs nothing | B | `GET` | pending | n/a |
| `outreach-retention-and-ownership.feature` | Manual and bulk deletion, expiry, skips | B | existing deletion routes and `retention.daily`; outreach routes 404 afterwards | pending | pending (minimal view) |
| | Busy while running; a late finisher writes nothing | B | existing deletion route `409 application_state_conflict` | pending | n/a |
| | Candidate id on every row; RLS; logs and analytics free of text | B | server internal | pending | n/a |
| `outreach-blocked-quote.feature` | Cause line, label and quote, with or without an earlier text; reload | B, F | `lastFailure: "blocked"`, `firstFailedSentence`, `quotableFailedSentence` | pending | pending |
| | The quote lives and ends with the cause; other endings clear it; shown only with `blocked` | B, F | `POST` claim clears; I3 | pending | pending |
| | First failing sentence by reply order; failing Asks count; a no-Ask block stores none; never fed back to the model | B | `firstFailedSentence` | pending | pending (render) |
| | Verbatim plain text; inert links; cap and cut; 375px wrap; no Reader name | B, F | `firstFailedSentence`, `OUTREACH_FIRST_FAILED_SENTENCE_MAX` | pending | pending |
| | A partly salvaged Run leaves no trace | B, F | I5 | pending | pending |
| | The sentence is in no log, email, event or ledger row | B | server internal | pending | n/a |

Label mapping for every file: where a Gherkin step says `<copy:C-OM-39>` as the quote's label, implement `C-OM-53` (`outreach.cause.blockedQuoteLabel`). `C-OM-39` is the character count (copy deck, design spec r1).

---

## 10. Contract package plan

| Item | Plan |
|---|---|
| New file | `packages/contracts/src/outreach.ts` |
| Re-export | `export * from "./outreach.js"` in `packages/contracts/src/index.ts` |
| `errors.ts` | Add `"outreach_reader_name_invalid"` to `apiErrorCodeSchema` under a `// v1.31.0: EPIC-0014 outreach (422)` comment. No envelope change |
| Spec | `packages/contracts/src/outreach.spec.ts` |
| Version | **v1.31.0**, recorded in this document's changelog and appended to the EPIC-0001 `api-contract.md` changelog at merge. `package.json` stays `1.0.0` (the repo versions the contract in documents, not in the package) |
| Api compile chain | `STATUS_BY_CODE` (422) and `API_ERROR_MESSAGES` in `apps/api/src/http/api-exception.ts` are exhaustive records: add the code to both, taking the message from `OUTREACH_ERROR_MESSAGES` |
| Web test chain | `apps/web/src/shared/testing/contract-handlers.ts` `ERROR_MESSAGES` gains the code |

**Exports of `outreach.ts`:**

| Kind | Names |
|---|---|
| Schemas | `outreachKindSchema`, `outreachRunStatusSchema`, `outreachItemSchema`, `outreachResponseSchema`, `readerNameRequestSchema` |
| Types | `OutreachKind`, `OutreachRunStatus`, `OutreachItem`, `OutreachResponse`, `ReaderNameRequest`, `OutreachFailureCause`, `ReaderNameResult` |
| Constants | Everything in section 5.1, plus `OUTREACH_ERROR_MESSAGES` (`{ outreach_reader_name_invalid: "Use letters, spaces, hyphens, apostrophes and full stops, up to 40 characters." } as const satisfies Partial<Record<ApiErrorCode, string>>`) and the greeting and subject templates from the copy deck (`C-OM-44` to `C-OM-46`, `C-OM-51`) |
| Path helpers | `applicationOutreachPath(id)`, `applicationOutreachWritePath(id, kind)`, `applicationOutreachReaderNamePath(id, kind)` (take the snake `kind`, emit the slug) |
| Pure helpers | `outreachLength`, `composeOutreachText`, `validateReaderName`, `usableTarget`, `outreachSubject`, `outreachMailtoHref`, `quotableFailedSentence`, `isOutreachFailureCause` |

**The contract spec must assert:** the item accepts `firstFailedSentence` as null and as a string, and rejects its absence, an empty string and an unknown extra key; `lastFailure` accepts `"gremlins"` and rejects `"Blocked"`; the response rejects 2 or 4 items; the request rejects a missing key and a 501-unit string; every validator row in 7.1; `outreachLength` on astral characters; `composeOutreachText` with the longest name and a body at budget stays within the total; the mailto boundary at 2,000 and 2,001; subject fallbacks at the longest inputs; `quotableFailedSentence` for each cause and for a `{role_phrase}` token.

### Deploy order

1. `turbo run build --filter=@eve/contracts`, then api, then web (ADR 0002). One image: the api serves the bundle (ADR 0004).
2. `docker compose up migrate` runs migration `0040-outreach-messages` (new table, forced RLS, policy, checks, schema marker; additive and empty).
3. Start `api`, then `worker` (the worker's `retention.daily` reaches the outreach table through `deleteDetailsLocked`).

No new env var, secret, port, host, volume, service or cron.

### What other clients see

| Client | Against | Result |
|---|---|---|
| Web built before v1.31.0 | v1.31.0 api | Never calls the outreach routes. No existing response gains a field or enum value. Unchanged |
| Web built before v1.31.0 | `outreach_reader_name_invalid` in an error body | Cannot occur (it never calls PUT). If it did, `toApiError` falls back to a generic 422 |
| v1.31.0 web | Api before v1.31.0 | 404 on all three routes. Not a supported pair; they ship as one image |
| Older api after rollback by image | New schema | Boots (only a missing marker blocks boot); the table stays unused |
| A web built from any other outreach shape | v1.31.0 api | Would reject every item, because the item is strict and `firstFailedSentence` is required. None exists: no outreach contract was published before this one. Do not start Frontend from any other shape |

---

## 11. MSW handlers for the Frontend

Put them in `apps/web/src/shared/testing/outreach-api.ts`, built only from `@eve/contracts` schemas, constants and helpers. Parse every fixture with `outreachResponseSchema` or `outreachItemSchema` in the factory, so a shape drift fails the test. Register `freshOutreachHandlers()` in `contract-handlers.ts`. Every handler sends `cache-control: no-store`; POST and PUT handlers return `403 csrf_invalid` when `x-csrf-token` is not `TEST_CSRF_TOKEN`.

A stateful fake, `createOutreachApi({ items, approvedProfileVersion, script })`, holds one item per Kind. `script[kind]` is the queue of outcomes the next `POST` produces after `pollsUntilDone` GETs (default 1).

| # | Endpoint | Handler or state | Response |
|---|---|---|---|
| 1 | GET | `all-not-written` | 200, three Not written items, `approvedProfileVersion: 1` |
| 2 | GET | `mixed` | 200, the section 5.5 three-kind example |
| 3 | GET | `ready-each-kind` | 200, Ready on all three at 420 code points and at exactly the total budget |
| 4 | GET | `running` | 200, one item `running` with an earlier text, one `running` with none |
| 5 | GET | `ready-with-notice` | 200, `text` plus each of `provider_error`, `timed_out`, `invalid_output`, `over_budget`, `interrupted`, `not_approved`, `not_configured`, `no_career_profile` |
| 6 | GET | `not-written-with-notice` | 200, as row 5 with `text` null |
| 7 | GET | `blocked-quote` | 200, blocked with a sentence, with and without an earlier text |
| 8 | GET | `blocked-no-sentence` | 200, blocked, `firstFailedSentence: null` |
| 9 | GET | `blocked-token` | 200, blocked with `"I would love to join {company_phrase}."` (the page shows no quote) |
| 10 | GET | `quote-hostile` | 200, sentences with `"`, `&`, `<b>`, 日本語, a URL, an email address, a phone number, a 400-code-point sentence ending `…`, and a 70-character unbroken token |
| 11 | GET | `unknown-cause` | 200, `lastFailure: "gremlins"`, and `provider_error` with a sentence present (both show no quote) |
| 12 | GET | `stale` | 200, `profileVersion: 1`, `approvedProfileVersion: 2` |
| 13 | GET | `name-saved` | 200, `readerName` on one Kind only, including `محمد علي` |
| 14 | GET | `details-deleted`, `foreign`, `missing` | 404 `not_found` |
| 15 | GET | `signed-out` | 401 `unauthenticated` |
| 16 | GET | `load-error`, `poll-error` | 500 `internal_error` on the first call; or one later poll fails only |
| 17 | POST | `start` | 202 item `running`, cause and sentence cleared; following GETs follow `script` |
| 18 | POST | `conflict` | 202 current item `running`; no state change, no script consumed |
| 19 | POST | outcome `ready`, `ready-after-drop` | Item idle, new `text`, `writtenAt`, `profileVersion`; cause and sentence null |
| 20 | POST | outcome `blocked` (with a sentence, without) | Item idle, `text` unchanged, `lastFailure: "blocked"` |
| 21 | POST | outcome per cause in row 5 | Item idle, `text` unchanged, that cause |
| 22 | POST | outcome `paused`, `cost-paused` | Item idle, nothing changed, cause null. Pair with `controls-api.ts`: `globalPaused: true`, a non-null `costPause`, or both |
| 23 | POST | `details-deleted` | 404 `not_found` (the page switches to the minimal record view) |
| 24 | POST | `network-error` | `HttpResponse.error()` (the page shows `C-OM-29` and refetches GET) |
| 25 | PUT | `save` | 200 item with `readerName` and recomposed `text` (use `composeOutreachText`) |
| 26 | PUT | `clear` | 200 item with `readerName: null`; `Hello,` or no greeting |
| 27 | PUT | `save-while-running` | 200 item `running` |
| 28 | PUT | `save-nulls-quote` | 200 item `blocked` with `firstFailedSentence: null` when the name occurs in the stored sentence |
| 29 | PUT | `refused` | 422 `outreach_reader_name_invalid` (use `validateReaderName` in the fake) |
| 30 | PUT | `bad-request` | 400 `bad_request` (reachable only by a test sending a raw body) |
| 31 | PUT | `server-error`, `network-error` | 500 `internal_error`, `HttpResponse.error()` (the page shows `C-OM-48`) |
| 32 | PUT, POST | `csrf` | 403 `csrf_invalid` |
| 33 | GET, POST, PUT | `foreign` | 404 `not_found`, identical body |

The fake records every request so tests can assert: no `POST` after a `PUT` 422 or a local refusal (G4); `PUT` before `POST` for an unsaved name; no request on Copy or on following the link (AC 6.5); and no `firstFailedSentence` in any request body.

---

## 12. Notes for the QA test author

### Fixtures

Two Candidates: A `sam@example.com` and B `ola@example.com`. Application `NL` ("Senior Frontend Engineer" at "Northwind Labs", `documents_ready`) for A; Application `CT` ("Staff Engineer" at "Contoso Ltd") for B. Career Profile version 1 approved for A with facts F1 to F4 from the Gherkin Background. Seed outreach rows through the repository writers in integration tests, or through SQL under the Candidate's binding when a test must bypass a writer. Never mock the repository.

| Fixture | Row or setup | Expected `GET` item or response |
|---|---|---|
| `ready` | A/NL `referral_request`: body, sentences, `profile_version 1`, `written_at`, `reader_name 'Amara Okafor'`, idle | `text` starts `Hi Amara Okafor,\n\n`; causes null |
| `ready-note-blank` | A/NL `application_note`: body, no name | `text` equals the body |
| `blocked-with-text` | `ready` plus `last_failure 'blocked'`, `first_failed_sentence 'I built the merchant dashboard in Angular.'` | Both fields returned with the text |
| `blocked-no-text` | A/NL `introduction`: no body, `last_failure 'blocked'`, sentence `'I led the Zorvex billing migration.'` | `text` null, sentence returned |
| `blocked-no-sentence` | `last_failure 'blocked'`, sentence null | `firstFailedSentence` null |
| `running` | `run_status 'running'`, `run_id`, `run_started_at now()` | `status` running; `POST` returns 202 with no gateway call; manual deletion answers 409 |
| `running-stale` | As `running` with `run_started_at now() - interval '11 minutes'` | `status` idle, `lastFailure` `interrupted`; `POST` takes over; manual deletion allowed |
| `paused` | Global pause on (`PUT /v1/controls/global-pause`), or the cost pause on, or spend USD 49.96 of 50.00 | After `POST`, the item returns to idle with nothing changed and cause null; no `ai_call`, no `spend_entry` |
| `stale` | A/NL Ready with `profile_version 1`; approve version 2 | `approvedProfileVersion` 2, item `profileVersion` 1 |
| `details-deleted` | `ready` and `blocked-no-text`, then the manual deletion route (single and bulk) or the expiry job code | All three routes 404 with the not-found body; a catalog-wide search finds no text, name, cause or sentence |
| `foreign` | B/CT with Ready texts on all Kinds, name `Dana Whitfield` on `introduction`, `application_note` blocked with `I led the Zorvex billing migration.` | A gets a 404 identical to a random uuid on all three routes; no gateway call, no reservation; direct SQL under A's binding sees zero rows |
| `missing` | Random uuid | 404, identical body |
| `signed-out` | No cookie | 401 `unauthenticated` on all three; a signed-in POST or PUT without the header is 403 `csrf_invalid` |

### Things to know

- **The cap is 400 code points, not 750.** The write schema refuses any model sentence over 400 UTF-16 units, so such a Run ends `invalid_output` and stores nothing. A blocked quote over the cap cannot come from the model. Test `capFailedSentence` at unit level (401 cuts at a whole word with `…` within 400, an unbroken over-long token returns null, astral characters never split) and the database check with a direct write. See open question 1.
- **Pause has no stored cause.** Assert `last_failure IS NULL` and an unchanged text after a pause, and assert the page note through `GET /v1/controls`, not through the item.
- **Second request:** send two `POST`s concurrently and assert one `ai_call` row and one reservation (AC 7.6).
- **Atomic read:** poll `GET` continuously during `finishReady` and assert every item satisfies I1 and never pairs the new text with the old sentence.
- **Verbatim round trip:** `I said "ship it" & built <b>Q&A</b> tools in 日本語 at Brightwave Ltd.` must be equal in the row, the `GET` body and the rendered text node.
- **Privacy captures:** use a distinctive sentence and a distinctive Reader name (`Zorvex`, `Zephyrine Quillfeather`) and search logs, both prompts of a later Write, notification and daily-summary payloads, analytics events, `ai_call` and `spend_entry`.
- **Precondition outside this epic:** the RLS catalog tests already fail for `lead` (migration 0038; `CURRENT.md`). Fix it separately, or the outreach catalog case cannot show green.
- **Documents regression:** run the full documents and records suites with no edited expectation (AC 13.1, the four shared-code seams in architecture D5).

---

## 13. Open questions

None blocks implementation. Each has a recommendation the implementation follows unless it is overturned.

| # | Question | Recommendation | Route |
|---|---|---|---|
| 1 | `outreach-blocked-quote.feature` assumes a 750-character storage cap and uses 750, 900 and 740-character sentences. The architecture sets 400, and the write schema makes anything over 400 end `invalid_output` | The Gherkin revision moves the cap outline to 400 and 401 at the `capFailedSentence` unit level, and the 375px wrap case to a 400-code-point sentence with a 70-character token. The contract keeps 400 | gherkin (revision patch); not a blocker for implementation |
| 2 | The Gherkin names the quote label `C-OM-39`; the copy deck and design spec r1 use `C-OM-53` and keep `C-OM-39` for the count | Implement `C-OM-53`; read `<copy:C-OM-39>` in a label role as `C-OM-53` (section 9) | gherkin, at its next revision |
| 3 | Whitespace-only names: the Gherkin clears a name of "a tab"; architecture D8 step 1 refuses control characters before collapsing | Rule 7.1 step 1: input made only of spaces and tabs clears; any other control character, including a tab inside a name, is refused. The same function runs on api and web | architect to acknowledge; decided here |
| 4 | A `running` row whose boot recovery failed would show `running` forever | Read-time mapping to `idle` plus `interrupted` after 10 minutes (section 4.1), consistent with the claim and busy rules | decided here |
| 5 | Reader-name comparison that withholds a quote: architecture D13 says the full name or any word of three or more letters; `CURRENT.md` says "case-folded, accent-folded whole-name match" | Keep the D13 word rule and add accent folding (the claim checks' fold). It is server internal; the contract promises only I4 | backend-engineer at implementation; not blocking |
| 6 | A pause that stops a Write before its first call clears an earlier blocked cause and quote, because the claim runs first. The pause Gherkin leaves this unasserted | Accept: it follows AC 7.4 ("until the next Run starts") | pm, only if the owner wants otherwise |
| 7 | Design spec section 5 expects "the api answers with its own conflict" when an Application is busy for deletion | No outreach route returns 409; each waits on the row lock (section 2). The web keeps `C-OM-29` for any unexpected failure | designer: no change needed |
| 8 | Version number | v1.31.0; take the next free minor if another epic publishes first | orchestrator at merge |

`BLOCKER[backend-engineer]`: none.

## 14. Cost reporting

Mode: `reporting_only`. No shared whole-feature estimate was passed to this task, so: **Estimate unavailable** (no scope-wide pricing assumptions or telemetry were supplied to the contract task). **Actual cost unavailable** for this task and for the feature. Runtime cost per Run (architecture D7, arithmetic on the price config, not observed): about USD 0.08 reserved for the write call plus the judge.

## 15. Changelog

| Version | Date | Changes |
|---|---|---|
| v1.31.0 | 2026-11-10 | EPIC-0014 Outreach messages. New routes `GET /v1/applications/{id}/outreach`, `POST /v1/applications/{id}/outreach/{kind}/write` (202, idempotent while running), `PUT /v1/applications/{id}/outreach/{kind}/reader-name`. New file `outreach.ts`: `outreachItemSchema` (with the required, nullable `firstFailedSentence`), `outreachResponseSchema` (with `approvedProfileVersion`), `readerNameRequestSchema`, constants and pure helpers. New error code `outreach_reader_name_invalid` (422). No existing response, request, status code or enum changed. Migration 0040. Contracts, then api, then web, in one image |

---

## TL;DR

- **Endpoints:** `GET /v1/applications/:id/outreach` (200, three items plus `approvedProfileVersion`), `POST …/outreach/:kind/write` (202, no body, idempotent only while running, never 409) and `PUT …/outreach/:kind/reader-name` (200, or 422 `outreach_reader_name_invalid`). `:kind` is `referral-request`, `introduction` or `application-note`.
- **Auth:** session cookie on all three; `x-csrf-token` on POST and PUT; 404, identical to a missing id, for malformed ids, unknown kinds, foreign Applications and details-deleted Applications.
- **Schemas:** new `packages/contracts/src/outreach.ts`, all `.strict()`: `outreachItemSchema` (`kind`, `status` idle or running, `readerName`, `text`, `profileVersion`, `writtenAt`, `lastFailure`, `firstFailedSentence`), `outreachResponseSchema`, `readerNameRequestSchema`, and `OUTREACH_ERROR_MESSAGES`.
- **The blocked field:** `firstFailedSentence` is a required, nullable key, non-null only with `lastFailure: "blocked"`. It is verbatim, at most 400 code points, never in `text` and never accepted by any route. The web renders it only through `quotableFailedSentence`.
- **Closed and open:** `kind` and `status` are closed enums. `lastFailure` is an open string (`^[a-z][a-z_]{0,39}$`) with `OUTREACH_FAILURE_CAUSES` for narrowing; an unknown cause renders `C-OM-29`.
- **Polling and retry:** after the 202, poll GET every 2,000 ms while any item is running. Never retry POST automatically: each POST after a Run ends is a new paid Run. Pauses store no cause; the page derives `C-OM-31` or `C-OM-32` from `GET /v1/controls`. A row running for over 10 minutes reads as `interrupted`.
- **Validation:** `validateReaderName` (1 to 40 code points of letters, marks, space, hyphen, apostrophes and full stops, at least one letter, no link shape; spaces or tabs alone clear the name). `outreachLength` (code points) measures every figure. The 2,000-character `mailto:` limit is client only.
- **Contract package:** v1.31.0, one new error code in `errors.ts`, the exhaustive api records updated, and no existing response changed, so there is no mixed-version window.
- **Deploy order:** contracts, api, web in one image; `migrate` runs 0040, then `api`, then `worker`. Older webs never call the new routes.
- **MSW:** `outreach-api.ts`, a stateful fake with 33 handlers covering every endpoint and state, every cause, pause pairings, conflict, 401, 403, 404, 422, 500 and network failure.
- **QA:** fixtures for ready, blocked (with and without a text or a sentence), running, stale running, paused, stale version, details-deleted, foreign and missing Applications. The cap is 400, not 750.
- **Blockers:** none for backend-engineer. The Gherkin should move its 750-character cap cases to 400 (not blocking), and the quote label is `C-OM-53`, not `C-OM-39`.
