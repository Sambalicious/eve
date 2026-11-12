# API contract handoff: Paste a job description (EPIC-0010, v1.27.0, r1)

## Changes in r1

Run epic-0010-b, finding CT-01 (docs only; no schema, field, code or message change). Base for this revision: feature branch HEAD 2cc734f3 (backend, frontend and QA tests merged).

1. **Queue, sample and sample approval for a non-Operator.** These three routes carry the existing `@ConvertedFeature("submission")` guard (EPIC-0002 A2, v1.21.0), which runs before the handler. While `submission` is not converted (`CONVERTED.submission` is false at HEAD), every Candidate other than the Operator gets `409 feature_not_yet_available` with `feature: "submission"` on them, whoever owns the Application, and nothing is read or written. So:
   - another Candidate's Application: `404 not_found` for the Operator (or any Candidate once `submission` is converted); `409 feature_not_yet_available` for an invitee (MO:207). Both change nothing.
   - an invitee's own pasted-description Application: `409 feature_not_yet_available`, not `409 manual_application_only`; `manual_application_only` is reached only by Candidates the guard lets through.
   r0 said "Another Candidate's Application → `404 not_found`" and "No route here is … behind `ConvertedFeatureGuard`"; both statements are corrected below.
2. **Retention wording aligned with Gherkin r1** (PD-6.5 rewrite, SAFE:236, 244, 254): r0 said detail deletion and account deletion remove pasted text. Pasted text is kept while held (detail deletion and retention leave it, as for a pasted link's posting text) and removed when the minimal record is cleared; account deletion and export do not exist. See "Backend-only behaviour".
3. **Version stays v1.27.0.** The contract is unreleased (same feature branch) and the change only documents existing behaviour, as the v1.24.0 "r2 note" did; the patch bumps v1.23.1 and v1.25.1 were for released contracts.


Base `origin/main` 1f716c8, branch `feat/epic-0010-pasted-description`. Single writer: Backend Engineer (contract task). Inputs: `prd.md`, `gherkin/` (6 files, 141 scenarios), `architecture.md`, `docs/adr/0013-candidate-private-pasted-postings.md`, `design-spec.md`, `copy-deck.md`, owner decisions OQ-1 to OQ-7 and I-6 in `.runs/epic-0010/scope.md`.

This document is self-contained for Frontend, QA and Security. It extends the EPIC-0001 handoff (`epics/active/EPIC-0001-job-application-assistant/api-contract.md`) and the apply-anyway section (v1.24.0) in it. Everything not named here is unchanged.

Schemas live in `packages/contracts/src`: `discovery.ts` (request, response, outcome, field-error schema, normalising helpers, limits), `documents.ts` (Application fields), `records.ts` (minimal record link), `errors.ts` (codes, envelope, `PASTE_DESCRIPTION_ERROR_MESSAGES`, `PASTE_FIELD_MESSAGES`). Tests: `src/pasted-description.spec.ts`.

## Version

`v1.27.0`. The last shipped contract is v1.26.0 (ATS scoring, PR #71, recorded in code comments only: `blockedReason: ats_below_minimum`, `GET`/`PUT /v1/candidate-settings/ats`). D19 applies: if another contract merges first, renumber at the merge.

## Base URL

Unchanged. Same origin as the SPA: `/v1/...` behind the web host locally (`http://localhost:5173` proxies `/v1` to the api) and in production.

## Authentication

Unchanged (ADR 0007, 0010). The session cookie `__Host-ja_session` from Google sign-in. Every non-GET needs header `x-csrf-token` equal to `csrfToken` from `GET /v1/session`. Missing session: `401 unauthenticated` (or `session_expired`); missing or wrong CSRF: `403 csrf_invalid`. Both are checked before the body, so nothing is read, validated or stored (Gherkin PD:338, PD:345). Every route below is callable by any signed-in Candidate and acts only on that Candidate's own data. No route here is Operator-only. r1: `POST /v1/applications/{id}/queue`, `…/sample` and `…/sample/approve` keep the existing `ConvertedFeatureGuard` (`feature: "submission"`): until `submission` is converted, a non-Operator gets `409 feature_not_yet_available` there before any other check (see those routes). `POST /v1/job-postings/links`, the job-postings reads, `POST /v1/applications`, documents and minimal records are not guarded. JSON responses send `cache-control: no-store`.

## Common response envelope

None. Success bodies are the documented objects.

## Error format

Unchanged envelope (`apiErrorResponseSchema`, strict):

```json
{ "error": { "code": "<ApiErrorCode>", "message": "<string>", "fieldErrors": [ { "field": "title", "position": null, "problem": "required" } ] } }
```

v1.27.0: `fieldErrors` may carry `pasteFieldErrorSchema` entries `{ field: "description" | "title" | "company", position: null, problem: "too_short" | "too_long" | "required" }`. They are present on the six paste field codes and on `employer_page_unreadable`, and on no other code. They never echo a value.

### New error codes (v1.27.0)

Messages are byte for byte from `copy-deck.md` and exported as `PASTE_DESCRIPTION_ERROR_MESSAGES`. The web shows the message for each `fieldErrors` entry on its field (`PASTE_FIELD_MESSAGES[field][problem]`), not only the top-level message.

| Code | Status | Message | When |
|---|---|---|---|
| `job_description_too_short` | 422 | `Too short to check. Paste the full description, at least 200 characters.` | C-PD-21. Description present and under 200 after normalising (whitespace only included). |
| `job_description_too_long` | 422 | `Over the 30,000-character limit. Shorten it to check this job.` | C-PD-22. Over 30,000 after normalising. Never truncated. |
| `job_title_required` | 422 | `Enter the job title.` | C-PD-23. Title missing or empty after cleaning, when names are required. |
| `job_title_too_long` | 422 | `Job title is over 200 characters. Shorten it.` | C-PD-25. Over 200 after cleaning. Refused, never cut. |
| `company_required` | 422 | `Enter the company.` | C-PD-24. As for the title. |
| `company_too_long` | 422 | `Company is over 200 characters. Shorten it.` | C-PD-25b. As for the title. |
| `employer_page_unreadable` | 422 | `Eve couldn't read the employer's page. Enter the Job title and Company to use your description.` | C-PD-27, owner decision I-6. A Greenhouse, Lever or Ashby link with a description and a missing title or company, whose text can't be used (lookup failed now, or the held posting for it has no text). Carries `fieldErrors` with `required` for each missing name. |
| `posting_still_checking` | 409 | `Eve is still checking your earlier description for this job. Try again when that finishes.` | C-PD-28. The posting the description would attach to or replace is `checking`. |
| `manual_application_only` | 409 | `This Application is manual only. Eve never sends it, so it can't be queued or used as a sample. Nothing changed.` | `POST …/queue`, `POST …/sample`, `POST …/sample/approve` for an Application whose posting has `applyMode: "manual"`. No copy slot: the UI never offers these actions (design B3). r1: only for a caller the submission guard lets through (the Operator until `submission` is converted); a non-Operator gets `409 feature_not_yet_available` first. |

**Why 422, not 400.** The architecture outline said "named 400s". Every named validation refusal on this route (`job_link_empty`, `job_link_invalid`) and elsewhere (`reason_empty`, `existing_application_*_empty`) is 422 in this API, and `400 bad_request` means "the body does not fit the schema". The named paste refusals follow the route's existing convention. Behaviour (refused, nothing stored, named code) is as the architecture says. The copy deck notes that say "API 400" refer to these same codes; the status number is not user-visible.

Exhaustive maps over `ApiErrorCode` must add the nine codes.

## Endpoints

### `POST /v1/job-postings/links` (changed)

- **Auth required:** yes, session + `x-csrf-token`. Any Candidate; acts in their scope only.
- **Path helper:** `JOB_POSTING_LINKS_PATH`.
- **Request body** (`pasteJobLinkRequestSchema`, strict, JSON):

| Field | Type | Required | Raw rule (schema, else `400 bad_request`) |
|---|---|---|---|
| `url` | string | optional | at most 2,048 characters (`PASTED_LINK_MAX_LENGTH`) |
| `description` | string | optional | at most 65,536 characters (`PASTED_DESCRIPTION_RAW_MAX_LENGTH`) |
| `title` | string | optional | at most 1,000 characters (`PASTED_NAME_RAW_MAX_LENGTH`) |
| `company` | string | optional | at most 1,000 characters |

  At least one of the keys `url` and `description` must be present: `{}` and `{ "title": "…" }` are `400 bad_request`, exactly as `{}` is today. Unknown keys, `null` and non-strings are `400`. A link-only paste sends exactly `{ "url": "…" }` (PD-1.2); the web never sends a blank `description` (I-1).

- **Definitions** used below:
  - *normalised description* = `normalisePastedDescription(description)`: `\r\n` and `\r` → `\n`; remove U+0000–U+0008, U+000B–U+001F, U+007F–U+009F (all C0/C1 controls except tab and line feed) and U+202A–U+202E, U+2066–U+2069; trim. Length is `.length` (UTF-16 code units). This is the stored `postingText`.
  - *cleaned name* = `cleanPastedName(value)`: `cleanPostingName` without the cut (non-printing characters → space, whitespace runs → one space, trim). Empty = missing.
  - *ATS link* = a link `locateAts` recognises as Greenhouse, Lever or Ashby. Any other http(s) link is a *non-ATS link*.
  - *link given* = `url` present and not blank after trimming. *description given* = `description` present and its normalised form is non-empty.

- **Processing order.** The first step that refuses ends the request; nothing is stored on any refusal and no evaluation starts (PD-1.3, PD-1.5).

  1. Session, CSRF (401/403), then the body schema (400).
  2. **Link only** (link given, description not given; `title`/`company` are ignored and not validated): today's behaviour byte for byte, including `422 job_link_empty` / `422 job_link_invalid`, the ATS lookup, `201`/`200` and `C-LINK-2`. The response adds `descriptionOutcome: null`, `applicationId: null` and `waitingReason` (see Response).
  3. **Nothing usable:** no link given and no description given. If the `description` key was sent (blank) → `422 job_description_too_short` with `fieldErrors [{description, too_short}]` (Gherkin PD:146 "only spaces and line breaks"). Otherwise → `422 job_link_empty` (today).
  4. **Link check** (description given and link given): `checkPastedLink`. Invalid → `422 job_link_invalid` alone, no `fieldErrors`, even if fields are also wrong (PD-1.5).
  5. **Field check:** `pasteFieldErrors({ description, title, company, namesRequired })` with `namesRequired` true when there is no link or the link is a non-ATS link (OQ-1). Order description, title, company; at most one problem per field; a too-long name is refused whether or not names are required. Any entry → `422`, `code` = the code of the first entry (`pasteFieldErrorCode`), `message` = that code's message, `fieldErrors` = every entry. Example: both names missing → `code: "job_title_required"`, `fieldErrors` title and company `required`.
  6. **ATS link not held by the Candidate:** run the existing public API lookup (`lookUpAtsPosting`), outside any transaction, exactly as a link-only paste would (PD-1.6).
     - Success (OQ-3): store through the unchanged link path as `pasted_link`; the description is discarded and never stored. `201`, `created: true`, `descriptionOutcome: "employer_page_used"`. If the lookup resolves to a posting the Candidate already holds: `200`, `created: false`, same outcome.
     - Failure (404, timeout, 5xx, no job content): if title or company is missing → `422 employer_page_unreadable` with `fieldErrors` `required` for each missing name (I-6). Otherwise continue at step 7, and a newly created row answers `stored_lookup_failed`.
  7. **Store, in one transaction under the per-(Candidate, key) advisory lock** (key = normalised link, or the fingerprint without a link). Rules top to bottom; held rows are the session Candidate's only:

| Candidate already holds | Result | HTTP | `created` | `descriptionOutcome` |
|---|---|---|---|---|
| A posting for this link that has an Application (any origin, including a minimal record) | No change, no network, no evaluation (PD-5.3, I-5) | 200 | false | `unchanged_has_application`, `applicationId` set |
| A `pasted_link` posting for this link with non-empty posting text (an ATS posting Eve read) | No change, no lookup; description not stored (OQ-3, I-4) | 200 | false | `employer_page_used` |
| A `pasted_link` posting for this link with empty text, no Application, status not `checking` (OQ-4 a). For an ATS link with a missing name: `422 employer_page_unreadable` instead | New private posting with the description; the old hold is removed. **The posting id changes**; use `posting.id` from the response. No ATS request is made | 200 | false | `attached` |
| A `pasted_description` posting for this link, no Application, status not `checking` (OQ-4 b). Names as in step 5; for an ATS link with a missing name: `422 employer_page_unreadable` | Text, title and company replaced, evaluation results cleared, checked again. Same id | 200 | false | `replaced` |
| Any posting for this link whose status is `checking` | Nothing changes | 409 `posting_still_checking` | | |
| Nothing for this link (non-ATS link, or ATS link whose lookup just failed) | New private posting | 201 | true | `stored` (non-ATS) / `stored_lookup_failed` (ATS) |
| No link: a description-only posting with the same fingerprint (OQ-4 d) | No change, no evaluation | 200 | false | `already_pasted` |
| No link: anything else | New private description-only posting | 201 | true | `stored` |

  Fingerprint (PD-5.4, I-3): `sha256(cleanedTitle + "\u0000" + cleanedCompany + "\u0000" + normalisedDescription.replace(/\s+/g, " "))`. Case kept, no Unicode normalisation. Only description-only pastes are matched, and only the same Candidate's.

- **Response body** (`pasteJobLinkResponseSchema`, strict):

```ts
{
  created: boolean,                       // true only with 201
  posting: JobPostingSummary,             // the posting now held (new id for "attached")
  descriptionOutcome: PasteDescriptionOutcome | null,  // null exactly for link-only
  applicationId: string /* uuid */ | null,             // non-null exactly with "unchanged_has_application"
  waitingReason: "cost_pause" | "checks_not_enabled" | null, // non-null exactly when posting.status === "waiting_to_be_checked"
}
```

  `PasteDescriptionOutcome` = `stored | stored_lookup_failed | attached | replaced | already_pasted | employer_page_used | unchanged_has_application`.

- **Result line per outcome** (copy deck). When `waitingReason` is set, the waiting line replaces C-PD-30/32/38: `cost_pause` → C-PD-36, `checks_not_enabled` → C-PD-37 (the `{date}` is computed client-side as C-LINK-10 does today: 1st of next month WAT).

| `descriptionOutcome` | Line | Link |
|---|---|---|
| `stored` | C-PD-30 | "View it" → `posting.id` |
| `stored_lookup_failed` | C-PD-38 | "View it" |
| `attached`, `replaced` | C-PD-32 | "View it" |
| `already_pasted` | C-PD-33 | "View it" |
| `employer_page_used` | C-PD-31 | "View it" |
| `unchanged_has_application` | C-PD-34 | C-PD-35 → `/applications/{applicationId}`; the form keeps its values |
| `null` | today's link-only behaviour | |

- **Posting status after a paste** (`posting.status`): `checking` when an evaluation was started by this request (at most one per posting, PD-5.5); `waiting_to_be_checked` during a Candidate or global cost pause or when the Candidate's postings may not be evaluated yet (D13, PD-6.3, PD-6.4); otherwise the held posting's current status. Pasted-description postings are never `not_checked` and never skipped as `unsupported_application_system` (PD-2.3). During the global pause they are evaluated as pasted links are. Poll `GET /v1/job-postings/{id}` while `checking`, as today.

- **Error responses:** `400 bad_request` (schema), `401`, `403 csrf_invalid`, `422 job_link_empty`, `422 job_link_invalid`, `422` the six field codes, `422 employer_page_unreadable`, `409 posting_still_checking`, `500 internal_error`, `503 service_unavailable`.

- **Notes:**
  - No request ever goes to the pasted link's host, to linkedin.com or to any Google host. The only outbound request a paste can cause is today's Greenhouse/Lever/Ashby public API lookup for an ATS link the Candidate does not hold (PD-1.6). Evaluation calls go to the AI provider through the existing gateway and spend ledger (PD-6.2).
  - Title and company are never extracted from the text; no AI call is made at paste time.
  - The description is never logged: log lines carry posting ids and error codes only, and request bodies are not logged on this route (PD-1.7).
  - Idempotency: concurrent identical pastes return the same posting; the loser of a race gets the `200` outcome the winner's row implies (`already_pasted`, `replaced`, `attached` or `posting_still_checking`), never a 5xx (PD-5.5, RP:252 "neither result is an error": for a description-only double click the second answer is `200 already_pasted`).
  - Accepted race (architecture): a link-only and a link-plus-description paste of the same new non-ATS link at the same moment can leave one shared and one private posting; a later link-plus-description paste resolves it through `attached`.

#### Examples, one per outcome

Request (description only):
```json
POST /v1/job-postings/links
{ "description": "Senior Frontend Engineer\n\nAbout the role ... (1,240 characters)", "title": "Senior Frontend Engineer", "company": "Paystack" }
```

`stored` (201):
```json
{ "created": true, "descriptionOutcome": "stored", "applicationId": null, "waitingReason": null,
  "posting": { "id": "8b0e…", "title": "Senior Frontend Engineer", "company": "Paystack",
    "applicationUrl": null, "applyUrl": null, "requisitionId": "pasted:8b0e…", "applicationSystem": "none",
    "applyMode": "manual", "origin": "pasted_description", "attribution": null, "status": "checking",
    "skipReason": null, "skipDetail": null, "evaluationFailure": null, "roleFamily": "senior_frontend", "rank": null,
    "unverifiedLabels": [], "match": null, "technologiesNotChecked": false, "discoveredAt": "2026-11-02T09:00:00Z",
    "postedAt": null, "postedOn": null, "postedDateKind": null, "ageDays": null, "hiddenReason": null } }
```

`stored` with a non-ATS link (201): as above with `"applicationUrl": "https://www.linkedin.com/jobs/view/4012345678"`, `"applyUrl"` the same, `"applicationSystem": "linkedin.com"` (today's `applicationSystemName`).

`stored` during a cost pause (201): `"waitingReason": "cost_pause"`, `posting.status: "waiting_to_be_checked"`. Invitee whose postings may not be evaluated: `"waitingReason": "checks_not_enabled"`.

`stored_lookup_failed` (201), link `https://boards.greenhouse.io/acme/jobs/4019999`, lookup 404:
```json
{ "created": true, "descriptionOutcome": "stored_lookup_failed", "applicationId": null, "waitingReason": null,
  "posting": { "…": "…", "applicationUrl": "https://boards.greenhouse.io/acme/jobs/4019999", "applicationSystem": "Greenhouse",
    "applyMode": "manual", "origin": "pasted_description", "status": "checking" } }
```

`attached` (200): `{ "created": false, "descriptionOutcome": "attached", "applicationId": null, "waitingReason": null, "posting": { "id": "<new id>", "origin": "pasted_description", "status": "checking", … } }`

`replaced` (200): `{ "created": false, "descriptionOutcome": "replaced", "applicationId": null, "waitingReason": null, "posting": { "id": "<same id>", "origin": "pasted_description", "status": "checking", … } }`

`already_pasted` (200): `{ "created": false, "descriptionOutcome": "already_pasted", "applicationId": null, "waitingReason": null, "posting": { "id": "<earlier id>", "status": "ranked", … } }`

`employer_page_used` (201 new / 200 held): `{ "created": true, "descriptionOutcome": "employer_page_used", "applicationId": null, "waitingReason": null, "posting": { "origin": "pasted_link", "applyMode": "automatic", "title": "Senior Frontend Engineer", "company": "Acme", "status": "checking", … } }`

`unchanged_has_application` (200): `{ "created": false, "descriptionOutcome": "unchanged_has_application", "applicationId": "3c9a…", "waitingReason": null, "posting": { … } }`

Link only (201, unchanged plus the three keys): `{ "created": true, "descriptionOutcome": null, "applicationId": null, "waitingReason": null, "posting": { "origin": "pasted_link", "status": "skipped", "skipReason": "unsupported_application_system", … } }`

Refusals:
```json
422 { "error": { "code": "job_title_required", "message": "Enter the job title.",
  "fieldErrors": [ { "field": "title", "position": null, "problem": "required" }, { "field": "company", "position": null, "problem": "required" } ] } }
422 { "error": { "code": "job_description_too_long", "message": "Over the 30,000-character limit. Shorten it to check this job.",
  "fieldErrors": [ { "field": "description", "position": null, "problem": "too_long" } ] } }
422 { "error": { "code": "company_too_long", "message": "Company is over 200 characters. Shorten it.",
  "fieldErrors": [ { "field": "company", "position": null, "problem": "too_long" } ] } }
422 { "error": { "code": "employer_page_unreadable", "message": "Eve couldn't read the employer's page. Enter the Job title and Company to use your description.",
  "fieldErrors": [ { "field": "title", "position": null, "problem": "required" }, { "field": "company", "position": null, "problem": "required" } ] } }
409 { "error": { "code": "posting_still_checking", "message": "Eve is still checking your earlier description for this job. Try again when that finishes." } }
422 { "error": { "code": "job_link_invalid", "message": "Enter a full link that starts with https:// or http://." } }
```

### `JobPostingSummary` (changed; `GET /v1/job-postings`, paste response)

- `origin`: `jobPostingOriginSchema` adds `"pasted_description"` (PD-2.1). Exhaustive maps must add it.
- `applicationUrl`, `applyUrl`: now `string (url) | null`. Null exactly for a description-only posting. The internal `urn:eve:pasted:<id>` never leaves the API. Render no outbound link when null.
- `requisitionId`: `pasted:<posting id>` for a pasted-description posting. Synthetic: hide the Requisition ID fact when `origin === "pasted_description"`.
- `applicationSystem`: `"none"` for a description-only posting; today's detected name otherwise. Hide the Application system fact when `applyUrl === null`.
- `applyMode`: always `"manual"` for `pasted_description` (database CHECK). Show the existing Manual Application badge.
- `hiddenReason`: always null for `pasted_description` (OQ-5). They are never hidden, appear on the tab of their decision (`ranked` → Ranked; `skipped`/`excluded` → Skipped by rules; All), never count in `hiddenCounts`, and carry the Pasted mark (C-PD-40) when `origin === "pasted_description"`.
- Pasted-description postings are visible to their owner only. Another Candidate gets `404 not_found` for their id on every route (PD-2.6).

### `GET /v1/job-postings/{id}` → `JobPostingDetail` (changed)

- Inherits the summary changes.
- `postingText`: the stored normalised description for a pasted-description posting. Render as plain text only (React text, `white-space: pre-wrap`/`pre-line`), never HTML or Markdown (PD-1.7).
- `applyAnyway`: always null for `pasted_description`. Never show the Apply anyway dialog for these.
- **New `pastedPrepareOffered: boolean`** (required): true exactly when `origin === "pasted_description"`, `status` is `ranked`, `skipped` or `excluded`, and `applicationId` is null. Then show "Prepare documents" with no dialog (OQ-6), and the create sends no `acknowledgement`. False for every other origin and status (`checking`, `waiting_to_be_checked`, `not_checked`, `evaluation_failed` → create action unavailable, DOC:59).
- Warning panel (PD-4.3) is built from fields already present: `status`, `skipReason` (+ the existing `reasonLine` with `match`) for skipped; each `eligibility.rules[]` whose `result === "violated"` for excluded. `unverified` rules are never named (MO:153).

### `POST /v1/applications` (changed behaviour, same shapes)

- **Auth:** session + CSRF. Body unchanged: `{ jobPostingId, acknowledgement? }`.
- For a pasted-description posting, checks in this order:
  1. Not held by the Candidate (including another Candidate's private posting) → `404 not_found`.
  2. Status `checking`, `waiting_to_be_checked`, `not_checked` or `evaluation_failed` → `409 application_not_eligible` (`This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet.`).
  3. A non-null `acknowledgement` → `409 override_not_allowed` (`This posting's reason can't be overridden. Nothing changed.`). Nothing is created; no override is ever recorded (DOC:65, PD-4.4). The web never sends one for these postings.
  4. `ranked`, `skipped` or `excluded` → created with no override: `201 { created: true, application }`. An existing Application for the requisition → `200 { created: false, application }` (PD-4.5). Never `posting_hidden`.
- The created Application is in `prepared`; document generation then runs as today (`POST /v1/applications/{id}/documents/generate`), with the existing ceiling, pause, Career Profile and contact checks. Submission state stays null.
- All other postings: unchanged (v1.24.0 rules).

### `ApplicationSummary` (changed; every route that returns it: `GET /v1/applications`, `GET /v1/applications/{id}`, `POST /v1/applications`, `GET /v1/submissions`, sample lists)

- **New `pastedDescription: boolean`** (required): the posting's origin is `pasted_description`. Show C-PD-51 "Pasted, manual only" in the Override badge slot.
- **New `manualOnly: boolean`** (required): the posting's `applyMode` is `manual`. When true, render no Queue, Make sample, Approve or Remove from queue actions. True for every pasted-description Application.
- `applicationUrl`: now `string | null`; null for a description-only paste.
- `requisitionId`: `pasted:<posting id>` for these; hide it.
- `override`: always null for these.
- `ApplicationDetail`: unchanged shape. `posting` (`{ status, hidden }`) stays as is; for the PD-4.3 warning and the employer link on the Application detail, the web reads `GET /v1/job-postings/{jobPostingId}` (already available; `404` if the Candidate no longer holds it, then no warning). C-PD-61 vs C-PD-62: `applicationUrl === null` → C-PD-62.
- Document downloads: unchanged routes and headers. For a pasted-description Application the `content-disposition` filename leaves out the requisition part (`Resume - Paystack.pdf`), so the synthetic key never appears.

### `GET /v1/documents` (changed)

- `documentsListRowSchema` gains required **`pastedDescription: boolean`** (C-PD-51 on the Documents page).

### `GET /v1/minimal-records` (changed)

- `MinimalRecord.applicationUrl`: now `string | null` (description-only Applications after detail deletion).

### `POST /v1/applications/{id}/queue`, `POST /v1/applications/{id}/sample`, `POST /v1/applications/{id}/sample/approve` (changed)

- **Auth:** session + CSRF, then the existing `ConvertedFeatureGuard` (`feature: "submission"`). Bodies and success shapes unchanged.
- Check order (r1):
  1. `401` / `403 csrf_invalid`.
  2. Non-Operator while `submission` is not converted → `409 feature_not_yet_available` with `"feature": "submission"` (message `This feature isn't available for your account yet.`), whatever the Application and whoever owns it. Nothing is read or written.
  3. Another Candidate's Application → `404 not_found` (Operator, or any Candidate after conversion).
  4. An Application whose posting has `applyMode: "manual"` → **`409 manual_application_only`**. Nothing is written: state, submission, samples, counts unchanged (PD-4.1).
- MO:207 ("another Candidate cannot queue or sample"): with the Gherkin's invitee `bola@example.com` the answer is step 2, `409 feature_not_yet_available`; with the Operator acting on another Candidate's Application it is step 3, `404 not_found`. Either way the Application stays documents ready, not queued.
  - `queue`: checked after `not_found`, before every state check.
  - `sample`: after `not_found` and `posting_hidden`, before `gate_passed`, `sample_not_allowed` and the state checks.
  - `sample/approve`: after `not_found`, before `not_a_sample` and any write.
- Not reachable from the UI (`manualOnly` hides the actions); the backend enforces it regardless.

### Backend-only behaviour (no endpoint)

- Worker claim, the pre-attempt check and the pre-click check refuse an Application whose posting is `manual`; nothing is counted toward the daily cap or the Activation Gate (PD-4.1, PD-4.2).
- Evaluation of a pasted-description posting: existing prompt, model purpose, `POSTING_TEXT_LIMIT` (30,000) and `<posting>` framing; no title pre-filter and no early preference exit (architecture "Evaluation reuse"). Results (`technologies`, `ats_skills`, `role_family`) are written to the private row only.
- Retention (PD-6.5, Gherkin r1 SAFE:236/244/254): pasted text follows the lifecycle of other posting text. It stays stored while the Candidate holds the posting, including after the retention run or "delete detailed records" turns the Application into a minimal record. Clearing that minimal record (`DELETE /v1/minimal-records/{id}`) removes the hold, and the unheld private row is deleted with its text, Eligibility results and Match evidence. There is no posting delete route, account deletion or data export in this release. No email contains `postingText` (SAFE:268).

## MSW handlers (Frontend)

Derive from the schemas; import messages from `PASTE_DESCRIPTION_ERROR_MESSAGES` / `PASTE_FIELD_MESSAGES`, and validation from `pasteFieldErrors`, `normalisePastedDescription`, `cleanPastedName`.

`POST /v1/job-postings/links`:
1. Parse with `pasteJobLinkRequestSchema`; failure → `400 bad_request`.
2. No `description` key (or blank with a non-blank `url`): today's handler, adding `descriptionOutcome: null, applicationId: null, waitingReason: null`.
3. Otherwise follow "Processing order" steps 3–5 with `namesRequired = !url || !/(boards\.greenhouse\.io|jobs\.lever\.co|jobs\.ashbyhq\.com)/.test(url)` (mock only; the web itself never decides this).
4. Scenario switches for the result: a fixture keyed by the description or link returns each outcome in "Examples", including `stored_lookup_failed` for a Greenhouse link containing `4019999`, `employer_page_unreadable` for the same link with no names, `posting_still_checking`, and `waitingReason` variants.
5. Created postings use `origin: "pasted_description"`, `applyMode: "manual"`, `requisitionId: "pasted:<id>"`, and `applicationUrl`/`applyUrl` null without a link.

`GET /v1/job-postings/{id}`: pasted fixtures with `pastedPrepareOffered` per the rule above, `applyAnyway: null`, one each for ranked, skipped (`weak_core_match`), excluded (`location`, `pay` violated; `hours` unverified), checking.

`GET /v1/applications[/{id}]`, `GET /v1/documents`: every fixture gains `pastedDescription` and `manualOnly` (false for existing fixtures); pasted fixtures set both true and `override: null`, one with `applicationUrl: null`.

`POST /v1/applications`: pasted posting with an `acknowledgement` → `409 override_not_allowed`; still-checking → `409 application_not_eligible`; else `201`.

`POST …/queue`, `…/sample`, `…/sample/approve` for a `manualOnly` fixture → `409 manual_application_only` (Operator session); for a non-Operator session the existing handler answer `409 feature_not_yet_available` (`feature: "submission"`) comes first.

## Compatibility and breaking changes for consumers

- Strict schemas gained required keys: `JobPostingDetail.pastedPrepareOffered`, `ApplicationSummary.pastedDescription`, `ApplicationSummary.manualOnly`, `documentsListRow.pastedDescription`, and the paste response's `descriptionOutcome`, `applicationId`, `waitingReason`. Every web fake and api response builder must add them.
- Nullable now: `JobPostingSummary.applicationUrl`, `applyUrl`; `ApplicationSummary.applicationUrl`; `MinimalRecord.applicationUrl`. Every consumer must handle null (no outbound link).
- `origin` gains `pasted_description`; `ApiErrorCode` gains nine members.
- `apps/api` and `apps/web` will not typecheck against v1.27.0 until the implementation tasks land; this contract task changed `packages/contracts` only.

## Known risks and trade-offs

- `requisitionId` and `applicationSystem` keep their non-null string types with synthetic values (`pasted:<id>`, `"none"`) instead of becoming nullable. Fewer breaking type changes; the cost is a client rule to hide them for pasted postings. 📌 POST-LAUNCH: make them nullable if another consumer shows them.
- The posting id changes on `attached`. Any open detail page of the old id gets 404 after the paste; the response carries the new id.
- `posting_still_checking` can surprise a Candidate who re-pastes during a slow evaluation; it is retryable and changes nothing.
- The Application detail warning needs a second request (`GET /v1/job-postings/{id}`) rather than new fields on `ApplicationDetail.posting`.
- Status 422 for the new field codes differs from the architecture outline's "400" wording (see "Why 422").

## Changelog

| Version | Date | Changes |
|---|---|---|
| v1.26.0 | 2026-11-01 | ATS scoring (PR #71; recorded here for continuity). `TailoredDocument.ats`, `match.atsFit`, `GET`/`PUT /v1/candidate-settings/ats`, `blockedReason: ats_below_minimum`. |
| v1.27.0 r1 | 2026-11-02 | CT-01, docs only: queue, sample and sample approval keep `ConvertedFeatureGuard`, so a non-Operator gets `409 feature_not_yet_available` (`feature: "submission"`) before `404 not_found` or `409 manual_application_only` while `submission` is unconverted. Retention wording follows Gherkin r1 PD-6.5 (kept while held, removed when the minimal record is cleared). No schema, field, code or message change. |
| v1.27.0 | 2026-11-02 | EPIC-0010 pasted job descriptions. `POST /v1/job-postings/links` accepts optional `description` (200 to 30,000 after normalising; raw cap 65,536), `title`, `company` (cleaned, at most 200, refused not cut); response gains `descriptionOutcome` (`stored`, `stored_lookup_failed`, `attached`, `replaced`, `already_pasted`, `employer_page_used`, `unchanged_has_application`, or null for link-only), `applicationId`, `waitingReason`. Origin `pasted_description` (Candidate-private, manual only, never hidden). `applicationUrl`/`applyUrl` nullable. `JobPostingDetail.pastedPrepareOffered`; `ApplicationSummary.pastedDescription`, `manualOnly`, nullable `applicationUrl`; `documentsListRow.pastedDescription`; nullable `MinimalRecord.applicationUrl`. `POST /v1/applications` creates from a finished pasted posting of any decision with no override (`override_not_allowed` if an acknowledgement is sent). Nine new codes: `job_description_too_short`, `job_description_too_long`, `job_title_required`, `job_title_too_long`, `company_required`, `company_too_long`, `employer_page_unreadable` (422), `posting_still_checking`, `manual_application_only` (409); `fieldErrors` widens with `pasteFieldErrorSchema`. Queue, sample and sample approval refuse manual-only Applications. Exhaustive maps over `ApiErrorCode` and `origin` must add the new members; strict schemas gained required keys. |

## Gherkin scenario coverage

Full map: `gherkin-responsibility.md` (141 scenarios, responsibility filled, test columns `pending`). No backend scenario is without an endpoint or handler.

## TL;DR for downstream agents

Contract v1.27.0 for EPIC-0010. One changed route, `POST /v1/job-postings/links`, takes optional `description`, `title`, `company` beside `url`; link-only stays byte for byte. The API normalises and bounds the description (200 to 30,000, refused not cut), cleans names (≤200, refused not cut), requires names without a link or with a non-ATS link, and answers with a `descriptionOutcome` that names every result line: `stored` (C-PD-30), `stored_lookup_failed` (C-PD-38), `attached` and `replaced` (C-PD-32), `already_pasted` (C-PD-33), `employer_page_used` (C-PD-31), `unchanged_has_application` (C-PD-34, with `applicationId`), plus `waitingReason` for C-PD-36/37. Refusals are named 422s with `fieldErrors` (six field codes and `employer_page_unreadable` for I-6) and `409 posting_still_checking`. Pasted postings have origin `pasted_description`, `applyMode: manual`, null links when description-only, synthetic `pasted:<id>` requisition, never hidden, `applyAnyway: null` and a server flag `pastedPrepareOffered`. Applications gain `pastedDescription` and `manualOnly`; create accepts ranked/skipped/excluded pasted postings with no override; queue, sample and sample approval answer `409 manual_application_only` to the Operator, while every other Candidate gets the existing `409 feature_not_yet_available` (submission guard) first, and another Candidate's Application is `404 not_found` only for callers past that guard (r1, CT-01). Schemas, helpers and messages are in `packages/contracts` (typecheck, lint and 982 tests pass). No open blockers; the 422-vs-400 status choice and the client-side hiding of synthetic requisition/system are stated decisions, not gaps.
