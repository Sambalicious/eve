# EPIC-0001 API contract handoff, slices 1 to 4

Owner: Backend Engineer. Version `v1.25.1` (EPIC-0002 B1 patch CR-B1-02: the Eligibility re-check of a queued Application runs whether or not an override is recorded, see the changelog; on v1.25.0 EPIC-0002 B1 Job Preferences: see "EPIC-0002 B1: Job Preferences in the rules (v1.25.0)"; on v1.24.0 apply anyway, bounds and consent: see "Apply anyway: bounds and consent (v1.24.0)"; on v1.23.1, v1.23.0 apply anyway and v1.22.0 EPIC-0008; earlier history follows). Earlier header: version `v1.21.0` (EPIC-0002 A2 `GET /v1/me` and `feature_not_yet_available` on v1.20.0 and v1.19.0, which are EPIC-0007 Phases 3 and 1 and are documented in `epics/active/EPIC-0007-hiring-posts/api-contract.r1.md`, on v1.18.0, which is EPIC-0006 role relevance and is documented in `epics/active/EPIC-0006-role-relevance-filter/api-contract.r1.md`; v1.17.0 slice 9 automatic 12-month expiry on v1.16.0 EPIC-0003 public request-access endpoint, on v1.15.2: the EPIC-0005 follow-ups batch 2 patch, v1.15.1 EPIC-0005 follow-ups patch, v1.15.0 EPIC-0004 SEC-006 save limit, v1.14.0 EPIC-0005 Stack posts and v1.13.1: slice 8d, the v1.13.0 Job criteria and slice 8 content; includes the `v1.5.1` package rename to `@eve/*`). Source of truth for types and schemas: `packages/contracts` (`@eve/contracts`). Import constants and schemas from that package; do not retype them.

Scope: slice 1 (health, Google sign-in, session, logout, global auth rule), slice 2 (AI provider approval, Career Profile, Approved Answers, salary answers, work authorization), slice 3 (Job Sources, the employer list, discovery, pasted links, Eligibility, Match and ranking) and slice 4 (Applications in the prepared state, Tailored Documents, contact details). Every /v1 endpoint follows the rules in "Authentication" and "Error format".

## Base URL

- One origin serves the dashboard and the API (ADR 0007: `SameSite=Lax` cookie on the dashboard's origin). The API lives under `/v1` on that origin.
- Production: `https://<PUBLIC_ORIGIN>/v1`. The host is a Candidate decision (hosting not chosen yet).
- Local with Docker Compose: `http://localhost:${API_HOST_PORT}/v1` (default port 3000). Set `PUBLIC_ORIGIN` to the origin the browser uses.
- Local with the Vite dev server: the browser must see `/v1` on the Vite origin. That needs a dev proxy from Vite to the api process (frontend responsibility, see "Notes for the Frontend Engineer").

## Authentication

Mechanism: server-side session in Postgres, identified by a random 256-bit ID in an HTTP-only cookie. The SPA never sees a Google token or the session ID.

| Item | Value |
|---|---|
| Session cookie | `__Host-ja_session`. `HttpOnly; Secure; SameSite=Lax; Path=/`, no `Domain`, no `Max-Age` (the server owns expiry). |
| Sign-in attempt cookie | `__Host-ja_signin`. Same attributes, `Max-Age=600`. Set by `start`, cleared by `callback`. |
| Idle expiry | 14 days since the last authenticated request (`SESSION_IDLE_TIMEOUT_MS`). Valid while less than 14 days have passed; expired at exactly 14 days. Every authenticated request, including `GET /v1/session`, records activity. |
| CSRF | Every state-changing request (any method other than `GET`, `HEAD`, `OPTIONS`) on a guarded route must send header `x-csrf-token` (`CSRF_HEADER`) equal to `csrfToken` from `GET /v1/session`. The token is fixed for the session's life. |
| Who can sign in | Only the Google account whose ID token `sub` equals `CANDIDATE_GOOGLE_SUB`, with `email_verified: true`. |
| Default | Every `/v1` route requires a session unless listed as public below. Public routes: `GET /v1/health`, `GET /v1/auth/google/start`, `GET /v1/auth/google/callback`. |

How the frontend gets a session:

1. Navigate the whole page (not `fetch`) to `GET /v1/auth/google/start?next=<path>`.
2. The backend redirects to Google, then Google redirects to the callback, then the backend redirects the browser to a dashboard path. On success the session cookie is set.
3. Call `GET /v1/session` with `credentials: "same-origin"` (the default for same-origin `fetch`) to confirm the session and read `csrfToken`.

There is no token refresh. Activity extends the idle window. An expired session returns `401 session_expired`.

## Common response envelope

None. Success bodies are the bare objects defined per endpoint.

## Error format

Every error from every `/v1` endpoint, including unknown routes, uses this body and nothing else:

```json
{ "error": { "code": "<ApiErrorCode>", "message": "<string>" } }
```

Schema: `apiErrorResponseSchema` (strict, no extra keys). Error bodies never carry domain data.

v1.12.0: `bad_request` from `PUT /v1/candidate-settings/job-criteria` may also carry `fieldErrors: [{ field, position, problem }]` (schema `fieldErrorSchema`). It never echoes a value. Full definition in `epics/active/EPIC-0004-settings-job-criteria/api-contract.md`.

v1.3.0: `resume_unreadable` also carries `reason` (schema `resumeRefusalReasonSchema`), which names the limit and never file content:

```json
{ "error": { "code": "resume_unreadable", "message": "Couldn't draft a Career Profile from this file.", "reason": "pages" } }
```

v1.16.0: `access_request_invalid` also carries `fields` (schema `accessRequestFieldCodeSchema`), a list of field codes in field order, email first. It never echoes a submitted value:

```json
{ "error": { "code": "access_request_invalid", "message": "Check the highlighted fields.", "fields": ["email.format", "note.too_long"] } }
```

| `reason` | Meaning | Dashboard copy |
|---|---|---|
| `pages` | PDF over 20 pages | `C-PROFILE-4a` |
| `characters` | Extracted text over 60,000 characters | `C-PROFILE-4b` |
| `docx_limits` | DOCX over 200 zip entries, 20 MB uncompressed in total, 8 MB in one entry, or a compression ratio over 100:1 for an entry over 1 MB | `C-PROFILE-4c` |
| `parse_limits` | Text extraction passed 5 s, 384 MB resident memory, or its 128 MB heap | `C-PROFILE-4d` |
| `no_text` | No usable text (under 40 characters, a scan, or a file the parsers can't read) | `C-PROFILE-4` |

No other error code carries `reason`.

| `code` | HTTP | `message` (exact) | When |
|---|---|---|---|
| `unauthenticated` | 401 | `Sign in to continue.` | No session cookie on a guarded route. |
| `session_expired` | 401 | `Your session ended. Sign in with Google again to continue where you left off.` | A session cookie the server no longer holds: idle-expired, logged out, or never issued. The row is deleted and the cookie cleared. |
| `csrf_invalid` | 403 | `The request is missing a valid CSRF token.` | State-changing request on a guarded route with a missing or wrong `x-csrf-token`. Checked after the session. |
| `not_found` | 404 | `Not found.` | Unknown route, or an id or version that does not exist. A malformed id is also 404. |
| `service_unavailable` | 503 | `The service is unavailable. Try again shortly.` | `GET /v1/health` when Postgres does not answer. v1.15.2: `POST /v1/stack-posts/alert-feeds` when a database lock wait times out, with header `Retry-After: 5`; nothing is stored. |
| `internal_error` | 500 | `Something went wrong.` | Any unhandled server error. Details go to the server log only. |
| `bad_request` | 400 | `The request is not valid.` | Malformed JSON, or a body, query or field that fails the endpoint's schema. Strict schemas: unknown keys are refused. |
| `unsupported_media_type` | 415 | `The request body type is not supported.` | A body content type the endpoint does not read (for example JSON on the resume upload). |
| `payload_too_large` | 413 | `The request body is too large.` | A JSON body over 1 MiB. |
| `ai_provider_not_approved` | 409 | `Approve Anthropic before uploading your resume.` | Resume upload before Anthropic is approved. Same text as `C-PROFILE-1`. Nothing is stored or sent. |
| `ai_provider_not_configured` | 503 | `The Anthropic API key isn't configured on the server.` | Resume upload when the server has no `ANTHROPIC_API_KEY`. |
| `resume_file_invalid` | 422 | `Upload a PDF or DOCX resume up to 5 MB.` | `C-VAL-PROFILE-1`: not a PDF or DOCX by content, empty, over 5 MB, or not in the `resume` part. |
| `resume_unreadable` | 422 | `Couldn't draft a Career Profile from this file.` | `C-PROFILE-4`: a valid PDF or DOCX with no usable text (for example a scan), or one the server refuses to parse because it breaches a parsing limit (v1.2.1, SEC-201). Limits: PDF at most 20 pages; DOCX at most 200 zip entries, 20 MB uncompressed in total, 8 MB per entry, and a compression ratio of at most 100:1 for entries over 1 MB; parsing at most 5 s and 384 MB in an isolated process. Answered within about 5 s. |
| `resume_drafting_in_progress` | 409 | `A Career Profile is already being drafted from your resume.` | Upload or draft save while drafting runs. |
| `resume_storage_unavailable` | 503 | `Couldn't save your resume on the server. Nothing was sent to Anthropic. Try again later.` | The server could not write the uploaded file (for example its storage volume is not writable). A server fault, not a problem with the file. Nothing is sent to Anthropic; the attempt shows as `drafting.status = "failed"`, `failureReason: "storage_error"`. |
| `career_profile_draft_exists` | 409 | `A draft version already exists. Approve or discard it first.` | Resume upload while a draft version exists. |
| `career_profile_fact_empty` | 422 | `Enter the fact or remove it.` | `C-VAL-PROFILE-2`: approving a draft with an empty fact. |
| `approved_answer_value_empty` | 422 | `Enter an answer.` | `C-VAL-ANS-1`. |
| `approved_answer_question_empty` | 422 | `Enter the question as the form asks it.` | `C-VAL-ANS-2`. |
| `approved_answer_exists` | 409 | `An Approved Answer for this question already exists. Edit it instead.` | A second answer for the same question. |
| `job_link_empty` | 422 | `Paste a job link.` | v1.4.0, `C-VAL-LINK-1`: `POST /v1/job-postings/links` with an empty or blank `url`. Nothing is created. |
| `job_link_invalid` | 422 | `Enter a full link that starts with https:// or http://.` | v1.4.0, `C-VAL-LINK-2`: a `url` that is not an absolute http(s) URL, or carries a user name or password. Nothing is created. |
| `job_source_not_verified` | 409 | `Verify this Job Source for permitted use before enabling it.` | v1.4.0, `C-SRC-3`: enabling a remote board that has no verification date and basis. It stays disabled. |
| `job_source_unavailable` | 409 | `This Job Source can't be enabled until the Candidate has the board's written permission.` | v1.4.0: enabling or verifying a board the orchestrator marked unavailable (Remotive: its terms section 8 require written permission). |
| `application_not_eligible` | 409 | `This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet.` | v1.5.0: `POST /v1/applications` for a posting whose status is not `ranked`. v1.23.0: only for `checking`, `waiting_to_be_checked` and `evaluation_failed`; `skipped` and `excluded` postings are accepted (apply anyway). v1.24.0: `checking`, `waiting_to_be_checked`, `not_checked` and `evaluation_failed` (AA-1.2, AA-7.3). `skipped` and `excluded` postings follow the override checks below. |
| `override_not_allowed` | 409 | `This posting's reason can't be overridden. Nothing changed.` | v1.24.0 (AA-1.2, AA-1.3, copy `C-AA-10`, deck key `api.error.override_not_allowed`): `POST /v1/applications` for a visible `skipped` or `excluded` posting whose current decision is not overridable. Nothing is created and no existing Application changes. |
| `override_acknowledgement_missing` | 409 | `Confirm the override in its dialog first. Nothing changed. Reload the page and try again.` | v1.24.0 (AA-2.1, copy `C-AA-12`, deck key `api.error.override_acknowledgement_missing`): `POST /v1/applications` for an overridable posting with no `acknowledgement`. Nothing changes. |
| `override_decision_changed` | 409 | `This posting's decision changed after you opened the dialog, so your override wasn't recorded. Review its new reason, then try again.` | v1.24.0 (AA-2.1, AA-4.2, copy `C-AA-9`, deck key `api.error.override_decision_changed`): the acknowledged decision differs from the posting's current decision, read under the Job criteria lock. Nothing is created or changed. |
| `override_application_state` | 409 | `The Application for this requisition is past the point where you can record an override. Nothing changed. Open it from Applications.` | v1.24.0 (AA-6.3, copy `C-AA-11`, deck key `api.error.override_application_state`): the requisition already has an Application that can't be marked (submission state other than none or `queued`, a sample, or details deleted). Nothing changes. |
| `sample_not_allowed` | 409 | `An Application with an override, or for a Job Posting that isn't ranked, can't be an Activation Gate sample. Nothing changed.` | v1.24.0 (AA-3.1, copy `C-AA-37`, deck key `api.error.sample_not_allowed`): `POST /v1/applications/{id}/sample` for an Application with an override recorded (applying or not, legacy included) or whose posting is not `ranked`. Nothing changes. |
| `contact_details_missing` | 409 | `Add your name to your contact details before generating documents.` | v1.5.0: `POST /v1/applications/{id}/documents/generate` before `fullName` is set. Nothing is sent to the model. |
| `document_not_available` | 404 | `This document isn't available.` | v1.5.0: downloading a document that doesn't exist or whose Application is not `documents_ready` (including blocked). |
| `reason_empty` | 422 | `Enter a reason.` | v1.6.0: sample reject or same-company decline with an empty or whitespace reason. Dashboard copy: `C-VAL-SAMPLE-1` / `C-VAL-DECLINE-1`. |
| `existing_application_company_empty` | 422 | `Enter the company.` | v1.6.0: `POST /v1/existing-applications`, checked first. |
| `existing_application_role_empty` | 422 | `Enter the role.` | v1.6.0: checked second. |
| `existing_application_url_empty` | 422 | `Enter the employer application URL.` | v1.6.0: checked third. |
| `existing_application_date_empty` | 422 | `Enter the date you applied.` | v1.6.0: checked fourth. A non-empty but malformed date or a non-http(s) URL is `400 bad_request`. |
| `gate_requirements_unmet` | 409 | `Automatic submission can't be turned on yet.` | v1.6.0: `PUT /v1/submission/automatic` `{enabled: true}` before the Activation Gate passed. Build `C-GATE-3`'s list from `GET /v1/submission/status`. |
| `not_a_sample` | 409 | `This Application isn't an Activation Gate sample awaiting review.` | v1.6.0: approve/reject on an Application that is not an awaiting sample (and not already approved/rejected). |
| `application_state_conflict` | 409 | `This Application can't do that in its current state.` | v1.6.0: a submission action that doesn't fit the current state (for example mark confirmed on a queued Application). |
| `automation_incomplete_not_requeueable` | 409 | `This Application can't go back to automatic submission. The assistant couldn't complete this form, so it won't try again. Apply yourself with the prepared documents, then mark it completed manually.` | v1.6.0: `POST …/queue` on a seventh-reason Blocked Application (`C-BLOCK-14`). |
| `posting_declined` | 409 | `You declined this posting, so it can't be approved.` | v1.6.0: same-company approve after a decline (`C-BLOCK-12d`, which adds the date from `declinedReason`'s Application). |
| `gate_passed` | 409 | `The Activation Gate has already passed, so no more samples are needed.` | v1.9.0 (SEC-507, F-QA5B-01): `POST /v1/applications/{id}/sample` after the Activation Gate passed. An Application that is already a sample answers `200` as before. |
| `alert_feeds_not_verified` | 409 | `Record the permitted-use verification for Google Alerts feeds before registering a feed.` | v1.14.0, EPIC-0005: registering an Alert feed before the Alert feed verification is recorded. No feed is fetched or stored. |
| `too_many_requests` | 429 | `Too many requests. Wait a minute, then try again.` | v1.15.0 (SEC-006, EPIC-0004): more than 10 `PUT /v1/candidate-settings/job-criteria` attempts in 60 s from one session. v1.25.0 (EPIC-0002 B1): also more than 10 `PUT /v1/me/preferences` attempts in 60 s from one session, on a separate counter. Sent with `Retry-After: <seconds>` (1 to 60). Nothing is stored or re-decided. No other route is limited. |
| `origin_forbidden` | 403 | `This request must come from the Eve page.` | v1.16.0: `POST /v1/public/access-requests` whose `Origin` is missing, `null` or not exactly `PUBLIC_ORIGIN`. Nothing is stored or counted. |
| `access_request_invalid` | 400 | `Check the highlighted fields.` | v1.16.0: `POST /v1/public/access-requests` body that fails validation, has an unknown key, is not valid JSON, or is over 4096 bytes. Carries `fields`. Nothing is stored or counted. |
| `rate_limited_ip` | 429 | `Too many requests from this network. Try again later.` | v1.16.0: per-IP limit (3 per rolling hour, 10 per rolling 24 hours, deploy settings). Sends `Retry-After` in seconds. |
| `rate_limited_global` | 429 | `Eve can't take more requests today. Try again tomorrow.` | v1.16.0: 50 accepted requests this UTC day (deploy setting). `Retry-After` is the seconds to 00:00 UTC. |
| `feature_not_yet_available` | 409 | `This feature isn't available for your account yet.` | v1.21.0 (EPIC-0002 A2): a Candidate who is not the Operator calls a route of an EPIC-0001 feature EPIC-0002 has not converted yet. Carries `feature`: `submission`, `notifications` or `spend`. The handler does not run, so nothing is read or written. |
| `preferences_stale` | 409 | `Your preferences changed in another tab. Reload to see the latest.` | v1.25.0 (EPIC-0002 B1): `PUT /v1/me/preferences` whose `baseVersion` is not the current version (including a number with no record, `null` with a record, and the loser of two first saves). Carries `currentVersion` (int, or null with no record). Nothing written or re-decided. Dashboard copy `C-PREF-CONFLICT`. |
| `timezone_change_rate_limited` | 409 | `You can change your time zone once a day.` | v1.25.0 (EPIC-0002 B1, D41): a save that changes the time zone within 24 hours of the last time zone change. The first time zone set is free. Carries `timeZoneLockedUntil`. The whole save is refused. |
| `outreach_reader_name_invalid` | 422 | `Use letters, spaces, hyphens, apostrophes and full stops, up to 40 characters.` | v1.31.0 (EPIC-0014, copy `C-OM-37`): `PUT /v1/applications/{id}/outreach/{kind}/reader-name` with a name the validator refuses (digits, `@`, brackets, a link-shaped value, a control character, or 0 or over 40 code points). Nothing is saved; the stored name stays as it was. |

Client errors (4xx) are logged at debug level only, never as errors (CR-05, SEC-006).

Both 401 responses also send `Set-Cookie: __Host-ja_session=; ...` to clear the cookie.

## Endpoints

### `GET /v1/health`

- **Auth required:** no.
- **Request body:** none. **Query parameters:** none.
- **Success response:** `200`, `HealthResponse`:
  ```json
  { "status": "ok", "database": "ok" }
  ```
- **Error responses:** `503 service_unavailable` when `select 1` against Postgres fails.
- **Notes:** for Docker and uptime checks. No side effects. Does not touch sessions.

### `GET /v1/auth/google/start`

- **Auth required:** no. Constant: `SIGN_IN_START_PATH`.
- **Called by:** a full-page navigation from the sign-in page. Never `fetch`.
- **Query parameters:**

  | Name | Type | Description |
  |---|---|---|
  | `next` | string, optional | Dashboard path to return to after sign-in, including query and hash, URL-encoded. The backend runs `toSafeReturnPath`: it keeps a same-origin path that starts with a single `/`, is at most 2048 characters, has no control characters or backslash, and is not under `/v1` or `/sign-in`. Anything else becomes `/dashboard`. |

- **Success responses (all `302`, `Cache-Control: no-store`, absolute `Location` on `PUBLIC_ORIGIN` or Google):**

  | Case | `Location` | Cookies |
  |---|---|---|
  | No active session | `https://accounts.google.com/o/oauth2/v2/auth?...` with `response_type=code`, `scope=openid email`, `code_challenge_method=S256`, `state`, `nonce`, `prompt=select_account`, `redirect_uri=<PUBLIC_ORIGIN>/v1/auth/google/callback` | Sets `__Host-ja_signin` |
  | Already signed in (active session cookie) | `<PUBLIC_ORIGIN><safe next>` | None. No second session is created. |
  | Google discovery or attempt storage failed | `<PUBLIC_ORIGIN>/sign-in?error=failed&next=<safe next>` | None |

- **Error responses:** none in JSON. Every outcome is a redirect.
- **Notes:** an expired session cookie counts as no session; its row is deleted. Abandoned attempts older than 10 minutes are purged on each start.

### `GET /v1/auth/google/callback`

- **Auth required:** no. Constant: `SIGN_IN_CALLBACK_PATH`. This is the redirect URI registered with Google. The SPA never links to it.
- **Query parameters:** set by Google (`code`, `state`, or `error`).
- **Checks, in order:** the `__Host-ja_signin` cookie must name a stored attempt younger than 10 minutes, which is consumed (deleted) so it completes at most once; a Google `error` ends the flow; otherwise openid-client exchanges the code with the PKCE verifier and client secret, and verifies the ID token signature against Google's JWKS, `iss`, `aud`, `azp`, `exp`, `iat`, `nonce`, and `state`; then `sub` must equal `CANDIDATE_GOOGLE_SUB` and `email_verified` must be `true`.
- **Responses (all `302`, `Cache-Control: no-store`; the attempt cookie is always cleared):**

  | Case | `Location` | Session | Maps to |
  |---|---|---|---|
  | Bound account accepted | `<PUBLIC_ORIGIN><next from the attempt>` | New `__Host-ja_session`. Any session cookie the browser sent is ended first. | Home or the requested page |
  | Google `error=access_denied` (cancelled) | `/sign-in?error=cancelled&next=<next>` | None | `C-AUTH-1` |
  | Any other Google error, missing/expired/replayed attempt, `state` mismatch, token exchange failure, or ID token check failure | `/sign-in?error=failed&next=<next>` (`next` is `/dashboard` when the attempt is missing) | None | `C-AUTH-1` |
  | Another Google account, or the bound `sub` without a verified email | `/sign-in?error=account_refused&email=<email>&next=<next>` | None | `C-AUTH-3` |

  `email` is present only when Google marked it verified. Without it, the page uses the `C-AUTH-3` variant that omits the address.
- **Notes:** logs record the outcome class and error code only, never tokens, codes, or the email.

### `GET /v1/session`

- **Auth required:** yes. Constant: `SESSION_PATH`.
- **Request body:** none. **Query parameters:** none.
- **Success response:** `200`, `Cache-Control: no-store`, `SessionResponse`:
  ```json
  { "csrfToken": "<base64url, 43 characters>" }
  ```
  Schema `sessionResponseSchema` is strict. No identity fields: no PRD story or scenario asks the dashboard to show the Google account.
- **Error responses:** `401 unauthenticated` (no cookie), `401 session_expired` (cookie the server no longer holds).
- **Notes:** records activity, so it extends the 14-day idle window. Use it as the route guard's "am I signed in" check and to load the CSRF token.

### `POST /v1/auth/logout`

- **Auth required:** yes, plus `x-csrf-token`. Constant: `LOGOUT_PATH`.
- **Request body:** none.
- **Success response:** `204`, no body. Deletes the session row and clears `__Host-ja_session`.
- **Error responses:** `401 unauthenticated`, `401 session_expired`, `403 csrf_invalid`.
- **Notes:** after logout the cookie is cleared, so a repeat call returns `401 unauthenticated` (or `401 session_expired` if a client replays the old cookie). Design spec F0 marks a "Sign out" item 📌 POST-LAUNCH, so the UI need not call this in slice 1. It exists for session hygiene and the security review.

### `GET /v1/ai-provider`

- **Auth required:** yes. Constant: `AI_PROVIDER_PATH`. `cache-control: no-store`.
- **Success response:** `200`, `aiProviderResponseSchema`:

```json
{
  "provider": "anthropic",
  "name": "Anthropic",
  "terms": {
    "checkedOn": "2026-10-16",
    "trainingLine": "Training: Anthropic doesn't train on API inputs and outputs by default. Thumbs-up or thumbs-down feedback is kept for 5 years and may be used.",
    "retentionLine": "Retention: inputs and outputs are deleted within 30 days, except content flagged under Anthropic's Usage Policy, which can be kept up to 2 years.",
    "whatsSentLine": "What's sent: your resume, Career Profile, Approved Answers and Job Posting analysis that includes career data. Nothing goes to Anthropic until you approve.",
    "trainingTermsUrl": "https://privacy.anthropic.com/en/articles/7996868-is-my-data-used-for-model-training",
    "retentionTermsUrl": "https://privacy.anthropic.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data"
  },
  "approval": null
}
```

- `approval` after approving: `{ "approvedAt": "<ISO>", "termsCheckedOn": "2026-10-16", "trainingLine", "retentionLine", "whatsSentLine" }`, the lines recorded at approval.
- **Notes:** the backend serves the terms summary and its checked date (resolves the design-spec gap on `C-AI-3`/`C-AI-4`). The same text is exported as `ANTHROPIC_TERMS`. The API key is never returned; there is no endpoint to set it (it comes from `ANTHROPIC_API_KEY` on the server).

### `POST /v1/ai-provider/approval`

- **Auth required:** yes, plus `x-csrf-token`. Constant: `AI_PROVIDER_APPROVAL_PATH`.
- **Request body:** `approveAiProviderRequestSchema`: `{ "termsCheckedOn": "2026-10-16" }`. Any other date or any extra key is `400 bad_request` (a stale dashboard cannot approve terms it did not show).
- **Success response:** `200`, same body as `GET /v1/ai-provider` with `approval` set. Approving again keeps the first record.
- **Error responses:** `400`, `401`, `403`, and (v1.21.0, EPIC-0002 A2) `404 not_found` for anyone but the Operator: the approval is installation-wide, so nothing is recorded. Slice C replaces it with a per-Candidate approval.
- **Notes:** send it only after the `C-CONFIRM-15` dialog is confirmed. Cancelling sends nothing, so nothing is recorded.

### `GET /v1/career-profile`

- **Auth required:** yes. Constant: `CAREER_PROFILE_PATH`. `cache-control: no-store`.
- **Success response:** `200`, `careerProfileResponseSchema`:

```json
{
  "inUse": { "version": 1, "status": "approved", "source": "resume", "createdAt": "…", "approvedAt": "…", "droppedFactCount": 0,
             "sections": [ { "id": "…", "kind": "experience", "title": "Senior Frontend Engineer", "organization": "Brightwave Ltd", "period": "2021-2024",
                             "sourceQuote": "Brightwave Ltd, Senior Frontend Engineer, 2021-2024",
                             "facts": [ { "id": "…", "text": "Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024", "sourceQuote": "Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024" } ] } ] },
  "draft": null,
  "drafting": null,
  "history": [ { "version": 1, "status": "approved", "source": "resume", "createdAt": "…", "approvedAt": "…" } ]
}
```

- `inUse`: the approved version new Tailored Documents use (`C-PROFILE-5`, `C-PROFILE-7`). `draft`: the one draft, if any (`C-PROFILE-3`, `C-PROFILE-6`). `history`: every version, newest first, status `draft` / `approved` / `replaced`.
- `drafting`: `{ status: "drafting" | "failed", filename, startedAt, failureReason }` while a resume is being drafted (`C-PROFILE-2`) or after the latest attempt failed (`C-PROFILE-4`, "Try again" = upload again). `failureReason` is one of `not_approved`, `not_configured`, `provider_error`, `invalid_output`, `no_verified_facts`, `timed_out`, `storage_error` (v1.2.0: the server could not store the file, and Anthropic was not called), `draft_exists` (v1.3.0: Anthropic answered, but a draft version was saved meanwhile; that draft is kept). Copy (design-spec.r3.md): `storage_error` → `C-PROFILE-10` + `C-PROFILE-10a`; `provider_error`, `timed_out` → `C-PROFILE-11`; `not_configured` → `C-PROFILE-12`; `not_approved` → `C-PROFILE-1`; `invalid_output`, `no_verified_facts` and any other value → `C-PROFILE-4e`. Poll this endpoint (for example every 2 s) while `status` is `drafting`. Resolves the design-spec drafting/failure gap.
- `sourceQuote` on a fact or section is the resume text it came from. `null` means the Candidate wrote or edited it. Show a section's quote beside its heading and a fact's quote beside the fact (`C-PROFILE-Q1`); `null` shows `C-PROFILE-Q2`.
- `droppedFactCount` (v1.3.0) counts every drafted fact the backend removed, for either reason: its quote is not in the resume, or its text names a number, date, title, employer or proper noun its quote doesn't contain. A section heading is checked the same way (its title, employer and dates against the section quote); a dropped heading drops all its facts, and each one is counted. Rephrasing is allowed. The check is backend code; see `apps/api/src/career-profile/claim-check.ts` for the normalisation rules. Show `C-PROFILE-23` when it is above 0.

### `GET /v1/career-profile/versions/{version}`

- **Auth required:** yes. Helper: `careerProfileVersionPath(n)`.
- **Success response:** `200`, `careerProfileVersionSchema` (read-only view for "Version history" and "Career Profile version {n}" links).
- **Error responses:** `401`, `404` (unknown or malformed version).

### `POST /v1/career-profile/resume`

- **Auth required:** yes, plus `x-csrf-token`. Constant: `CAREER_PROFILE_RESUME_PATH`.
- **Request body:** `multipart/form-data` with exactly one part named `resume` (`RESUME_FILE_FIELD`) holding a PDF or DOCX up to 5 MB (`RESUME_MAX_BYTES`). Do not set `Content-Type` yourself; let the browser add the boundary. No other fields.
- **Success response:** `202`, `careerProfileResponseSchema` with `drafting.status = "drafting"`. Drafting runs in the background; poll `GET /v1/career-profile`.
- **Error responses:** `409 ai_provider_not_approved`, `503 ai_provider_not_configured`, `503 resume_storage_unavailable`, `409 career_profile_draft_exists`, `409 resume_drafting_in_progress`, `415 unsupported_media_type`, `422 resume_file_invalid`, `422 resume_unreadable`, `401`, `403`.
- **Notes:** the type is decided from the file's bytes, not its name or `Content-Type`. Text is extracted in a separate process with time and memory limits (v1.2.1), so a hostile file gets `422 resume_unreadable` within about 5 s and the rest of the API keeps answering. Approval is checked before the file is read, so nothing is stored or sent when Anthropic is not approved. Disable the drop zone and show `C-PROFILE-1` when `GET /v1/ai-provider` has `approval: null`. Only the resume text goes to Anthropic.

### `PUT /v1/career-profile/draft`

- **Auth required:** yes, plus `x-csrf-token`. Constant: `CAREER_PROFILE_DRAFT_PATH`.
- **Request body:** `saveCareerProfileDraftRequestSchema`: the full list of sections and facts as they should be. Send `id` for existing sections and facts; omit it for new ones. Omitted facts are removed. Fact text may be empty here (max 1000 chars); approval refuses it.
- **Success response:** `200`, `careerProfileVersionSchema` of the draft. With no draft, creates version n+1 from the version in use ("Save draft"). With a draft, replaces its content (one draft at a time, no new version).
- **Error responses:** `400`, `409 resume_drafting_in_progress`, `401`, `403`.
- **Notes:** works without Anthropic approval and sends nothing to a provider. Editing a fact's text clears its `sourceQuote`.

### `POST /v1/career-profile/draft/approve`

- **Auth required:** yes, plus `x-csrf-token`. Constant: `CAREER_PROFILE_DRAFT_APPROVE_PATH`.
- **Request body:** `{ "version": <draft version> }` (`approveCareerProfileDraftRequestSchema`). Send after `C-CONFIRM-1` (version 1) or `C-CONFIRM-16` (later versions).
- **Success response:** `200`, `careerProfileResponseSchema`. The draft becomes `approved`; the previous approved version becomes `replaced`.
- **Error responses:** `422 career_profile_fact_empty` (draft unchanged), `404` (no draft with that version), `400`, `401`, `403`.

### `DELETE /v1/career-profile/draft?version={n}`

- **Auth required:** yes, plus `x-csrf-token`.
- **Success response:** `204`. Deletes the draft (`C-CONFIRM-17`); the approved version stays in use. `version` is optional; when given it must match the draft.
- **Error responses:** `404`, `400`, `401`, `403`.

### `GET /v1/approved-answers`

- **Auth required:** yes. Constant: `APPROVED_ANSWERS_PATH`.
- **Success response:** `200`, `{ "answers": ApprovedAnswer[] }` (`approvedAnswersResponseSchema`). Empty list on a new installation (`C-ANS-1`).
- `ApprovedAnswer` is one of:
  - `{ id, group: "standard", topic: "notice_period" | "start_date" | "skill_years" | "profile_links" | "relocation_willingness", skill: string | null, value, updatedAt }` (`skill` only for `skill_years`)
  - `{ id, group: "sensitive", topic: "demographic" | "disability" | "veteran_status", value, updatedAt }`
  - `{ id, group: "custom", question, value, updatedAt }`

### `POST /v1/approved-answers`

- **Auth required:** yes, plus `x-csrf-token`.
- **Request body:** `createApprovedAnswerRequestSchema`, for example `{ "group": "standard", "topic": "skill_years", "skill": "React", "value": "7" }`. Values are trimmed and stored as entered (max 2000 chars). `skill` is required for `skill_years` and refused elsewhere.
- **Success response:** `201`, the `ApprovedAnswer`.
- **Error responses:** `422 approved_answer_value_empty`, `422 approved_answer_question_empty`, `409 approved_answer_exists` (same topic, same skill, or the same custom question ignoring case and spaces), `400`, `401`, `403`.

### `PATCH /v1/approved-answers/{id}` and `DELETE /v1/approved-answers/{id}`

- **Auth required:** yes, plus `x-csrf-token`. Helper: `approvedAnswerPath(id)`.
- **PATCH body:** `{ "value": "2 weeks" }`. `200` with the updated answer. Topic and question cannot change; delete and re-create instead.
- **DELETE:** `204` (after `Delete this Approved Answer?`).
- **Error responses:** `404`, `422 approved_answer_value_empty`, `400`, `401`, `403`.

### `GET /v1/salary` and the three salary cards

- **Auth required:** yes (writes need `x-csrf-token`). Constants: `SALARY_PATH`, `GROSS_SALARY_POLICY_PATH`, `CURRENT_SALARY_PATH`, `PREFERRED_NET_PAY_PATH`.
- **GET response:** `200`, `salaryResponseSchema`:

```json
{
  "grossSalaryPolicy": { "amount": 48000, "currency": "USD", "period": "year", "display": "USD 48,000 per year" },
  "currentSalary": null,
  "preferredNetPay": { "amount": 5000, "currency": "USD", "period": "month_net", "display": "USD 5,000 per month net" }
}
```

- `PUT /v1/salary/gross-salary-policy` and `PUT /v1/salary/current-salary`: body `{ "amount": 48000, "currency": "USD", "period": "year" | "month" }` (`currency` defaults to `USD`; amount is a JSON number greater than 0, with at most 2 decimals, and at most 100,000,000: `SALARY_AMOUNT_MAX`, `isValidSalaryAmount`). v1.3.0: the decimal check is exact, so every cent value is accepted (0.07, 0.29 and 4800.10 used to be refused). A refused amount is `400 bad_request` and the card keeps its previous value. `PUT /v1/salary/preferred-net-pay`: body `{ "amount": 5000, "currency": "USD" }`; the period is always `month_net`. Each returns `200` with the full salary response. `DELETE` on each path clears that card and returns the full salary response.
- **Notes:** the net preference is stored apart from gross figures and has its own period value, so it can never be read as, or written into, a gross figure (AC 1.4). A gross request with `period: "month_net"` is `400`.

### `GET /v1/candidate-settings` and `PUT /v1/candidate-settings/work-authorization`

- **Auth required:** yes (PUT needs `x-csrf-token`). Constants: `CANDIDATE_SETTINGS_PATH`, `WORK_AUTHORIZATION_PATH`.
- **GET response:** `200`, `{ "workAuthorization": "none outside Nigeria" }` until changed (`DEFAULT_WORK_AUTHORIZATION`).
- **PUT body:** `{ "workAuthorization": "Nigeria and Canada" }` (1 to 200 chars after trimming). `200` with the new value.

### Slice 3: Job Sources, discovery, Eligibility and Match (v1.4.0)

Schemas and path constants live in `packages/contracts/src/discovery.ts`: `JOB_SOURCES_PATH`, `EMPLOYER_LIST_APPROVE_PATH`, `JOB_POSTINGS_PATH`, `JOB_POSTING_LINKS_PATH`, `ELIGIBILITY_SETTINGS_PATH`. Every route below needs a session; every non-GET also needs `x-csrf-token`. Unauthenticated calls get `401` and the handler does not run (`discovery.feature` "An unauthenticated request cannot submit a pasted link": nothing is created). Every response sends `cache-control: no-store`.

#### `GET /v1/job-sources`

- **Auth required:** yes.
- **Success:** `200`, `JobSourcesResponse` (`jobSourcesResponseSchema`):
  ```json
  {
    "employerList": {
      "status": "draft",
      "approvedAt": null,
      "companies": [
        { "id": "uuid", "position": 1, "company": "Railway", "applicationSystem": "ashby", "boardToken": "railway",
          "boardUrl": "https://api.ashbyhq.com/posting-api/job-board/railway?includeCompensation=true", "flag": null, "note": null }
      ]
    },
    "remoteBoards": [
      { "key": "himalayas", "name": "Himalayas", "order": 1, "verifiedOn": "2026-10-19", "verificationBasis": "Terms clauses 30A and 113 ...",
        "enabled": false, "available": true, "unavailableReason": null, "attributionName": "Himalayas", "attributionUrl": "https://himalayas.app" }
    ],
    "scheduledDiscoveryOn": false
  }
  ```
- `employerList.companies`: the 28 researched companies in researched order (`position`). `flag: "crypto"` marks Phantom, Consensys and Coinbase for the Candidate's decision at approval; `note` is a short research note or null. `boardUrl` is the public API URL the backend reads (show it as text, `C-SRC-5` card).
- `employerList.status`: `draft` until approved, then `approved` with `approvedAt`. `C-SRC-6` or `C-SRC-7` (`{n}` is `companies.length`).
- `remoteBoards`: always four, in the AC 1.9 order (`order` 1 to 4: Himalayas, Remote OK, Remotive, We Work Remotely). `verifiedOn`/`verificationBasis` feed `C-SRC-2` or `C-SRC-4`. `available: false` (Remotive) means the board cannot be enabled or verified until the Candidate has written permission; show `unavailableReason`, and do not offer the Enabled switch.
- `scheduledDiscoveryOn`: false until the employer list is approved. Home shows `C-SRC-8` while false and "Next discovery: 08:00 WAT" when true.
- **Errors:** `401`.

#### `POST /v1/job-sources/employer-list/approve`

- **Auth required:** yes, with `x-csrf-token`. **Body:** none (an empty JSON object is accepted).
- **Success:** `200`, `JobSourcesResponse` with `employerList.status: "approved"` and `scheduledDiscoveryOn: true`. Toast `C-SRC-9`.
- **Idempotent:** approving again returns `200` and keeps the first `approvedAt`.
- **Side effect:** the worker's 08:00 Africa/Lagos `discovery.daily` run starts reading the listed boards from the next 08:00. The list's companies cannot be edited through the API in v1.4.0.
- **Errors:** `401`, `403 csrf_invalid`.

#### `PUT /v1/job-sources/remote-boards/{key}/verification`

- **Auth required:** yes, with `x-csrf-token`. `key`: `himalayas`, `remoteok`, `remotive`, `weworkremotely`; anything else is `404 not_found`.
- **Body:** `VerifyJobSourceRequest` `{ "verifiedOn": "2026-10-17", "basis": "Terms of service section 4 permits automated access" }`. `verifiedOn` is a `YYYY-MM-DD` date; `basis` is 1 to 2,000 characters after trimming. Both required (Mark verified dialog).
- **Success:** `200`, `JobSourcesResponse`.
- **Errors:** `400 bad_request` (missing or invalid field, unknown key), `404 not_found`, `409 job_source_unavailable` (Remotive), `401`, `403`.

#### `PUT /v1/job-sources/remote-boards/{key}/enabled`

- **Auth required:** yes, with `x-csrf-token`.
- **Body:** `{ "enabled": true }`.
- **Success:** `200`, `JobSourcesResponse`.
- **Errors:** `409 job_source_not_verified` (`C-SRC-3`, board stays disabled), `409 job_source_unavailable`, `404 not_found`, `400`, `401`, `403`. Disabling always succeeds.
- **Note:** the database also refuses an enabled board that is unverified or unavailable.

#### `GET /v1/job-postings` (v1.12.0, slice 8: paging and the Posting filter)

- **Auth required:** yes (the Candidate's dashboard session). No CSRF header (GET). Without a session: `401 unauthenticated`; with a session the server no longer holds: `401 session_expired`. Nothing else is returned, including no count and no cursor.
- **Schemas:** `jobPostingsQuerySchema`, `jobPostingsResponseSchema`, `jobPostingSummarySchema`, `roleFamilySchema`; helper `jobPostingsPath({ tab, families, keyword, limit, cursor })`; constants `JOB_POSTINGS_DEFAULT_LIMIT` (25), `JOB_POSTINGS_MAX_LIMIT` (100), `JOB_POSTINGS_CURSOR_MAX_LENGTH` (1024), `POSTING_KEYWORD_MAX_LENGTH` (100). All from `@eve/contracts`.

**Query parameters.** Strict: any other parameter is `400 bad_request` (`page`, `offset`, `sort`, `family`, `q`, ...). Each parameter may appear at most once; a repeated parameter (`families=a&families=b`, `limit=1&limit=2`) is `400`.

| Name | Type | Default | Rules |
|---|---|---|---|
| `tab` | `ranked` \| `skipped` \| `all` | `all` | Exact lower-case value; anything else is `400`. `ranked`: status `ranked`. `skipped`: statuses `excluded` and `skipped`. `all`: every status. (The web's own default tab is Ranked; the API default stays `all`, D8-19.) |
| `limit` | integer text | `25` | Canonical positive integer 1 to 100: matches `^[1-9][0-9]{0,2}$` and is at most 100. `0`, `101`, `-1`, `2.5`, `25.0`, `1e2`, `025`, `+5`, ` 5`, `ten`, empty: `400`. May change between pages. |
| `families` | comma-separated role family keys | none | One parameter, comma-separated, no spaces: `families=backend,mobile`. Each item must be an exact key of `roleFamilySchema` (case-sensitive). An empty item (`backend,`, `,backend`, `backend,,mobile`), a space (`backend, mobile`) or an unknown key is `400`. A repeated key counts once. `families=` (empty value) means no family filter. Order does not matter. |
| `keyword` | string | none | Trimmed of leading and trailing whitespace. Empty or whitespace-only means no keyword. Longer than 100 UTF-16 code units after trimming (JavaScript `.length`, the unit `maxlength` counts) is `400`; exactly 100 is accepted. v1.12.1: a keyword containing a C0 control character other than whitespace (U+0000 to U+0008, U+000E to U+001F) or DEL (U+007F), anywhere including the trimmed ends, is `400`. Tab, line feed, vertical tab, form feed and carriage return are whitespace (trimmed, and one space inside). v1.13.1: a keyword that is empty after `foldForKeywords` (only zero-width, format, bidi, variation-selector or combining characters, with or without whitespace, for example `keyword=%E2%80%8B`, `%C2%AD` or `%CC%81`) is no keyword: the response, `totalCount` and cursor binding equal the request without `keyword`, untitled postings included. A control character is still `400`, invisible characters or not. Schemas: `postingKeywordSchema` (length and control characters) and `keywordFoldsToEmpty` (the no-keyword rule; the web's URL parser must use the same function). |
| `cursor` | string | none | The `nextCursor` of the previous page, unchanged. 1 to 1,024 characters; `cursor=` (empty) or longer is `400`. Valid only with the same `tab` and the same normalised filter (see "Cursor"). v1.13.1, narrowed by EPIC-0002 A1 (architecture r4 C40): a cursor whose position timestamp lies outside 1970-01-01T00:00:00Z to 2200-01-01T00:00:00Z (both inclusive) is `400`, even with a valid MAC, and so is one whose timestamp is not a decimal integer (for example `abc`, `1.5`, `1e5`, `-`, `--1`, `12 34`). |

**Success:** `200`, `JobPostingsResponse`:

```json
{
  "postings": [JobPostingSummary, ...],
  "waitingToBeCheckedCount": 2,
  "nextCursor": "eyJ2IjoxLCJiIjoi...In0.mJ3k...Q",
  "totalCount": 1204
}
```

| Field | Type | Meaning |
|---|---|---|
| `postings` | `JobPostingSummary[]`, at most `limit` | One page, in the tab's order (below). Fields are exactly the pre-slice-8 summary fields; only `roleFamily` gains values. |
| `nextCursor` | non-empty string or `null` | Opaque. Pass it back as `cursor` to get the next page. `null` on the last page, including when the matching postings fit on one page or there are none. Never parse it. |
| `totalCount` | non-negative int | Exact number of postings matching the tab and the Posting filter at the moment this page was served. Not capped, never an estimate. The same on every page while the data does not change. Use an unfiltered `tab=all&limit=1` request to ask "does any posting exist at all" (first-run check). |
| `waitingToBeCheckedCount` | non-negative int | Every posting with status `waiting_to_be_checked`, whatever the tab, filter or cursor (`C-LINK-11`). |
| `criteriaEmptyState` | boolean | v1.13.0 (EPIC-0004 AC 6.3). Computed over all postings; ignores the tab, the Posting filter and the cursor. See the EPIC-0004 handoff. |

**Order.**

- `ranked`: the Role Preference order `rankPostings` gives, the same order submission and the Activation Gate samples use: tier (senior frontend and hands-on technical lead; then fullstack and product engineering; then backend, mobile, DevOps and platform, people management, other), then Match coverage (covered / total, highest first; no Match or a zero total counts as 0), then employer-board postings before remote-board and pasted ones, then earlier `discoveredAt` (to the millisecond), then `id` ascending.
- `skipped` and `all`: newest `discoveredAt` first, then `id` ascending.
- The concatenation of all pages is the order of one unpaged list.

**`rank`.** A posting's 1-based position among **all** ranked postings in the order above, computed when the page is served. It is the submission order. The tab, the family filter and the keyword never renumber it, so a filtered Ranked list shows gaps (ranks 1, 4, 9) and the same posting has the same rank in every view and in `GET /v1/job-postings/{id}`. A ranked posting on the All tab carries its rank; non-ranked postings carry `rank: null`. Under a filter on the Ranked tab, ranks strictly increase down the list for stable data.

**Posting filter.** The tab, `families` and `keyword` are ANDed.

- `families`: any-of on the stored `roleFamily`. A posting with `roleFamily: null` (checking, waiting, evaluation failed, or skipped by a pre-filter) never matches a family filter, and is listed when no family filter is set.
- `keyword`: case-, accent- and whitespace-insensitive substring of the **title only** (never company or description). Both sides are folded the way the classifier folds (`foldForKeywords`: Unicode NFKD, marks removed, Unicode dashes as `-`, runs of whitespace as one space, lower case, dotted initialisms undotted). `developpeur`, `Développeur` and `DÉVELOPPEUR` all match "Développeur Frontend Senior"; `lead   engineer` matches "Lead Engineer"; `front` matches "Senior Front-End Engineer". `%`, `_` and `\` are ordinary characters: `100%` matches "100% Remote Frontend Engineer" and not "100 Remote Engineers". A posting with a null or empty title never matches a keyword. A keyword that folds to empty is no keyword (v1.13.1). Fold backfill rule: `job_posting.title_folded` is stored at ingestion and the keyword is folded at request time, so any change to `foldForKeywords` ships a migration that recomputes `title_folded` for every titled row.

**Cursor.**

- Keyset, not offset: the cursor marks the position after the last row of the page (that row's sort key), so later pages are "rows that sort after this one and match now".
- Bound to the tab and the **normalised** filter: the family set (deduplicated, order ignored) and the **folded** keyword. So `families=mobile,backend` and `families=backend,mobile,backend` share cursors, and so do `keyword=react`, `keyword=  react  `, `keyword=REACT` and `keyword=Réact`. Any other tab, family set or keyword (including dropping or adding the filter, or `reac` for `react`) is `400 bad_request`; it is never silently restarted (D8-7). `limit` is not bound.
- Tamper-evident: an HMAC-SHA-256 over the payload, keyed by a key derived (HKDF, own label) from a server secret. A cursor the server did not issue, a truncated or edited cursor (any single character), a forged payload naming another tab or position, an empty `cursor=` or one over 1,024 characters, and (v1.13.1) a validly signed cursor whose timestamp lies outside year 0001 to 9999 or is not a decimal integer, is `400 bad_request`, rejected by the codec before any SQL runs, never a `500`, never postings from another tab or in another order. Cursors stay valid across an api restart; they do not expire. A cursor is not a credential: it works only with a session.
- The client must treat a `400` on a "Load more" request as "restart this view from page 1" (design addendum, failure flow step 4).

**Consistency between pages (D8-3).** Guaranteed:

1. Stable data: following `nextCursor` to the end returns every matching posting exactly once, for every tab, every `limit` 1 to 100 and every filter, and the number of postings returned equals `totalCount`.
2. A posting whose sort key did not change and that still matches appears at most once across loaded pages and is not skipped, even if its status changed (for example `checking` to `ranked` on the All tab).
3. A posting that leaves the tab or stops matching is not returned by later pages.
4. A new or newly matching posting that sorts after the cursor appears in a later page in its place.

Not guaranteed:

5. A new or newly matching posting that sorts before the cursor is not shown in later pages; it appears on reload. On Skipped and All every newly discovered posting is newest, so it always lands before the cursor.
6. `rank` values across loaded pages stay continuous when the ranking changed between loads: a ranked posting arriving before the cursor shifts later ranks up by one; one leaving shifts them down by one. Rows themselves follow 1 to 4.
7. `totalCount` reflects the moment each page was served, so it can change between pages.

The client should still drop a repeated `id` (8W.9) as a backstop.

**Errors.**

| Status | `code` | When |
|---|---|---|
| 400 | `bad_request` | Unknown or repeated parameter; bad `tab`, `limit`, `families` or `keyword` (including a control character in `keyword`, v1.12.1); any cursor the server did not issue for exactly this tab and normalised filter, or (v1.13.1) whose timestamp is outside year 0001 to 9999 or not a decimal integer. Body: `{ "error": { "code": "bad_request", "message": "The request is not valid." } }`, no postings. |
| 401 | `unauthenticated` | No session cookie. |
| 401 | `session_expired` | A session the server no longer holds. |
| 500 | `internal_error` | v1.13.1: also when the api's statement timeout (5 s) cancels a query. Body: `{ "error": { "code": "internal_error", "message": "Something went wrong." } }`. The server logs only the SQLSTATE (`Database error 57014`), never the SQL or its parameters. A retry is safe (the request has no side effects). |

**Notes.**

- Side effects: none. Listing never changes any posting's status, skip reason, Eligibility, Match, role family or rank, and never changes what or when the assistant submits (8F.9).
- Cost: each request runs one page query, one exact count, and one window over the ranked postings for global ranks. At single-Candidate volume (tens of thousands of rows) this is milliseconds; indexes `job_posting_newest_idx` and `job_posting_status_newest_idx` serve the newest-first tabs. The keyword is a `strpos` over a stored folded title, so no keyword can produce a pattern scan or a different plan; PF-53's budget (a wildcard-only keyword takes at most twice the time of `zzzz`) is kept and tested. v1.13.1: every query on the api's pool runs under `statement_timeout` 5 s (a per-process connection setting, D8d-4), about two orders of magnitude above the slowest measured list query (about 50 ms at 60,000 postings). A stored rank is backlog.
- No rate limit beyond the global session guard.
- The 500-row cap of v1.4.0 is gone.

**Role families (`roleFamilySchema`, display order and labels, PRD 8R.7):**

| Key | Label | Tier |
|---|---|---|
| `senior_frontend` | Senior frontend | 1 |
| `technical_lead` | Hands-on technical lead | 1 |
| `fullstack` | Fullstack | 2 |
| `product_engineering` | Product engineering | 2 |
| `backend` | Backend | 3 (v1.12.0) |
| `mobile` | Mobile | 3 (v1.12.0) |
| `devops_platform` | DevOps and platform | 3 (v1.12.0) |
| `people_management` | People management | 3 |
| `other` | Other | 3 |

The classifier keeps its first five rules and their order; `mobile`, `backend` and `devops_platform` are decided after them from the title only, so React Native titles stay `senior_frontend` (D8-11). Stored `other` rows were relabelled by migration 0011 with no rank change.

**`JobPostingSummary`** (`jobPostingSummarySchema`), unchanged apart from `roleFamily`:

| Field | Type | Notes |
|---|---|---|
| `id` | uuid | |
| `title`, `company` | string or null | null for a pasted link the backend could not read |
| `applicationUrl`, `requisitionId` | string | The requisition key (AC 3.2). |
| `applicationSystem` | string | `Greenhouse`, `Lever`, `Ashby`, or a detected name. `C-SKIP-3` `{system}`. |
| `applyUrl` | url | Where "Apply" starts. For Himalayas this is the API's `applicationLink`. |
| `applyMode` | `automatic` or `manual` | |
| `origin` | `employer_board`, `remote_board`, `pasted_link` | |
| `attribution` | `{ name, url }` or null | Remote boards only; show "via {name}" as a followed link. |
| `status` | `checking`, `waiting_to_be_checked`, `ranked`, `excluded`, `skipped`, `evaluation_failed` | |
| `skipReason` | `unsupported_application_system`, `not_software_role`, `violated_rule`, `uncovered_mandatory_prerequisite`, `weak_core_match`, `no_core_responsibilities`, `technology_mismatch` (v1.13.0), or null | |
| `skipDetail` | string or null | |
| `evaluationFailure` | `not_approved`, `not_configured`, `provider_error`, `invalid_output`, `timed_out`, `no_career_profile`, `posting_unavailable`, or null | |
| `roleFamily` | one of the nine keys above, or null | v1.12.0 adds `backend`, `mobile`, `devops_platform`. Exhaustive maps over it must add them. |
| `rank` | positive int or null | Global rank (above). |
| `unverifiedLabels` | rule names | |
| `match` | `{ coveredCount, totalCount }` or null | |
| `discoveredAt` | ISO datetime | |

**Examples.**

- First Ranked page, filtered: `GET /v1/job-postings?tab=ranked&families=backend,mobile&keyword=react` (25 rows).
- Next page: `GET /v1/job-postings?tab=ranked&families=backend,mobile&keyword=react&cursor=<nextCursor>`.
- First-run check: `GET /v1/job-postings?tab=all&limit=1`, read `totalCount`.

#### `GET /v1/job-postings/{id}`

- **Auth required:** yes. A malformed or unknown id is `404 not_found`.
- **Success:** `200`, `JobPostingDetail`: every summary field (v1.12.0: `rank` is the same global rank as in the list), plus:
  - `postingText`: the stored posting text (untrusted; render as text, never HTML).
  - `employmentType`: `direct`, `employer_of_record`, `contract`, or null (AC 4.8).
  - `eligibility`: null until evaluated, else `{ arrangement: "remote"|"relocation"|"onsite", relocationCountry, rules, normalizedMonthlyMaxUsd, fxRateDate, evaluatedAt }`. `rules` is five entries in the order location, sponsorship, pay, hours, industry (v1.25.0, D44: seven, adding seniority and employment_type after industry, for results stored from B1): `{ rule, result: "met"|"unverified"|"violated"|"not_applicable", quote }`. `quote` null means "The posting doesn't say." Sponsorship on a remote posting is `not_applicable` with `quote: null` (`C-ELIG-1`). `normalizedMonthlyMaxUsd` is a 2-decimal string such as `"2000.27"` ("Normalized: USD 2,000.27 per month gross"), or null when pay is undisclosed or in a currency the rate table lacks. `fxRateDate` is the rate table's date for non-USD pay.
  - `match`: null until evaluated, else `{ verdict: "strong"|"weak", weakReason: "unmet_mandatory"|"coverage_below_threshold"|"no_core_responsibilities"|null, coveredCount, totalCount, thresholdPercent, careerProfileVersion, coreResponsibilities, mandatoryPrerequisites, niceToHave }`. Each item is `{ text, factId, factText }`; `factId: null` is "Not covered". `thresholdPercent` is the minimum core Match this stored decision used (v1.12.0: the Candidate's Job criteria, 70 by default) for `C-MATCH-1` and `C-MATCH-4`. Coverage percent for `C-MATCH-2` is `floor(coveredCount * 100 / totalCount)`, computed by the dashboard for display only; the verdict is the backend's. `weakReason` picks `C-MATCH-3`, `C-MATCH-4` or `C-MATCH-5`.
- **Errors:** `401`, `404`.

#### `POST /v1/job-postings/links`

- **Auth required:** yes, with `x-csrf-token`.
- **Body:** `{ "url": "https://jobs.lever.co/globex/abc-123" }` (at most 2,048 characters). A body without a string `url` is `400 bad_request`.
- **Success:**
  - `201`, `{ "created": true, "posting": JobPostingSummary }`: stored. Toast `C-LINK-1` (or the pause variants). The posting's status is `checking` while the evaluation runs in the background, `waiting_to_be_checked` during the cost pause, or `skipped` at once for an unsupported Application System or a non-software title. Poll `GET /v1/job-postings/{id}` while `checking`.
  - `200`, `{ "created": false, "posting": JobPostingSummary }`: the link resolves to a stored Job Posting (`C-LINK-2`, link "View it" to `posting.id`). Nothing is fetched or evaluated. Tracking parameters, `www.`, a trailing slash and `/apply` are ignored when matching.
- **Errors:** `422 job_link_empty` (`C-VAL-LINK-1`), `422 job_link_invalid` (`C-VAL-LINK-2`), `400`, `401`, `403`.
- **Notes:** Greenhouse, Lever and Ashby links are read through their public APIs, never the job page. Other links are stored as Manual Application candidates (`C-SKIP-3`). The evaluation is one metered Anthropic call behind the provider approval; with no approval or no approved Career Profile the posting becomes `evaluation_failed` with the reason and nothing is sent. During the global pause only, links are evaluated as usual (r3).

#### `GET /v1/eligibility-settings` and `PUT /v1/eligibility-settings`

> v1.25.0 (EPIC-0002 B1): the `PUT` is removed (`404 not_found` for everyone) and the `GET` stays. See "EPIC-0002 B1" below.

- **Auth required:** yes (PUT needs `x-csrf-token`).
- **GET:** `200`, `{ "hoursCutoff": "23:00", "hoursTimeZone": "Africa/Lagos" }`.
- **PUT body:** the same shape, strict. `hoursCutoff` is `HH:MM` 24-hour; `hoursTimeZone` is an IANA zone. `200` with the stored values. Applies to evaluations after the change (AC 4.6).
- **Errors:** `400 bad_request` (bad time, unknown zone, or any extra key such as `matchThreshold`; since v1.12.0 the minimum core Match is set through `PUT /v1/candidate-settings/job-criteria`), `401`, `403`.

#### Backend-only behaviour (no endpoint)

- **Scheduled discovery:** pg-boss queue `discovery.daily`, singleton policy, cron `0 8 * * *` in `Africa/Lagos`. Each run does nothing while the global pause is on or until the employer list is approved; otherwise it reads each listed employer board and each enabled, verified, available remote board at most once per Africa/Lagos day, with backoff on 429 and 5xx, and queues `evaluate.posting` for new postings.
- **Match threshold:** superseded in v1.12.0 (EPIC-0004). The minimum core Match is the Candidate's Job criteria (`GET`/`PUT /v1/candidate-settings/job-criteria`). `evaluation_setting.match_threshold` remains in the database for rollback only and is read by no code after migration 0011. Posting text and model output still cannot change the threshold.
- **Pay:** monthly gross maximum in USD; yearly / 12, hourly x 40 x 52 / 12; non-USD at the fixed ECB rate table dated 2026-10-16 in `apps/api/src/discovery/fx-rates.ts`. Floor USD 2,000.00.

### Slice 4: Applications and Tailored Documents (v1.5.0)

Schemas and path helpers live in `packages/contracts/src/documents.ts`: `APPLICATIONS_PATH`, `applicationPath(id)`, `applicationDocumentsGeneratePath(id)`, `documentDownloadPath(id, kind, format)`, `DOCUMENTS_PATH`, `CANDIDATE_CONTACT_PATH`. Every route needs a session; every non-GET also needs `x-csrf-token`. Unauthenticated calls get `401` and nothing runs (`tailored-documents.feature` "An unauthenticated request cannot download a Tailored Document"). JSON responses send `cache-control: no-store`. The MVP has one Candidate, so a signed-in session owns every Application.

#### `GET /v1/candidate-settings/contact` and `PUT /v1/candidate-settings/contact`

- **Body / response:** `CandidateContact` `{ "fullName": "Ada Okafor", "lines": ["Lagos, Nigeria", "ada@example.com", "+234 800 000 0000"] }`. `fullName` 1 to 120 characters after trimming; `lines` 0 to 4 entries of 1 to 120 characters. GET returns `{ "fullName": "", "lines": [] }` until set.
- **Use:** the name and lines head every resume and cover letter. They are inserted by the backend after generation and are never sent to the model.
- **Errors:** `400 bad_request`, `401`, `403`.

#### `POST /v1/applications`

- **Body:** `{ "jobPostingId": "uuid" }`.
- **Success:** `201 { "created": true, "application": ApplicationSummary }` in state `prepared`; `200 { "created": false, "application": … }` when the requisition already has an Application (one per application URL + requisition ID; CONTEXT "never apply twice").
- **Errors:** `409 application_not_eligible` (the posting is `checking`, `waiting_to_be_checked` or `evaluation_failed`), `404 not_found`, `400`, `401`, `403`.
- **v1.24.0 supersedes the v1.23.0 bullet below.** The request gains `acknowledgement`, the refusals and their order change, and the override is bound to a stored decision. Read "Apply anyway: bounds and consent (v1.24.0)" for this route; the bullet is history.
- **Apply anyway (v1.23.0, superseded):** a `ranked`, `skipped` or `excluded` posting becomes an Application. One created from a skipped or excluded posting is stored as a Candidate override (`application.candidate_override_at`); automatic submission accepts its skipped or excluded posting instead of dropping it as `posting_closed`. It is still dropped if the posting later becomes `evaluation_failed` (for example, no longer available) or hidden. A hidden posting is refused with `409 posting_hidden` before this check.

#### `GET /v1/applications` and `GET /v1/applications/{id}`

- **List:** `200 { "applications": ApplicationSummary[] }`, newest first, at most 500.
- **Detail:** `200 ApplicationDetail` = summary + `documents: TailoredDocument[]`. A malformed or unknown id is `404 not_found`.
- `ApplicationSummary` (`applicationSummarySchema`):

  | Field | Type | Notes |
  |---|---|---|
  | `id`, `jobPostingId` | uuid | |
  | `company`, `roleTitle` | string or null | Copied from the posting. |
  | `requisitionId`, `applicationUrl` | string | The requisition key. |
  | `state` | `prepared`, `generating`, `documents_ready`, `documents_blocked`, `documents_failed` | Poll the detail while `generating`. |
  | `careerProfileVersion` | int or null | "Career Profile version {n}" in the header (AC 5.1 r2). Set once generation reads the approved version. |
  | `blockedDocument` | `resume`, `cover_letter` or null | With `documents_blocked`: `C-DOC-3` `{resume or cover letter}`. |
  | `blockedClaim` | string or null | With `documents_blocked`: the document line with the unsourced claim, for the optional `C-DOC-3` line `Claim: "{claim}"`. Closes the design-spec contract gap. |
  | `blockedClaimCause` | string or null, optional | v1.30.0. With `documents_blocked`: why the paragraph was blocked. A bounded string, today one of `unsupported_terms`, `number_order`, `no_fact`, `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`; clients treat any other value as unknown. The api leaves the key out when null. |
  | `blockedClaimTerms` | string[] or null, optional | v1.30.0. At most 20 strings of 1 to 120 units, as written in the paragraph. Only for the first three causes (`unsupported_terms`, `number_order`, `no_fact`). |
  | `blockedClaimMoreTerms` | integer ≥ 0 or null, optional | v1.30.0. How many flagged terms are not in `blockedClaimTerms` (past the first 20, or longer than 120 units). Sent with the terms. |
  | `failure` | `not_approved`, `not_configured`, `provider_error`, `invalid_output`, `timed_out`, `no_career_profile`, `render_check_failed`, `storage_error`, `interrupted`, or null | With `documents_failed`. v1.5.1: `storage_error` means the files could not be written (permissions, disk full; the model call succeeded and was metered); `interrupted` means the api restarted mid-generation (rows left in `generating` are reset at api startup). Both are retryable with `POST …/documents/generate`. |
  | `coverLetterStatus` | `not_submitted`, `uploaded`, `no_field` | Always `not_submitted` in v1.5.0. Slice 5 sets `uploaded` (`C-DOC-1`) or `no_field` (`C-DOC-2`). |
  | `createdAt`, `updatedAt` | ISO datetime | |
- `TailoredDocument`: `{ kind: "resume"|"cover_letter", careerProfileVersion, createdAt, pdfUrl, docxUrl, previewText: string[] }`. `pdfUrl`/`docxUrl` are same-origin `/v1/...` paths. `previewText` is the rendered text in reading order (contact header first), for an accessible text preview alongside the inline PDF. Only documents that passed validation are listed; a blocked document has no entry and no download.

#### `POST /v1/applications/{id}/documents/generate`

- **Body:** none. Generates or regenerates both documents.
- **Success:** `202 ApplicationSummary`, usually in `generating`. The work runs in the background; poll `GET /v1/applications/{id}`. If a generation is already running, the current summary is returned and nothing new starts.
- **Behaviour:** one metered Anthropic call (`ai_call.purpose = "tailored_documents"`) behind the provider approval. Only the approved Career Profile version's facts are sent, each with its ID; contact details are not. Emphasis themes (from scratch to production, speeding up delivery, mentoring) are offered to the model only when facts support them. Every line must cite fact IDs and every skill, number, date, title, employer and qualification in it must appear in those facts; otherwise the document is blocked (`documents_blocked`, earlier documents removed) and the Application does not proceed. Passing documents are rendered to PDF and DOCX (one column; headings Summary, Experience, Skills, Education), the PDF text is extracted and compared with the source, and files are stored owner-only.
- **Errors:** `409 contact_details_missing` (no `fullName` set; nothing is sent), `404 not_found`, `401`, `403`.

#### `GET /v1/applications/{id}/documents/{resume|cover-letter}.{pdf|docx}`

- **Success:** `200` with the file. Headers: `content-type: application/pdf` or `application/vnd.openxmlformats-officedocument.wordprocessingml.document`; `content-disposition: attachment; filename="Resume - Acme Payments - R-1042.pdf"` (ASCII only); `x-content-type-options: nosniff`; `cache-control: private, no-store`; `content-security-policy: sandbox; default-src 'none'`. For an inline preview, fetch the PDF and show it from a `blob:` URL.
- **Errors:** `404 document_not_available` (no document, or the Application is not `documents_ready`, including blocked), `404 not_found` (bad id or file name), `401`.

#### `GET /v1/documents`

- **Success:** `200 { "rows": [ { applicationId, company, roleTitle, requisitionId, coverLetterStatus, resume, coverLetter } ] }`. `resume`/`coverLetter` are `TailoredDocument` without `previewText`, or null. Only Applications with at least one document appear; an empty list is `C-DOC-4`.
- **Errors:** `401`.

### Slice 5: submission, Activation Gate, daily cap, existing applications (v1.6.0)

Schemas: `packages/contracts/src/submission.ts`. Every route needs the session; POST/PUT need `x-csrf-token`. Single Candidate: being signed in is ownership. Path ids that aren't UUIDs give `404 not_found`. Every action locks the Application row, so a double click or two tabs apply one decision and the second request returns the current state with 200.

#### `GET /v1/submission/status`
- **Success:** `200 SubmissionStatus`: `automaticEnabled`, `gatePassedAt` (ISO or null; the gate passes once and never un-passes), `careerProfileApproved`, `existingApplicationsCompletedAt`, `countingSamples` (samples that reached Confirmed or Uncertain Submission and were not later marked not submitted), `requiredSamples` (5), `todayWatDay`, `todayCount` (automatic submit_claimed/submitting/confirmed counted against today's WAT day; can exceed 5 after a late confirmation, `C-CAP-7`), `cap` (5), `queuedForTomorrow`, `globalPaused`.

#### `PUT /v1/submission/automatic`
- **Body:** `{ enabled: boolean }`. **Success:** `200 SubmissionStatus`. **Errors:** `409 gate_requirements_unmet` when enabling before the gate passed; `400`.

#### `GET /v1/applications/{id}/submission`
- **Success:** `200 Submission`: `state` (null, `queued`, `submit_claimed`, `submitting`, `confirmed`, `uncertain`, `blocked`, `manual`, `not_submitted`, `declined`), `kind` (`automatic` | `sample` | null), `attemptNumber` (2 = the fresh attempt after "not submitted": `C-UNC-8`, `C-CONFIRM-8a`), `submittedAt`, `submittedWatDay`, `evidence` (`{kind: confirmation_page | application_id | marked_confirmed, text, observedAt}` or null), `captchaAfterSubmit` (`C-UNC-5`), `blockedReason` (the nine AC 7.2 reasons; `automation_incomplete` is the seventh), `blockedSubReason` (`budget` | `redirect` | `submit_attempt` | `value_mismatch` | null: `C-BLOCK-10a`..`10d`), `blockedDetail` (the full detail line, quoting the form's label, never an answer value), `blockedAt`, `queuedForWatDay` (`C-CAP-3`), `sample` (`{state: awaiting_review | approved | rejected, rejectReason, counts}` or null), `declinedReason`, `manualCompletedAt`. Closes the design-spec contract gaps for the fresh attempt, the seventh-reason sub-reason and the CAPTCHA note. **Errors:** `404`.
- `ApplicationSummary.coverLetterStatus` now reports `uploaded` or `no_field` after a submission (`C-DOC-1`/`C-DOC-2`).

#### `POST /v1/applications/{id}/sample`
- Makes a `documents_ready` Application an Activation Gate sample awaiting review, only before the gate passes. **Success:** `200 Submission`. Idempotent: an Application that is already a sample answers `200`. **Errors:** `404`, `409 gate_passed` (v1.9.0: the gate has passed, no new sample), `409 application_state_conflict`.

#### `POST /v1/applications/{id}/sample/approve`
- Approval records the Candidate's decision and hands the sample to the worker, which owns the browser (v1.8.0, F-QA5-01). The worker submits it at once, under every rule except the automatic cap; it never counts against today's automatic count (AC 2.2). **Success:** `200 SampleResult` `{ result: pending | confirmed | uncertain | blocked | excluded | duplicate | held | not_submitted, alreadyDone, countingSamples, gatePassedAt }` (`C-SAMPLE-1`..`5`, `C-SAMPLE-9`/`10`, `C-SAMPLE-13`). **Errors:** `404`, `409 not_a_sample`.
  - `pending`: the approval is recorded and the sample is queued for the worker. Show "Submitting…" and poll `GET /v1/applications/{id}/submission` (every 2 s is enough) until either `state` is an outcome (`confirmed`, `uncertain`, `blocked`, or `not_submitted` for a duplicate requisition; keep polling through `submit_claimed` and `submitting`) or `state` is null and `sample.state` is `awaiting_review` again. The second case means nothing was sent: automation was paused or no browser was available when the worker ran. Show `C-SAMPLE-13`; the sample can be approved again. `GET /v1/submission/status` gives the new `countingSamples` and `gatePassedAt`.
  - `excluded`: the posting violates an Eligibility rule; decided at approval, nothing queued.
  - `not_submitted`: automation was paused at approval. Nothing was recorded or queued, and the sample stays awaiting review (`C-SAMPLE-13`, paused text).
  - A second approval (double click, second tab) queues nothing and returns the current result with `alreadyDone: true`: `pending` while the worker has not finished, otherwise the outcome (`duplicate` for a refused duplicate requisition).
  - The worker runs one sample at a time (pg-boss queue `submission.sample`, one job per Application, no retries). If the worker stops before it claims the sample, the sample goes back to awaiting review when the worker starts again.

#### `POST /v1/applications/{id}/sample/reject`
- **Body:** `{ reason: string }` (trimmed, 1..500). **Success:** `200 Submission`; nothing submitted. **Errors:** `422 reason_empty`, `400`, `404`, `409 not_a_sample`.

#### `POST /v1/applications/{id}/queue`
- Puts a `documents_ready` non-sample Application, or a Blocked Application whose missing Approved Answer was added (`C-BLOCK-9`), in the automatic queue. **Success:** `200 Submission`. **Errors:** `409 automation_incomplete_not_requeueable` (seventh reason, `C-BLOCK-14`), `409 application_state_conflict`, `404`.

#### `POST /v1/applications/{id}/mark-confirmed`
- Uncertain -> Confirmed with `evidence.kind = marked_confirmed`; counts against its submission day. **Success:** `200 Submission` (already confirmed: unchanged). **Errors:** `409 application_state_conflict`, `404`.

#### `POST /v1/applications/{id}/mark-not-submitted`
- Uncertain automatic first attempt -> `queued` (one fresh attempt, `attemptNumber` becomes 2 when it runs). Second attempt, or a sample -> `not_submitted` (a sample stops counting and gets no further attempt, AC 2.6). Already confirmed: unchanged, `state: confirmed` (`C-UNC-4`). **Success:** `200 Submission`. **Errors:** `409 application_state_conflict`, `404`.

#### `POST /v1/applications/{id}/manual-complete`
- Blocked -> Manual Application (never counts). Idempotent. **Errors:** `409 application_state_conflict`, `404`.

#### `POST /v1/applications/{id}/same-company/approve` and `…/same-company/decline`
- Approve: a `same_company_review` hold -> `queued`. Decline body `{ reason }`: -> `declined` with the reason; a second decline keeps the first reason. **Errors:** `409 posting_declined` (approve after decline), `422 reason_empty`, `409 application_state_conflict`, `404`.

#### `GET /v1/existing-applications`, `POST /v1/existing-applications`, `POST /v1/existing-applications/complete`
- GET: `200 { applications: ExistingApplication[], completedAt }` (at most 1,000, oldest first).
- POST body `{ company, roleTitle, applicationUrl, requisitionId?: string | null, appliedOn: "YYYY-MM-DD" }`: `201 { created: true, application }`; the same URL + requisition again is `200 { created: false, application }` (`C-EXIST-3`). **Errors:** the four `existing_application_*_empty` codes in field order, `400`.
- complete: records the step's completion time once and checks the gate. `200 ExistingApplicationsResponse`.

#### `GET /v1/submissions?view=blocked|uncertain|held|attention` (v1.6.1)
- One request for the dashboard lists, so the web does not fetch `…/submission` per Application. `blocked`: Blocked Applications except same-company holds; `uncertain`: Uncertain Submissions; `held`: same-company review holds (`blockedReason: same_company_review`); `attention`: all three.
- **Success:** `200 SubmissionListResponse` `{ rows: [{ application: ApplicationSummary, submission: Submission }] }`, newest block/submit time first, at most 500. Path constant `SUBMISSIONS_PATH`, helper `submissionsPath(view)`, schemas `submissionListViewSchema`, `submissionListResponseSchema`. An empty list is `{ rows: [] }`.
- **Errors:** `400 bad_request` (missing or unknown `view`), `401`.

#### Submission evidence and the browser (v1.6.1, no contract change)
- A real submission needs the worker's Playwright MCP browser, enabled only with `SUBMISSION_BROWSER_ENABLED=1` (off by default; ADR 0008). The api process never has a browser. Since v1.8.0, `sample/approve` hands the sample to the worker; without a browser the worker returns it to awaiting review.
- Pre-submit and post-submit evidence (snapshot and screenshot files) are recorded server-side; the API exposes the parsed `evidence` only.
- Form agent: when an AI provider is approved, a required free question with no matching Approved Answer may be filled by the form agent with an Approved Answer chosen by key; a field it leaves empty is `missing_approved_answer`, and an agent that runs out of steps or time gives `automation_incomplete` with `blockedSubReason: budget`.

#### Activation Gate samples, dashboard counts, sample form answers (v1.7.0)

FE5-B1. Schemas: `packages/contracts/src/submission.ts`.

##### `POST /v1/samples/prepare`
- Before the gate passes, makes eligible, strong-Match, ranked, automatic-mode Applications with ready documents into samples awaiting review, best-ranked first (the shared ranking), one per company, skipping recorded existing applications and any company with another active or sampled Application. Adds only as many as five still needs, counting samples that count, samples awaiting review and approved samples still in flight. Serialised: two calls at once add the needed samples once. The worker's 09:00 `submission.daily` job runs the same step first.
- **Success:** `200 PrepareSamplesResult` `{ created, stoppedBy: gate_passed | paused | career_profile_not_approved | no_candidates | null }`. `no_candidates`: fewer eligible Applications than needed (`C-EMPTY-1`). **Errors:** `401`, `403 csrf_invalid`.
- `POST /v1/applications/{id}/sample` stays for a single Application.

##### `GET /v1/samples?state=awaiting_review|approved|rejected`
- One request per tab (design F2 step 2). **Success:** `200 SamplesResponse` `{ rows: [{ application: ApplicationSummary, submission: Submission, applicationSystem, match: { coveredCount, totalCount } | null, unverifiedLabels: RuleName[] }] }`, last change first, at most 500. Helper `samplesPath(state)`. **Errors:** `400 bad_request` (missing or unknown `state`), `401`.

##### `GET /v1/submissions/summary`
- Home's Needs you list and the sidebar badges in one request (replaces the per-Application `…/submission` reads). **Success:** `200 SubmissionSummary` `{ samples: { awaitingReview, approved, rejected }, blocked (excludes same-company holds), held, uncertain }`. **Errors:** `401`.

##### `GET /v1/applications/{id}/form-answers`
- What the form will receive (AC 2.1, `C-SAMPLE-14`..`17`). The worker reads a sample's form once without filling or clicking, and stores only its controls (label, kind, required, options). The api plans the answers from those controls with the same backend answer assignment the submission uses, from the Candidate's current Approved Answers, salary answers and settings, so adding an Approved Answer changes the plan without a new read.
- **Success:** `200 FormAnswersResponse` `{ available, readAt, answers: [{ question, source, value, redacted, blockedReason }] }`, in form order. `available: false` with `answers: []` until the form was read (no browser, or not read yet). `source`: `approved_answer_standard | approved_answer_custom | approved_answer_skill | approved_answer_sensitive | salary_gross_policy | salary_current | settings_contact | settings_location | settings_work_authorization | rule_sponsorship | document_resume | document_cover_letter | missing`. `value` is null for documents, for `missing`, and when `redacted` (every sensitive answer: the value never leaves the backend, `C-SAMPLE-16`). `missing` rows carry the Blocked reason they would get (`missing_approved_answer`, `declaration`, `assessment`, `personal_data_request`): show "No Approved Answer" and `C-SAMPLE-8` for `missing_approved_answer`. Optional questions with no answer are not listed because nothing is filled into them. An empty `answers` with `available: true` is `C-SAMPLE-17`.
- **Errors:** `404 not_found`, `401`.

##### New `Submission` fields
- `blockedQuestion`: with `blockedReason: missing_approved_answer`, the question exactly as the form asked it (pre-fill the Custom question, `C-BLOCK-1`); null for every other reason. Cleared when the Application is queued again.
- `markedNotSubmittedAt`: when the Candidate last marked an Uncertain Submission not submitted (`C-UNC-6`, `C-UNC-10`, `C-SAMPLE-12`).
- `declinedAt`: when the same-company review was declined; a second decline keeps the first date (`C-BLOCK-12a`, `C-BLOCK-12d`, `C-BLOCK-13`).
- Applications that changed before v1.7.0 have these as null.

### Slice 6: notifications (v1.10.0)

Emails are sent by the worker (outbox sender), not by any endpoint. The dashboard reads one status endpoint for the Home alert `C-NOTIFY-1`. Gmail settings are server environment only (`GMAIL_SMTP_USER`, `GMAIL_SMTP_APP_PASSWORD`, `NOTIFY_TO`, in the worker); no endpoint accepts or returns them (AC 7.6).

#### `GET /v1/notifications/status`
- **Auth required:** yes (global session guard). `cache-control: no-store`. Helper: `NOTIFICATION_STATUS_PATH`.
- **Success response:** `200`, `notificationStatusSchema`:

  | Field | Type | Use |
  |---|---|---|
  | `senderConfigured` | boolean | True when the worker started with all three Gmail settings. False: emails wait (`pendingCount`) and nothing is sent. Never includes the address or app password. |
  | `pendingCount` | int ≥ 0 | Emails waiting for a first send or a retry. |
  | `latestFailure` | object or null | The latest email that failed every attempt (5 attempts over about 81 minutes). Null when none failed, or once any later email was sent. Show `C-NOTIFY-1` only when non-null. |
  | `latestFailure.failedAt` | ISO datetime | `{time WAT}` in `C-NOTIFY-1`. |
  | `latestFailure.emailType` | `confirmed_submission`, `blocked_application`, `daily_summary` | `{email type}`: "Confirmed Submission", "Blocked Application", "daily summary". `cost pause` arrives with slice 7. |
  | `latestFailure.applicationId` | uuid or null | "See what wasn't sent" opens `/applications/{applicationId}` for the two Application emails. |
  | `latestFailure.watDay` | ISO date or null | Set for `daily_summary`; "See what wasn't sent" opens `/dashboard` (the summary has no page of its own). |
- **Error responses:** `401 unauthenticated` / `401 session_expired` (envelope only).
- **Notes:** one small query set, no list. Polling with the Home page is fine. A failed send never resubmits or changes an Application (AC 6.15, 7.7), so no Application field changes with it.

#### Email links (AC 7.4)
Emails link only to dashboard routes: `/applications/{id}#resume`, `#cover-letter`, `#answers` (E1), `/applications/{id}` (E2), `/blocked`, `/uncertain`, `/dashboard` (E3). Each needs sign-in; the SPA keeps the hash through `/sign-in?next=` (existing `toSafeReturnPath`). No email carries a signed link, an attachment, an Approved Answer value or document text.

### Every other `/v1` route (later slices)

- **Auth required:** yes, enforced by a global guard. A new controller is protected without opting in; only `@Public()` opts out.
- Unauthenticated: `401 unauthenticated` or `401 session_expired`, error envelope only, and the handler does not run, so no state changes. This is the backend behaviour behind every "An unauthenticated request cannot ..." and "Unauthenticated requests receive no data" scenario.
- State-changing methods also need `x-csrf-token`, else `403 csrf_invalid` with the handler not run.


### Slice 7: cost ceiling, pauses, deletion, Outcomes (v1.11.0)

Money is a two-decimal USD string, rounded up to the cent. All routes need a session; state-changing routes need the CSRF header.

`GET /v1/controls` (`CONTROLS_PATH`, `controlsSchema`)
- `globalPaused`, `globalPausedAt` (the first time it was turned on; null when off).
- `costPause`: null when off, else `{ pausedAt, month, resumesAt, nextAction, nextActionEstimate }`. `resumesAt` is 00:00 WAT on the 1st of next month (C-COST-1, C-COST-4). `nextAction` is one of `discovery run`, `document generation`, `Eligibility and Match check`, `form filling`, `Career Profile drafting`, or null when the pause came from settled spend going over. Set only by the backend.
- `spend`: `{ month, spent, ceiling, defaultCeiling, raised, maxCeiling: "100.00", canRaise, percentUsed, byCategory: { hosting, ai, browser, discovery, email } }`. `spent` counts settled actual cost plus reservations in flight. Hosting (default USD 24.00) accrues when the month is first used. Use `percentUsed >= 80` for C-COST-3, `raised` for C-COST-5, and `canRaise: false` for C-COST-9.

`PUT /v1/controls/global-pause` `{ paused: boolean }` -> `200 Controls`
- Turning it on twice keeps the first `globalPausedAt`. Turning it off clears only the global pause. The cost pause and the Activation Gate are unchanged (global-pause.feature). **Errors:** `400`, `401`, `403 csrf_invalid`.

`PUT /v1/controls/ceiling` `{ month: "YYYY-MM-01", ceiling: "<typed text>" }` -> `200 RaiseCeilingResponse`
- `{ result: "raised", controls, costPauseCleared }`: the current WAT month only, at most USD 100.00, and it lasts to the end of the month. `costPauseCleared` is true when the new ceiling leaves room for the refused action (C-COST-8 vs C-COST-10).
- `{ result: "refused", refusal, message }`: validation in C-VAL-COST order 1, 2, 4, 5, 3, first match wins. `refusal` is `ceiling_empty` (1), `ceiling_invalid` (2), `ceiling_above_limit` (4), `ceiling_not_above_spend` (5) or `ceiling_not_above_current` (3), and `message` is the exact C-VAL-COST text with amounts filled in. A refusal is a `200`, not an error code, so `ApiErrorCode` is unchanged.
- **Errors:** `400` (body, or a month other than the current WAT month), `401`, `403 csrf_invalid`.

Gateway, pause and cost effects without a new endpoint
- Document generation refused or stopped by either pause is not a failure. The call is aborted within 5 s of a global pause, well inside AC 10.1's minute. The Application returns to `documents_ready` when its earlier documents are still stored, else to `prepared`, with `failure: null`, and the dashboard shows the pause from `GET /v1/controls`. `ResumeDrafting.failureReason` gains `cost_paused` (the web's drafting copy has a default branch for later values).
- A posting check refused by the cost ceiling is not a failure: the posting stays `waiting_to_be_checked` and is queued again by the worker once the cost pause ends.
- A submission refused by either pause, before or during the attempt, releases the claim (back to `queued`, nothing submitted). A form-agent cap (USD 0.03 per attempt, USD 5 a month) blocks with `automation_incomplete` / `budget`.
- `NotificationStatus.costPauseEmailFailedAt` (optional, nullable): when the cost-pause email (E4) failed every attempt. It shows C-NOTIFY-1 with "cost pause" and links to `/settings#cost`. `latestFailure` keeps its three email types.

Manual Outcomes (`records.ts`)
- `GET /v1/applications/{id}/outcomes` -> `{ outcomes: Outcome[] }`, oldest first. `POST` `{ type }` -> `201 Outcome`. `PATCH /v1/outcomes/{id}` `{ type }` -> `200 Outcome`: only the type changes and `excerpt` is kept. `type`: `confirmation`, `rejection`, `interview_invitation`, `request_for_action`. `source` is always `candidate` ("Recorded by you"). **Errors:** `400`, `401`, `403`, `404`, `409 application_state_conflict` (details deleted).

Deleting detailed records (AC 10.3, 10.4)
- `POST /v1/applications/delete-details` `{ applicationIds: uuid[1..100] }` -> `200 { deletedCount }`. This deletes the Tailored Documents (and their files), the stored form read, Outcomes, notification rows and submission events, and clears the detailed fields. Already-deleted Applications are not counted, so it is idempotent. **Errors:** `400`, `401`, `403`, `404` (any unknown ID; nothing deleted), `409 application_state_conflict` (an attempt in flight, or documents being generated; nothing deleted).
- The Application row stays as the minimal record and keeps blocking a second Application for the requisition. `ApplicationSummary.detailsDeletedAt` (optional, nullable) is set; `documents` is empty and `roleTitle` is null. A deleted Application can't be generated, submitted or given Outcomes (`409`).
- `GET /v1/minimal-records` -> `{ records: [{ applicationId, company, applicationUrl, requisitionId, createdAt, detailsDeletedAt, finalStatus }] }`. `finalStatus`: the latest Outcome type, else the submission state, else the documents state, captured at deletion.
- `DELETE /v1/minimal-records/{id}` -> `204`: removes the record so the requisition can be found again (C-CONFIRM-13). **Errors:** `401`, `403`, `404`, `409` (details not deleted).

Form answers (CR5E-01)
- `FormAnswer.manualOnly?: true` marks a missing row that no Approved Answer can fill (a work question read from the page). Offer only the Manual Application path for it.
### Slice 8: Job Postings paging, Posting filter, role families (v1.12.0)

- `GET /v1/job-postings` gains `limit`, `cursor`, `families`, `keyword` and returns `nextCursor` and `totalCount`; the 500-row cap is gone. Full contract in the slice 3 section above.
- `roleFamilySchema` gains `backend`, `mobile`, `devops_platform` (last tier). `GET /v1/job-postings/{id}` and `POST /v1/job-postings/links` carry them too.
- Backend-only, no contract change: the pre-filter skips sales, pre-sales, support, customer success, customer, solutions and field (applications) engineer titles with `not_software_role`, and matches "hr" and "human resources" as whole words (saved only by "engineer" or "developer"). It runs only when a posting is first stored; stored postings keep their status.
- Migration `0011-postings-paging-filter`: adds `job_posting.title_folded`, keyset indexes, and relabels stored `other` rows to the new families (no AI, no status or rank change, idempotent).
- No new `ApiErrorCode`.

### Slice 8d: Job Postings follow-ups (v1.13.1)

- `keyword`: a keyword that is empty after `foldForKeywords` is no keyword. New export `keywordFoldsToEmpty(keyword)`, and `foldForKeywords` itself, from `@eve/contracts`; `jobPostingsQuerySchema` and `jobPostingsPath` use it. The web's postings URL parser must use the same function so the page and the API agree (8d.15).
- `cursor`: a validly signed cursor whose timestamp is outside year 0001 to 9999, or is not a decimal integer, is `400 bad_request` instead of `500`. The log line for that 400 does not quote the value.
- Statement timeout, no contract shape change: the api's database pool sets `statement_timeout` to 5 s, the worker's to 60 s, as a connection setting per process (not a role setting, not a migration). The migrate step and role provisioning set none; pg-boss's own pools keep their defaults. A cancelled query is the existing `500 internal_error`, logged by SQLSTATE `57014` only. The worker lifts the timeout only while it waits for the browser lease. The worker's longest statement at the Candidate's volume (about 900 postings) is a single-row write or a small read, well under 60 s; discovery, evaluation and submission run row by row.
- Pre-filter, backend only, new postings only: the software-word list gains "site reliability", "head of infrastructure", "infrastructure specialist" and fixed French, Spanish, Portuguese and German developer words. A business-development list, checked first, skips "développeur commercial / d'affaires" and its Spanish and Portuguese equivalents (PRD 8d.2 r1). That check runs on its own copy of the folded title in which every punctuation character, the backtick and `ʼ` become a space and the dotless `ı` becomes `i`. So every apostrophe form, a space, no apostrophe, hyphens, and the inclusive forms ("Développeur(se) commercial(e)", "Développeur·euse d'affaires", "Desarrollador(a) de negocios") are covered, and so is singular "negocio". The shared `foldForKeywords`, the stored `title_folded` and the classifier are unchanged. Stored postings keep their status.
- Ranking readers: the submission queue and the sample queue now break a full tie on the posting id, as the Ranked tab does, so all three give one order (repo tests RF-27 to RF-31). No change for any posting that is not fully tied.
- Migration 0011 is frozen (own copies of the slice 8 fold and title classifier). Applied installations are unaffected.
- `tierOf` removed (unused). `TIER` unchanged.
- No new `ApiErrorCode`, no new endpoint, no response field change.

### Slice 8e: pre-filter follow-ups (no contract change, version stays v1.15.0)

- Behaviour note only; no endpoint, field, schema, `ApiErrorCode` or migration change. New postings only: a posting stored before slice 8e keeps its status and skip reason, and discovery does not re-check it (PRD 8e.8).
- The business-development check's copy of the folded title (slice 8d bullet above) now turns every character that is not a letter, digit or whitespace into a space, and also the apostrophe-like letters U+02B9 to U+02BF, U+02C8 to U+02CB, U+A78B and U+A78C. This replaces "every punctuation character, the backtick and `ʼ`". So symbol separators ("Développeur+commercial", "Desenvolvedor|de vendas") and forms such as "Développeur dʹaffaires" are skipped as `not_software_role` (PRD 8e.4). No word is added to any list.
- Inclusive French "Ingénieur(e)", "Ingénieur·e" and "Ingénieur-e" followed by "logiciel" or "développement" pass the software-word check. The check runs on that same separator-free copy, after every skip check (PRD 8e.1, 8e.2).
- `foldForKeywords`, the stored `title_folded`, the classifier and the other word lists are unchanged.
- Worker, no API effect: when the browser-lease wait fails and the timeout RESET after it fails too, the attempt reports the lock error. The session is still ended (SEC-8D-07, PRD 8e.10).

### Public request access (v1.16.0, EPIC-0003)

The only unauthenticated write in the API. Helpers and schemas: `packages/contracts/src/access-request.ts`. The dialog validates with the same `normalizeAccessRequest` the server uses, so trimming, code-point counting and field codes match on both sides.

#### `GET /v1/public/access-requests/proof`
- **Auth:** none (`@Public()` GET). Reads no cookie, writes nothing, not rate limited. `cache-control: no-store`. Helper: `ACCESS_REQUEST_PROOF_PATH`.
- **Success:** `200`, `accessRequestProofSchema`: `{ "proof": "<issuedAtMs>.<sig>" }`. Opaque to the client. Fetch it each time the dialog opens, never on page load.
- **Rule:** a proof is valid from 3000 ms to 24 hours after issue, by the server clock. Hold Send until at least 3250 ms after the proof arrived when the dialog has been open 3 s or more (architecture.r1 7.6).

#### `POST /v1/public/access-requests`
- **Auth:** none, no CSRF token, no cookie read (`@PublicWrite()`; the only such route). Send with `credentials: "omit"`. Helper: `ACCESS_REQUEST_PATH`.
- **Transport rules, checked before the body is read:** `Origin` exactly equal to the server's `PUBLIC_ORIGIN` (else `403 origin_forbidden`); `Content-Type: application/json` with optional charset (else `415 unsupported_media_type`); `Content-Length` present and at most 4096 bytes (else `400 access_request_invalid` with `body.too_large`). No CORS: no `OPTIONS` route and no `access-control-*` header, so a cross-site browser request fails its preflight.
- **Request body:** `accessRequestBodySchema`, strict: `{ email, note?, proof?, kiwi? }`. The dialog always sends `kiwi: ""`.
- **Success:** `202`, `accessRequestAcceptedSchema`: exactly `{"status":"received"}`, `cache-control: no-store`, no `set-cookie`, no `Retry-After`. Every accepted, coalesced or silently dropped request (filled honeypot, missing, invalid or too-young proof) returns this same response. The mailer state never changes it.
- **Field codes on `400 access_request_invalid`:**

  | Code | When |
  |---|---|
  | `email.required` | Missing, empty, or blank after trimming whitespace, NBSP, zero-width characters and the BOM. |
  | `email.format` | Not a string, or not `local@dotted.domain` in printable ASCII without whitespace, quotes, `<>`, `,;:()[]\` or controls. Every header-injection attempt lands here. |
  | `email.too_long` | Over 254 code points after trimming. |
  | `note.too_long` | Over 500 code points after line-break normalization (CRLF, CR, U+2028, U+2029 to LF), stripping other controls and bidi controls, and trimming. |
  | `note.format` | Not a string. |
  | `body.unknown_field` | Any key other than the four above. |
  | `body.invalid_json` | Not valid JSON, or not a JSON object. |
  | `body.too_large` | Over 4096 bytes. |
- **Other errors:** `429 rate_limited_ip` and `429 rate_limited_global` with `Retry-After`; `503 service_unavailable` when the endpoint is busy (at most 2 requests in flight per process, or a 2 s lock wait); `500 internal_error` when storing fails (nothing is stored). The dialog maps 202 to success, `fields` to inline errors, each 429 code to its panel, any other 4xx to the rejected panel, and 5xx, timeout or network failure to the network panel with Try again.
- **Order:** transport checks, validation, per-IP limit, global cap, then the silent checks. Validation and transport refusals are not counted. Silent drops count toward the per-IP limit.
- **Effects:** an accepted request is stored with an outbox row in one transaction. Requests from the same email (case-insensitive) within 24 hours of the first coalesce into one Operator email. The Operator email goes from the worker to `NOTIFY_TO` with `Reply-To` set to the visitor. No response, header or log ever carries the Operator address.

#### `GET /v1/notifications/status` (addition)
- `accessRequests` (optional): `{ waiting, failed }`. `waiting` counts access-request emails (one per visitor email per 24 hours) not sent because the sender is unconfigured, and is 0 when it is configured. `failed` counts access-request and daily-cap emails that failed every attempt. Counts only. Neither kind is counted in `pendingCount` or `latestFailure`.

### Slice 9: automatic 12-month expiry (v1.17.0)

All changes are additive. No new `ApiErrorCode`. Every date below is a WAT (Africa/Lagos) calendar date `YYYY-MM-DD`; render it as a calendar date, never through the browser time zone.

- New `GET /v1/retention` (`RETENTION_PATH`) -> `200 RetentionResponse` (`retentionResponseSchema`), `cache-control: no-store`. Counts and dates only, no company, role or requisition. Read-only: no API starts, stops or configures the job (D-E8). **Errors:** `401`, `403` (global auth rule).
  - `rule: { months: 12 }` (fixed).
  - `dueNext30Days: { count, earliestOn }`: live Applications not waiting on a decision whose expiry date is today to today + 30, inclusive. `earliestOn` is null when `count` is 0 (E5.2).
  - `overdueDue: { count }`: live, not in flight, not waiting, expiry date before today. Normally 0; above 0 means a run is behind or rows were locked.
  - `waitingForDecision: { count }`: waiting on a Candidate decision (`submission_state` `uncertain`, `blocked` or `queued`, or a Sample awaiting review) and 30 or more days past the expiry date (E5.5). A waiting Application 1 to 29 days past its date is in no count (E5.8, D-E12).
  - `graceEndsOn`: the launch grace end while today is before it, else null (E4.6). Before the first run it reads as today + 30.
  - `lastRun: { watDate, outcome, deletedCount } | null`: the latest run. `outcome` is `completed`, `skipped_global_paused`, `skipped_launch_grace` or `failed`; a run still `running` after 1 hour reads as `failed`; a run `running` for less than 1 hour is not reported. Null before the first run.
  - `lastFailure: { watDate } | null`: the latest failed run with no later `completed` run (E6.4). A skipped run does not clear it.
- Expiry date (E1): the WAT creation date one year later; 29 February goes to 28 February. During the launch grace an earlier date reads as the grace end. Due from 00:00 WAT on that date.
- `ApplicationSummary` and `ApplicationDetail` add `expiresOn: string | null` (`YYYY-MM-DD`): the expiry date while the details exist, `null` once deleted (by the Candidate or by expiry). Always sent; the schema marks it optional so an older api still parses.
- `GET /v1/applications?retention=due|waiting` (`applicationsRetentionFilterSchema`): `due` lists exactly the Applications counted in `dueNext30Days`, `waiting` exactly those in `waitingForDecision`, earliest expiry first (ties: creation time, then id), at most 500. An empty result is `200 { applications: [] }`. Any other value, an empty value or a repeated parameter is ignored and returns the normal list (newest first); never `400` (E5.7, D-E11).
- `GET /v1/minimal-records` records add `deletedBy: "candidate" | "expiry"`: who deleted the details. Records deleted before v1.17.0 read as `candidate`. Always sent; optional in the schema for older apis (E5.3, E6.1).
- Automatic deletion (worker job `retention.daily`, 03:00 WAT) removes exactly what `POST /v1/applications/delete-details` removes and sets the same `finalStatus` and `detailsDeletedAt`; an expired Application then refuses document generation, submission and Outcomes with the existing `409 application_state_conflict` (E2.5). The job skips Applications in flight (as manual deletion's `409` set) and those waiting on a decision; manual deletion still does not wait for a decision (E3.6).
- Files: the worker cannot unlink document files (read-only volume). The api runs a sweep 60 s after start and then hourly that removes document files older than 24 hours that no Tailored Document references. Manual deletion still removes its files at once.
- Daily summary email: on a WAT day when the job deleted at least one Application, the summary adds one line with the count (E5.4). No separate email.
- Operator switch, not API: the worker env `RETENTION_JOB_DISABLED=1` unschedules the job; `docker-compose.yml` and `.env.example` ship it as `1` until database backups are confirmed. The API responses above are the same either way (`lastRun` stays null until a run happens).
- Migration `0015-retention`: adds `application.details_deleted_by` and the `retention_run` table. No change to existing rows' API output except `deletedBy` defaulting to `candidate`.

### EPIC-0002 A2: who am I, and routes before conversion (v1.21.0)

**`GET /v1/me`** (`ME_PATH`, `meResponseSchema`)
- **Auth required:** yes (session). `cache-control: no-store`.
- **Success response:** `200` `{ candidateId: uuid, email: string | null, isOperator: boolean, capabilities: { submission, notifications, spend } }`, each capability `"available" | "not_yet"`, computed as `isOperator || CONVERTED[feature]`. In A2 every feature is unconverted, so the Operator reads `available` and every other Candidate `not_yet`. `email` is null for the Operator until the first sign-in after migration records it. Later slices add onboarding, consent, AI terms and preferences fields; ignore unknown keys.
- **Error responses:** `401 unauthenticated` / `401 session_expired`.

**Routes behind `ConvertedFeatureGuard`.** For a Candidate who is not the Operator these answer `409 feature_not_yet_available` with `error.feature` before the handler runs; the Operator is unaffected.
- `submission`: `GET /v1/submission/status`, `PUT /v1/submission/automatic`, `GET /v1/submissions`, `GET /v1/submissions/summary`, `GET /v1/samples`, `POST /v1/samples/prepare`, `GET /v1/applications/{id}/submission`, `GET /v1/applications/{id}/form-answers`, and `POST /v1/applications/{id}/{sample,sample/approve,sample/reject,queue,mark-confirmed,mark-not-submitted,manual-complete,same-company/approve,same-company/decline}`.
- `notifications`: `GET /v1/notifications/status`.
- `spend`: `GET /v1/controls`, `PUT /v1/controls/global-pause`, `PUT /v1/controls/ceiling`.
- Not guarded: `/v1/existing-applications` (all three) and the slice 7 records routes.

**Operator-only shared catalog writes (A2).** These four writes change installation-wide rows (D27): `POST /v1/job-sources/employer-list/approve`, `PUT /v1/job-sources/remote-boards/{key}/verification`, `PUT /v1/job-sources/remote-boards/{key}/enabled` and `POST /v1/ai-provider/approval`. Anyone but the Operator gets `404 not_found` and nothing changes. (`PUT /v1/eligibility-settings` was the fifth until EPIC-0002 B1, v1.25.0, which removed it: its fields moved to `PUT /v1/me/preferences`.) (`PUT /v1/stack-posts/alert-feeds/verification` was Operator-only too until EPIC-0008, v1.22.0: it now writes each Candidate's own record and has no role check.) The `GET`s stay open to every Candidate.

### EPIC-0002 B1: Job Preferences in the rules (v1.25.0)

Developed as v1.23.0 on `main` at `441ddb0` (EPIC-0008 took v1.22.0), renumbered v1.24.0 at the merge with `main` at `6933243`, after apply anyway's v1.23.0 and EPIC-0008 hardening's v1.23.1, and renumbered v1.25.0 at the merge with `main` at `0422b14`, after apply anyway bounds' v1.24.0 (D19). Migration `0027` (developed as `0025`, renumbered `0026` after `0025-apply-anyway` and `0027` after `0026-apply-anyway-bounds`) adds `candidate_posting.preferences_version` (integer, not null, default 0). It also rewrites the Operator's migrated values to the v1.25.0 shape as current version + 1 (version 2 on a database at v1) with a history row: `seniorityLevels` `"all"` becomes the five levels, `roleFamilyTiers` gains the four EPIC-0006 keys at tier 3 (as the built `TIER` ranks them), and the stored `excludedRoleFamilies` key, which the strict schema refuses, is removed. Every other key is byte-equal, `timeZone` included (not a D41 change), so no verdict, rank or count changes. Before any write, a preflight checks the rewritten value: exactly the 17 keys; the 13 catalog tiers, each 1, 2, 3 or `excluded`, one not excluded; both currencies in a frozen copy of `PAY_CURRENCIES`; both amounts `^\d{1,9}\.\d{2}$`; `latestWorkHour` 01:00 to 23:59; `timeZone` `UTC` or in a frozen copy of the pinned Node 24 ICU zone list. A failure throws `owner_preferences_migration_refused: <field>`, naming the first failing field in the order keys, `roleFamilyTiers`, `payFloor.currency`, `preferredPay.currency`, `payFloor.amount`, `preferredPay.amount`, `latestWorkHour`, `timeZone`, never the value; nothing is written and the schema stays at 0026 until the Operator fixes the source row (no value is coerced). With zero or more than one Operator the rewrite is skipped and only the column is added. No other Candidate, posting status, Application, outbox or spend row is written. `roleFamilyTiers` covers all 13 `roleFamilySchema` keys, not the nine the r4 text names, because EPIC-0006 (v1.18.0) widened the catalog. Schemas: `packages/contracts/src/preferences.ts` (paths, limits, catalogs, `preferencesResponseSchema`, `parsePreferencesRequest`, field errors, `preferencesVersionsResponseSchema`), plus `discovery.ts` (skip reasons, tabs) and `errors.ts` (two codes, envelope fields). B1 has no Job criteria field: `minCoreMatchPercent`, `frameworks` and `technologies` stay on `GET`/`PUT /v1/candidate-settings/job-criteria` until B2. Nothing in B1 reads or writes `job_criteria`, and B1 does not touch the EPIC-0008 Stack posts feed verification or its route.

Every route below acts on the session Candidate only. None takes a Candidate ID. None is behind `ConvertedFeatureGuard`, so every Candidate can use them. The Operator gets no other Candidate's preferences through any route (`404 not_found` for the unknown path, as for any ID-bearing variant).

**`GET /v1/me/preferences`** (`ME_PREFERENCES_PATH`, `preferencesResponseSchema`)
- **Auth required:** yes (session). `cache-control: no-store`.
- **Success, record exists:** `200` `{ version: int ≥ 1, savedAt: ISO datetime, timeZoneLockedUntil: ISO datetime | null, matchedRegions: RegionKey[], values: PreferencesValues }`.
- **Success, no record** (an invitee before wizard step 3): `200` `{ version: null, savedAt: null, timeZoneLockedUntil: null, matchedRegions: [], values: STEP3_DEFAULTS }`. The read writes nothing. `STEP3_DEFAULTS`: `homeCountry: null`, `timeZone: null`, `latestWorkHour: "23:00"`, `workAuthorizedCountries: []`, `remoteAccepted: true`, `relocationAccepted: true`, `sponsorshipNeededForRelocation: true`, `excludedRelocationCountries: []`, `excludedIndustries: []`, `payFloor: null`, `preferredPay: null`, `roleFamilyTiers: DEFAULT_ROLE_FAMILY_TIERS`, `titleKeyword: null`, `seniorityLevels` all five, `employmentTypes` all three, `dailyCap: 5`, `emphasisThemes: []`. The client reads these from the response and never hard-codes them. The home country's time zone default is `SUPPORTED_COUNTRIES[code]`; the latest work hour default is `23:00` for every country.
- **`PreferencesValues`** (strict, every key always present):

  | Field | Type | Stored form |
  |---|---|---|
  | `homeCountry` | `CountryCode` (ISO alpha-2 key of `SUPPORTED_COUNTRIES`, 28 codes) | |
  | `timeZone` | IANA name | exact case |
  | `latestWorkHour` | `"HH:MM"`, 01:00 to 23:59 | |
  | `workAuthorizedCountries` | `CountryCode[]`, ≥ 1 | home country first, then saved order, no duplicates |
  | `remoteAccepted`, `relocationAccepted` | boolean | at least one true |
  | `sponsorshipNeededForRelocation` | boolean | |
  | `excludedRelocationCountries` | `CountryCode[]` | saved order, no duplicates, never the home country |
  | `excludedIndustries` | `IndustryKey[]` (`adult_content`, `video_games_and_gaming_platforms`, `gambling`, `betting`, `crypto_and_web3`, `weapons_and_defense`, `tobacco_and_vaping`) | catalog order |
  | `payFloor` | `{ amount: "2000.00", currency: PayCurrency, period: "month" \| "year", basis: "gross" }` | 2-decimal string |
  | `preferredPay` | same with `basis: "net"` | 2-decimal string, never in a gross field |
  | `roleFamilyTiers` | `Record<RoleFamilyValue, 1 \| 2 \| 3 \| "excluded">` over all 13 `roleFamilySchema` keys | key `senior_frontend` is unchanged (label "Frontend" is web copy, D16) |
  | `titleKeyword` | string (1 to 100 UTF-16 units) or null | trimmed display form; null = no keyword rule |
  | `seniorityLevels` | `("junior" \| "mid" \| "senior" \| "staff" \| "principal")[]`, ≥ 1 | catalog order |
  | `employmentTypes` | `("direct" \| "employer_of_record" \| "contract")[]`, ≥ 1 | catalog order |
  | `dailyCap` | int 1 to 5 | |
  | `emphasisThemes` | string[], ≤ 3, each 1 to 60 code points | trimmed, saved order |

  `PayCurrency` is `PAY_CURRENCIES`: exactly the 20 codes of `apps/api/src/discovery/fx-rates.ts`, USD, EUR, then by code. `matchedRegions` lists region keys from the api's region table (`africa`, `emea`, `europe`, `eu`, `middle_east`, `north_america`, `americas`, `latam`, `apac`, `asia`, `uk`, `us`) that include the home country or a work-authorized country, in table order. It is for the `C-PREF-REGIONS` note only. `timeZoneLockedUntil` is defined under D41 below.
- **Error responses:** `401 unauthenticated`, `401 session_expired`.

**`PUT /v1/me/preferences`** (`ME_PREFERENCES_PATH`)
- **Auth required:** yes, plus `x-csrf-token`.
- **Request body** (strict): `{ baseVersion: int ≥ 1 | null, values: { …every PreferencesValues key… } }`. `values` must hold exactly the 17 keys above, no more and no fewer. Pay amounts may be sent as a number or a decimal string; both are stored as 2-decimal strings. `baseVersion` is required and nullable: `null` only for the first save, which creates version 1. A missing `baseVersion` is `400 bad_request`, never read as `null`. The request parser is `parsePreferencesRequest` in `@eve/contracts`; the api and the web MSW fake call this one function.
- **Validation and normalisation** (any error refuses the whole save, nothing written, version unchanged):

  | `field` | `problem` | When (Gherkin) |
  |---|---|---|
  | `homeCountry` | `invalid` / `unsupported_country` | missing or empty / a code outside `SUPPORTED_COUNTRIES` |
  | `timeZone` | `invalid` | not exactly an ICU-listed IANA name or `UTC` ("WAT", "GMT+1", "africa/nairobi", "Africa/Wakanda", "") |
  | `latestWorkHour` | `invalid` | not `HH:MM` from 01:00 to 23:59 ("00:00", "24:00", "23:60", "18:30:30", "7pm", "9:5", "") |
  | `workAuthorizedCountries` | `invalid`, `unsupported_country` (with `position`), `home_country_missing` | not a list / bad entry / home country not in the list. A repeated home country is stored once. |
  | `workArrangement` | `invalid` / `none_selected` | either flag not boolean / both false |
  | `sponsorshipNeededForRelocation` | `invalid` | not boolean |
  | `excludedRelocationCountries` | `invalid`, `unsupported_country` (position), `home_country_excluded` (position) | |
  | `excludedIndustries` | `invalid`, `unknown_entry` (position) | a key outside the catalog ("fast food", "Crypto") |
  | `payFloorAmount`, `preferredPayAmount` | `invalid` | not > 0, more than 2 decimals, over 100,000,000, not a number, or a malformed pay object (wrong `basis`, extra key) |
  | `payFloorCurrency`, `preferredPayCurrency` | `invalid` | not in `PAY_CURRENCIES` (NGN, KES, GHS, EGP, AED, SAR, XYZ, "") |
  | `payFloorPeriod`, `preferredPayPeriod` | `invalid` | not `month` or `year` |
  | `roleFamilyTiers` | `invalid` / `no_family_tiered` | a missing, extra or unknown key (including `frontend`) or a tier not 1, 2, 3 or `excluded` / every family `excluded` |
  | `titleKeyword` | `invalid` / `control_characters` / `too_long` | not a string or null / a C0 control other than whitespace or DEL / over 100 UTF-16 units after trimming. Blank, or a value that folds to empty (`keywordFoldsToEmpty`), is stored as `null` and is not an error. |
  | `seniorityLevels`, `employmentTypes` | `invalid`, `unknown_entry` (position), `none_selected` | |
  | `dailyCap` | `invalid` | not an integer 1 to 5 |
  | `emphasisThemes` | `invalid`, `too_many_entries`, `entry_empty` / `entry_too_long` / `control_characters` (position) | more than 3 / blank / over 60 code points |

  Field errors come in the table's field order, at most one per field and position, and never echo a value. A body that is not an object, an unknown key at either level (e.g. `candidateId`, `minCoreMatchPercent`), or a missing or bad `baseVersion` is `400 bad_request` without `fieldErrors`.
- **Order of checks:** session, CSRF, save limit, body shape, field validation, then in the transaction: version check, time zone limit (D41), write, re-decision.
- **Success:** `200`, the record body (same shape as `GET` with a record), `version` = previous + 1 (1 for the first save). No other response field: the save returns no counts of re-decided postings (design spec r6: "No counts").
- **Side effects** (one transaction under `job_preferences` FOR UPDATE, lock wait 3 s, statement 10 s; architecture.r6 "Save and re-decision" steps 1 to 5):
  1. Inserts `job_preferences_version` V and updates `job_preferences` to V. The previous versions stay (audit, D40).
  2. Re-decides this Candidate's `candidate_posting` rows whose status is `ranked`, `skipped` or `excluded`, except pre-filter skips (`job_posting.prefilter_skip` set) and `unsupported_application_system`. Rows `waiting_to_be_checked`, `checking`, `evaluation_failed` and `not_checked` are not read.
     - A posting whose stored `role_family` is now `excluded` becomes `skipped` / `excluded_role_family`. Otherwise, a posting whose stored `title_folded` is null or lacks the folded keyword becomes `skipped` / `keyword_mismatch`. This applies to any of the three statuses, `excluded` included.
     - A posting that was `excluded_role_family` or `keyword_mismatch` and now passes both becomes `waiting_to_be_checked` with no reason. The next release evaluates it under the new version.
     - Every other posting keeps its status. Eligibility fields (pay floor, industries, countries, hours, seniority, employment type, arrangement, sponsorship) re-decide nothing stored (D21, r4 AC 4.23): they apply from each posting's next evaluation and at the queued re-check before submission.
     - Only changed rows are written, with `skip_detail = null` and `preferences_version = V`.
  3. No AI call, no fetch, no spend entry, no Application row, no email. Queued Applications are dropped later, at claim time, not by the save (see "Queued Applications" below).
  4. Any failure rolls back the version, the record and every posting (R6-AC11). A Candidate B save re-decides only B's rows; A's record, version, postings and Applications are byte-equal afterwards (R6-AC12).
- **Error responses:**

  | Status | Code | When | Extra fields |
  |---|---|---|---|
  | 400 | `bad_request` + `fieldErrors` | Field validation above | `fieldErrors: PreferencesFieldError[]` |
  | 400 | `bad_request` | Body shape, unknown key, missing or bad `baseVersion`, malformed JSON | |
  | 401 | `unauthenticated` / `session_expired` | | |
  | 403 | `csrf_invalid` | | |
  | 409 | `preferences_stale` | `baseVersion` ≠ the current version; a number with no record; `null` with a record; or the loser of two first saves (primary-key race). Nothing written or re-decided. | `currentVersion: int \| null` (null when no record exists) |
  | 409 | `timezone_change_rate_limited` | D41 below. Nothing written or re-decided. | `timeZoneLockedUntil: ISO datetime` |
  | 413 | `payload_too_large` | Body over 1 MiB | |
  | 429 | `too_many_requests` | `PreferencesSaveLimiter` below. Header `Retry-After: <1..60>`. | |
  | 500 | `internal_error` | Rolled back; also a lock wait over 3 s. | |

**`PreferencesSaveLimiter`** (R6-AC6). `PUT /v1/me/preferences` allows 10 attempts per session in a sliding 60 s window, in the api process (`PREFERENCES_SAVE_LIMIT`, `PREFERENCES_SAVE_WINDOW_SECONDS`). The 11th attempt gets `429 too_many_requests` with `Retry-After` in whole seconds, 1 to 60, and nothing is validated, stored or re-decided. Session and CSRF refusals come first and are not counted. A `400`, `409` or `200` attempt is counted. The window is per session, so one Candidate's limit never limits another. It is separate from the job-criteria limiter: the two routes have separate counters until B2 removes the old route.

**Time zone changes (D41).** The first time zone a Candidate saves (the version 1 save, `baseVersion: null`) is free and starts no limit. After that, a save whose `timeZone` differs from the current version's is refused with `409 timezone_change_rate_limited` when it comes less than 24 hours (`TIME_ZONE_CHANGE_INTERVAL_HOURS`) after the last accepted save that changed the time zone. The whole save is refused, other fields included. A save that keeps the time zone is never limited. `timeZoneLockedUntil` in `GET`, `PUT` and the error is that change's time plus 24 hours while that instant is in the future, else `null`. At exactly 24 hours the change is accepted. The Operator's migrated version 1 counts as a first set, so the Operator's next change is allowed. The api computes this from `job_preferences_version` rows, so no new table is needed.

**`GET /v1/me/preferences/versions`** (D40; `ME_PREFERENCES_VERSIONS_PATH`, `preferencesVersionsResponseSchema`). This is an API-only read; B1 adds no screen.
- **Auth required:** yes (session). `cache-control: no-store`.
- **Query** (strict, `preferencesVersionsQuerySchema`): `limit` 1 to 100, default 50 (canonical integer text); `before` an integer ≥ 1, returns versions below it. An unknown parameter, `candidateId` included, is `400 bad_request`.
- **Success:** `200` `{ versions: [{ version, savedAt, values: PreferencesValues }], nextBefore: int | null }`, newest first, the session Candidate's own rows only. No record: `{ versions: [], nextBefore: null }`. Rows are immutable.
- **Error responses:** `400 bad_request`, `401 unauthenticated`, `401 session_expired`.

**Removed: `PUT /v1/eligibility-settings`.** Its fields now live in `PUT /v1/me/preferences` (`latestWorkHour`, `timeZone`). A request gets the framework's `404 not_found`, as any unknown route, and changes nothing, Operator included. `@OperatorOnly` routes go from five to four. **`GET /v1/eligibility-settings` stays,** as r4 removes only the `PUT`. It still returns `{ hoursCutoff, hoursTimeZone }` from the installation row, now frozen and read by no rule, because the rules read each Candidate's preferences. Clients should read the hours from `GET /v1/me/preferences`.

**Skip reasons and tabs.** `skipReasonSchema` gains `excluded_role_family` and `keyword_mismatch`. `postingsTabSchema` becomes `["ranked", "skipped", "excluded_family", "all"]`. No value is renamed or removed; `?tab=excluded` and other values are `400 bad_request`.

| Tab value | Label (web copy) | Rows (over the session Candidate's postings) |
|---|---|---|
| `ranked` | Ranked | `status = 'ranked'` (unchanged) |
| `skipped` | Skipped by rules | `status in ('excluded','skipped')` and reason is distinct from `excluded_role_family` (a null reason stays here) |
| `excluded_family` | Excluded families | `status = 'skipped'` and reason `excluded_role_family` |
| `all` | All | every row except `skipped` / `excluded_role_family` |

`keyword_mismatch`, `weak_core_match`, `technology_mismatch` and the other rule skips are on Skipped by rules and All, never on Excluded families. `totalCount` counts the requested tab for the on-screen filter. `waitingToBeCheckedCount`, `hiddenCounts`, `recheckableCount` and `criteriaEmptyState` keep their v1.18.0 meaning. The cursor binding includes the tab and the Candidate's tier map (`tierHash`), so a cursor from another tab, or one issued before a tier change, is `400 bad_request`; the client reloads page 1. A cursor survives a save that leaves the tiers unchanged. The list response gains no saved-keyword field: the `keyword` query parameter stays the unsaved on-screen filter. Ranks use the Candidate's `roleFamilyTiers`. `skipDetail` is `null` for both new reasons; the web builds the keyword line from `GET /v1/me/preferences` `titleKeyword` and the family line from `roleFamily`. The `senior_frontend` label is "Frontend" in web copy only. API keys, URLs and stored values keep `senior_frontend`, and `families=frontend` stays a `400`.

**Eligibility rules (D44).** `ruleNameSchema` gains `seniority` and `employment_type`, after `industry`: `eligibility.rules` is seven entries in the order location, sponsorship, pay, hours, industry, seniority, employment_type, and `unverifiedLabels` and the `violated_rule` detail use the same order. Seniority (PRD r4 AC 5.12): a level the title states outside the Candidate's `seniorityLevels` is `violated` (`met` when any stated level is accepted); no stated level is `unverified`; all five levels accepted is `not_applicable` with `quote: null` and adds no label. Employment type (AC 5.13): the posting's employment type outside `employmentTypes` is `violated`; unstated is `unverified`; all three accepted is `not_applicable` and adds no label. The Operator's migrated preferences accept every level and type, so both are `not_applicable` and no verdict, rank or count changes. Results stored before B1 keep five entries; clients must accept five or seven. Exhaustive maps over `RuleNameValue` must add both members.

**Evaluation order** (R6-2, steps 1 to 6 in B1): shared pre-filter skip (copied), `excluded_role_family`, `keyword_mismatch`, Eligibility (`excluded`), then the built Match and Job criteria steps. Steps 2 and 3 make no AI call and reserve no spend. An evaluation that read an older preferences version re-decides steps 2 and 3 under the current version before it records, and stamps `candidate_posting.preferences_version` with the current version (R6-AC4 B1 widening). Its Eligibility verdict stays the one computed at its start (r4 AC 4.23).

**Queued Applications** (R6-AC13 B1 part; no endpoint change). Before each automatic claim, under `job_preferences` FOR SHARE taken before `job_criteria` FOR SHARE, a queued Application is dropped when its posting is no longer `ranked`, or when the Eligibility re-check against the current version fails. The event kind (D47, owner decision 2026-10-31): `submission_event.kind = 'queued_posting_preferences_changed'` only for the causes B1 added, which are a `keyword_mismatch` skip, an `excluded_role_family` skip, and a failed Eligibility re-check. Every other drop logs `queued_posting_dropped`, including a `weak_core_match` or `technology_mismatch` skip, an Eligibility exclusion, and a closed, hidden or override-mismatch posting. The Operator's daily summary lists both kinds. With v1.24.0 ("Apply anyway: bounds and consent", merged first), every drop follows that section's Drop rule (back to documents ready, not `not_submitted`) and carries its `detail` (a failed re-check is `not_ranked`), whichever kind is logged. `ApplicationDetail.latestDrop` reads both kinds. A Candidate's own re-check runs whenever the check finds the Application submittable, whether or not an override is recorded (v1.25.1, CR-B1-02): an override never covers an Eligibility rule the stored result had not violated. `POST /v1/applications` and sample preparation take the same share lock, so they wait for a running save and see its result. Until slice E, only the Operator can submit (`feature_not_yet_available` for everyone else).

**Spend and rate effects.** `GET`/`PUT /v1/me/preferences` and the versions read make no model call and write no spend entry. A save can only reduce paid work at once, by skipping postings for keyword or family. Postings it returns to `waiting_to_be_checked` are evaluated at the next `spend.tick` release under `paidAllowed`, and only Match there is paid (one Candidate spend entry per Match). Shared posting extraction reserves one shared spend entry with no Candidate ID; Match reserves one entry with the Candidate's ID. The only new rate limit is `PreferencesSaveLimiter`.

**Cross-Candidate 404 registry** (`apps/api/test/cross-candidate.cases.ts`):

| Route | Kind | Case |
|---|---|---|
| `GET /v1/me/preferences` | own-scope, named | B's body holds B's values, none of A's sentinels. A request with A's Candidate ID as a query parameter is `400` (strict) and returns nothing of A. No record → defaults, not A's. |
| `PUT /v1/me/preferences` | own-scope, named | B's save changes B's record and re-decides B's postings only; A's record, version, posting statuses and queued Applications are byte-equal. A body carrying A's `candidateId` is `400` and changes nothing. B's 429 never limits A. |
| `GET /v1/me/preferences/versions` | own-scope, named | B sees only B's versions; A's count is not revealed. |
| `PUT /v1/eligibility-settings` | removed | Entry deleted: the route no longer exists. A dedicated case asserts 404 for the Operator and for B, and that nothing changes. |

`GET /v1/eligibility-settings` keeps its own-scope entry. The EPIC-0008 entry for `PUT /v1/stack-posts/alert-feeds/verification` is unchanged.

**Error codes added in v1.25.0:** `preferences_stale` (409) and `timezone_change_rate_limited` (409). The envelope gains `currentVersion` (only with `preferences_stale`) and `timeZoneLockedUntil` (only with `timezone_change_rate_limited`), and `fieldErrors` widens with `preferencesFieldErrorSchema` (only on `bad_request` from `PUT /v1/me/preferences`). Every code these routes can return: `bad_request`, `unauthenticated`, `session_expired`, `csrf_invalid`, `not_found` (removed `PUT`, unknown path), `payload_too_large`, `preferences_stale`, `timezone_change_rate_limited`, `too_many_requests`, `internal_error`.

### Apply anyway: bounds and consent (v1.24.0)

Source: `prd-apply-anyway.md` (AA-1.1 to AA-7.6, Revision r1), owner decisions D1 to D8 and note N1 (`.runs/aa-bounds/scope.md`), `gherkin/apply-anyway.feature` and the r-AA amended scenarios, `design-spec-apply-anyway.md` r1 ("Contract dependency"), `copy-deck-apply-anyway.md`. Supersedes the v1.23.0 apply-anyway behaviour. Schemas go in `packages/contracts` (`documents.ts`, `discovery.ts`, `submission.ts`, `errors.ts`) exactly as written here; the implementation task writes them, as `ab72269` did for v1.18.0. Every message below is copied byte for byte from the copy deck; the deck is the authority for the text, and a deck change is a contract change.

Auth for everything in this section: the session cookie (global guard, `401 unauthenticated` / `401 session_expired`, handler not run); every non-GET also needs `x-csrf-token` (`403 csrf_invalid`, handler not run). Single owner: every read and write is scoped to the session Candidate (`TenantDatabase.run` and RLS). An id the Candidate does not hold is `404 not_found`, never a 409, so no existence oracle (CHK-33).

#### Terms

- **Decision** (`OverrideDecision`, `overrideDecisionSchema`): the four values that describe why a posting is not ranked, for the session Candidate:

  | Field | Type | Source |
  |---|---|---|
  | `status` | `jobPostingStatusSchema` value | `candidate_posting.status` |
  | `skipReason` | `skipReasonSchema` value or null | `candidate_posting.skip_reason` |
  | `skipDetail` | string (1 to 500) or null | `candidate_posting.skip_detail` (for `violated_rule` only the first violated rule; for `uncovered_mandatory_prerequisite` the first unmet prerequisite) |
  | `violatedRules` | array of rule-name strings, 0 to 20 entries, each `^[a-z][a-z_]{0,39}$`, no duplicates | every entry of `eligibility_result.rules` whose `result` is `violated`. `unverified`, `met` and `not_applicable` are not violations. No Eligibility result is `[]`. |

  `violatedRules` is a string array, not `ruleNameSchema`, so a stored rule the override check doesn't know (for example `commute`, Gherkin IN-22) can be echoed and then refused as not overridable instead of failing as `400`. The server sends it in the fixed order location, sponsorship, pay, hours, industry, seniority, employment_type, then any other name alphabetically. Two decisions are **equal** when `status`, `skipReason` and `skipDetail` are equal (exact string comparison; null equals null only) and `violatedRules` are equal as sets.
- **Overridable decision** (AA-1.1, D1, D2, D7), decided by backend code only (`isOverridableDecision`, exported from `@eve/contracts` so the MSW handlers use the same rule):
  - `status = skipped`, `skipReason` in `weak_core_match`, `uncovered_mandatory_prerequisite`, `no_core_responsibilities`, and `violatedRules` empty; or
  - `status = excluded`, `skipReason = violated_rule`, and `violatedRules` is a non-empty subset of `["industry", "location"]` (D-A18, 2026-12-02).
  - Everything else is not overridable: any other skip reason (`technology_mismatch`, `unsupported_application_system`, `not_software_role`), an exclusion with any rule outside {industry, location} (alone or with them), an excluded posting with no Eligibility result, and every other status.
- **Manual-only override** (D-A18): an override whose `violatedRules` include `location` (`overrideIsManual`). Its Application is manual: `manualOnly` is true, the queue route refuses it with `409 manual_application_only`, and no claim, cap slot or automatic submission ever applies. The documents are prepared and the Candidate applies on the employer's site.
- **Visible**: the EPIC-0006 rule (`hiddenReason(...) === null` for the session Candidate at request time, under the Job criteria share lock).
- **Override recorded**: the Application has `override_created_at` set, or (legacy, AA-2.7) the v1.23.0 column `candidate_override_at` set. A **legacy override** has a time and no stored decision.
- **Applies** (AA-2.3, AA-4.3 r2, N1, N2): the posting is visible, and either its current status is `ranked`, or a stored decision exists, the stored decision is overridable (`isOverridableDecision`, TM-F-03), and it equals the current decision. The database refuses a non-overridable stored decision (constraint `application_override_decision_overridable`, migration 0026). A legacy override on a visible ranked posting applies (as ranked); on any other posting it never applies.
- **Submittable** for automatic submission (AA-2.3): the posting is visible and (`ranked`, or the Application's override applies). An Application with no override is submittable only when visible and `ranked`, as before.
- **Markable** existing Application (AA-6.1, AA-6.3): `submission_state` is null or `queued`, `sample_state` is null, and `details_deleted_at` is null. The documents state does not matter.

#### `POST /v1/applications` (changed)

- **Auth required:** yes, with `x-csrf-token`.
- **Request body** (`createApplicationRequestSchema`, strict):

  | Field | Type | Required | Rules |
  |---|---|---|---|
  | `jobPostingId` | uuid | yes | |
  | `acknowledgement` | object or absent | for an overridable posting | Strict. The decision the confirmation dialog showed, copied from `JobPostingDetail.applyAnyway.decision` when the dialog opened (design B2 "Snapshot rule"): `{ decision: OverrideDecision, confirmed: true }`. `confirmed` is the literal `true`. Absent or `null` means no acknowledgement. Ignored for a `ranked` posting. |

  Example: `{ "jobPostingId": "6f1c…", "acknowledgement": { "confirmed": true, "decision": { "status": "excluded", "skipReason": "violated_rule", "skipDetail": "industry", "violatedRules": ["industry"] } } }`.

  A malformed `acknowledgement` (unknown key, `confirmed` not `true`, a status or skip reason outside the enums, a bad rule name, too long) is `400 bad_request` and nothing changes. An acknowledgement whose values are well-formed but wrong (for example status `checking`, or a skip reason the posting doesn't have) is not a `400`: it goes through the checks below.
- **Order of checks.** One transaction. The Job criteria row is taken `FOR SHARE` first (SEC-003 lock order), then the posting and Eligibility rows are read, then the requisition's Application row `FOR UPDATE`. The first check that fails answers; nothing is written.

  | # | Condition | Answer | Gherkin |
  |---|---|---|---|
  | 1 | Body fails the schema | `400 bad_request` | — |
  | 2 | The session Candidate does not hold the posting | `404 not_found` | — |
  | 3 | The posting is hidden for the Candidate (also when an Application exists, and whatever the acknowledgement says) | `409 posting_hidden` | HO-41, LU-61, LU-63 |
  | 4 | Status is `checking`, `waiting_to_be_checked`, `not_checked` or `evaluation_failed` | `409 application_not_eligible` | UM-51 |
  | 5 | Status is `ranked` | The ranked path, unchanged (AA-1.6): `201 { created: true }` with `override: null`, or `200 { created: false }` with the existing Application unchanged, any stored override left as it was. The acknowledgement is ignored. | L-77, R-4105 |
  | 6 | Status is `skipped` or `excluded` and the current decision is not overridable | `409 override_not_allowed` (`C-AA-10`) | IN-21, IN-22, CO-31, IN-23, IN-24 |
  | 7 | Overridable, no acknowledgement | `409 override_acknowledgement_missing` (`C-AA-12`) | R-4102, LO-12 |
  | 8 | Overridable, acknowledged decision not equal to the current decision | `409 override_decision_changed` (`C-AA-9`) | R-4103, LO-13, R-4104, R-4604 |
  | 9 | An Application exists for the requisition and is not markable | `409 override_application_state` (`C-AA-11`) | R-4503 |
  | 10 | An Application exists and is markable | Record the override on it (AA-6.1, AA-6.2): `200 { created: false, application }`. Documents, answers, documents state, submission state, queued day and attempt number are unchanged. | R-4501, R-4502, R-4114 |
  | 11 | No Application exists | Insert one in `prepared` with the override: `201 { created: true, application }` | R-4101, LO-14 |

  Step 6 runs before 7 and 8: a request that claims an overridable decision for a posting whose current decision is not overridable is `override_not_allowed`, not `override_decision_changed` (Gherkin interpretation note, IN-24). Step 9 runs after 8, so a stale page facing a changed decision always hears about the decision first.
- **Recording the override** (AA-2.2): `override_created_at` = request time; `override_status`, `override_skip_reason`, `override_skip_detail`, `override_violated_rules` = the current decision from the same locked read compared in step 8 (equal to the acknowledgement by then). `candidate_override_at` is set to null on that row (the legacy marker is replaced). If the Application already stores exactly this decision and `override_created_at` is set, nothing is written and the response is `200` with the stored override (a second press or a second tab, Gherkin R-4505: one Application, one override, the first time kept). A different stored decision, or a legacy override, is replaced and `override_created_at` takes the request time (AA-6.2).
- **Success response:** `201` or `200`, `CreateApplicationResponse` `{ created: boolean, application: ApplicationSummary }` (shape unchanged; `ApplicationSummary` gains `override`, below). When step 5 answered because the posting became ranked after the dialog opened, `application.override` is `null`; the web shows `C-AA-14` (design F1 step 6).
- **Error responses:** `400 bad_request`, `401`, `403 csrf_invalid`, `404 not_found`, `409 posting_hidden`, `409 application_not_eligible`, `409 override_not_allowed`, `409 override_acknowledgement_missing`, `409 override_decision_changed`, `409 override_application_state`. Messages exactly as in "Error format". This is the full refusal list AA-7.3 requires.
- **Race with a Job criteria save** (AA-7.5, Gherkin R-4604): the create and the save both take the criteria row (share vs update). Whichever commits first decides: create first → the override stores the pre-save decision and the save then re-decides the posting (the override then does not apply and a queued Application is dropped at the next check); save first → the create reads the new decision and answers `409 override_decision_changed`.
- **Notes:** the override never changes the posting's status, reason, rank or tab (AA-1.5). No rate limit. Not behind `ConvertedFeatureGuard` (slice 4 route).

#### `GET /v1/job-postings/{id}` (changed: two fields)

`JobPostingDetail` (`jobPostingDetailSchema`, strict) gains two required keys. `JobPostingSummary` and the list are unchanged.

| Field | Type | Meaning |
|---|---|---|
| `applyAnyway` | `{ offered: true, decision: OverrideDecision }` or `null` (`applyAnywaySchema`) | Non-null exactly when the web shows "Prepare documents anyway" (`C-AA-1`, design B1): the posting is visible, its current decision is overridable, and the requisition has no Application or a markable one. `decision` is the current decision the dialog renders its reason line from and echoes back unchanged in `acknowledgement.decision`. `null` for a ranked posting, any non-overridable decision, a hidden posting, and an existing Application that is not markable (AA-1.2, AA-6.3, AA-6.4). Computed when the response is built, under no lock: the create re-checks everything (AA-1.4). |
| `applicationId` | uuid or `null` | The session Candidate's Application for this requisition, if any (including a minimal record). The web shows "Prepare documents" (`C-DOC-11`) only when `status` is `ranked`, the posting is visible and `applicationId` is null (AA-6.4, Gherkin R-4504). |

The client never decides overridability from `status`, `skipReason` or the Eligibility rules. `applyAnyway` is the only input for the button (AA-1.4, design "Contract dependency").

#### `ApplicationSummary.override` and `Submission.override` (new, AA-4.3 r1)

`applicationSummarySchema` and `submissionSchema` (both strict) gain the required key `override: ApplicationOverride | null` (`applicationOverrideSchema`). It is therefore present on every response that carries either type: `GET /v1/applications` (all filters), `GET /v1/applications/{id}`, `POST /v1/applications`, `POST …/documents/generate`, `GET /v1/applications/{id}/submission`, every submission action response, `GET /v1/submissions?view=…` (Blocked, Uncertain and held rows), and `GET /v1/samples` rows. The api and the web ship in one image, so the key is required, not optional; test fakes that build either type must add it.

| Field | Type | Meaning |
|---|---|---|
| `createdAt` | ISO datetime | When the override was recorded (`override_created_at`, or `candidate_override_at` for a legacy override). `C-AA-17` / `C-AA-18` `{date}`. |
| `status` | `skipped`, `excluded` or `null` | Stored decision. All four stored fields are `null` for a legacy override (AA-2.7). |
| `skipReason` | `skipReasonSchema` value or `null` | Stored decision. |
| `skipDetail` | string or `null` | Stored decision. |
| `violatedRules` | string array or `null` | Stored decision, server order. `[]` for a stored skip. |
| `applies` | boolean | "Applies" above, computed when the response is built. |
| `notAppliesReason` | `hidden`, `legacy_no_decision`, `decision_changed` or `null` | `null` exactly when `applies` is true. Otherwise the first that holds: `hidden` (the posting is hidden), `legacy_no_decision` (no stored decision), `decision_changed` (the current decision differs, including a posting now `checking`, `waiting_to_be_checked`, `not_checked` or `evaluation_failed`, or a Candidate who no longer holds the posting, or the stored decision is not overridable). |

- `override` is `null` when no override is recorded, and always `null` once the details are deleted (the fields are cleared, AA-7.1).
- The same object is returned on the summary and on the Submission of one Application in one response.
- The web shows the badge `C-AA-15` whenever `override` is non-null, in every list and on the detail (AA-4.4); the badge does not depend on `applies`.
- Cost: `applies` needs the posting's current status, reason, detail, violated rules and visibility per row. The list query reads them with one join (`candidate_posting`, `eligibility_result`, `job_posting` visibility facts, one criteria read per request), not one query per row.

#### `ApplicationDetail` (changed: two fields for the detail page)

`applicationDetailSchema` gains two required keys. They are not on `ApplicationSummary`, so lists don't pay for them.

| Field | Type | Meaning |
|---|---|---|
| `posting` | `{ status: JobPostingStatus, hidden: boolean }` or `null` | The posting's current status and visibility for the session Candidate. `null` when the Candidate no longer holds the posting, or the details are deleted. The detail page uses it for the "posting is not `ranked`" condition of AA-4.5. |
| `latestDrop` | `{ at: ISO datetime, reason: "closed" \| "not_submittable" }` or `null` | Why the Application left the automatic queue, for the drop line `C-AA-40` (`closed`) / `C-AA-41` (`not_submittable`) (design B3a). Non-null only when all hold: submission state is null, details exist, and the latest event of kind `queued_posting_dropped` or `queue_removed` for this Application is a `queued_posting_dropped` that is later than `override.createdAt` (if any). `reason` is `closed` when the event's `detail` is `closed`, otherwise `not_submittable` (events written before v1.24.0 have `detail` null and read as `not_submittable`). |

Show rules (frontend, design F2 and B3a), restated so both sides read the same fields:
- **No-longer-applies alert** (`C-AA-20`; body by `notAppliesReason`: `decision_changed` → `C-AA-21`, `hidden` → `C-AA-38`, `legacy_no_decision` → `C-AA-39`; link `C-AA-22`): `override !== null && !override.applies && posting !== null && posting.status !== "ranked" && (submission.state === null || submission.state === "queued") && detailsDeletedAt == null`. AA-4.5 r1.
- **Drop line**: `latestDrop !== null` and the alert does not show. Never both.

#### `POST /v1/applications/{id}/remove-from-queue` (new, AA-5)

- **Auth required:** yes, with `x-csrf-token`. **Not** behind `ConvertedFeatureGuard`: the route only takes an Application out of the queue and starts nothing, and the ownership check must answer first so another Candidate's id is `404 not_found` (Gherkin R-4702), not `409 feature_not_yet_available`. Until slice E converts submission a non-Operator Candidate has no queued Application, so for them the route answers `404` (not theirs), `200` no-op (state null) or `409 application_state_conflict`.
- **Path helper:** `removeFromQueuePath(id)` in `submission.ts`. A non-UUID id is `404 not_found`.
- **Request body:** none. An absent body or exactly `{}` is accepted; any key is `400 bad_request`.
- **Behaviour.** One transaction; the Application row is taken `FOR UPDATE`, the same lock the claim takes, so a removal and a claim on one Application never both succeed (AA-5.3, Gherkin R-4407). No criteria lock, no pause check: it works during the global pause and the cost pause (AA-5.4).

  | # | Condition | Answer |
  |---|---|---|
  | 1 | The Candidate does not hold the Application (including another Candidate's id) | `404 not_found` |
  | 2 | `details_deleted_at` is set | `409 application_state_conflict` |
  | 3 | `submission_state` is null (documents ready and not queued: already removed, dropped, or never queued) | `200 Submission`, current state, nothing written (idempotent repeat, Gherkin R-4409) |
  | 4 | `submission_state` is `queued` (Queued, Queued for tomorrow, Queued again, Queued until you resume) | Remove: `submission_state = null`, `submission_kind = null`, `queued_for_local_day = null`, `updated_at = now`. Kept: documents, documents state, form read and answers, `override_*`, `attempt_number`, `marked_not_submitted_at`. One `submission_event` of kind `queue_removed` (detail null). `200 Submission`. |
  | 5 | Any other state (`submit_claimed`, `submitting`, `confirmed`, `uncertain`, `blocked`, `manual`, `not_submitted`, `declined`) | `409 application_state_conflict`, nothing changes |

- **Success response:** `200 Submission` (with `state: null` after a removal).
- **Error responses:** `400 bad_request`, `401`, `403 csrf_invalid`, `404 not_found`, `409 application_state_conflict`.
- **Effects:** no cap slot is used or freed (a queued Application holds none). The daily summary does not read `queue_removed`, so a removed Application is listed neither as skipped nor as dropped (AA-5.2). No email. A removed Application can be queued again only through the existing paths (`POST …/queue`, unchanged); the kept attempt number keeps an Uncertain fresh attempt to one (AA-5.5).

#### Activation Gate samples (changed, AA-3)

**`POST /v1/applications/{id}/sample`.** Order: `404 not_found`; `409 posting_hidden` (unchanged); already a sample → `200` (unchanged); `409 gate_passed` (unchanged); **new** `409 sample_not_allowed` (`C-AA-37`) when an override is recorded (applying or not, legacy included) or the posting's current status is not `ranked`; then `409 application_state_conflict` (unchanged). Nothing changes on a refusal.

**`POST /v1/applications/{id}/sample/approve`.** After the existing `not_a_sample`, already-approved and paused handling, the posting check reads the current status under the Job criteria share lock:
- `excluded` → `result: "excluded"`, unchanged (`C-SAMPLE-3` / `C-SAMPLE-3a`), whether or not an override is recorded.
- otherwise, an override recorded → **new** `result: "not_allowed"`. The web shows the `sample_not_allowed` message (`C-AA-37`) as the result line, then `C-SAMPLE-10`. Reachable only for a sample made before v1.24.0.
- otherwise, status not `ranked` → **new** `result: "not_ranked"`. The web shows `C-AA-36`, then `C-SAMPLE-10`.
- otherwise `pending` as before.

For `excluded`, `not_allowed` and `not_ranked` the sample is recorded as approved and ends `submission_state: not_submitted`, `submission_kind: sample`, `sample.counts: false`: nothing is queued or sent and it does not count toward the five (AA-3.2). `sampleResultSchema.result` gains `not_ranked` and `not_allowed`; exhaustive maps over it must add both. A repeat approval returns the same result with `alreadyDone: true`.

**Sample attempt pre-click check (AA-3.3).** The sample attempt now takes the Job criteria share lock at its pre-click check (as the automatic path does) and requires the posting to be visible and `ranked` with no override recorded. Otherwise nothing is clicked, the claim is undone, and the Application ends `not_submitted` (kind `sample`, `counts: false`) with a `submission_event` of kind `sample_posting_dropped` (detail: `not_ranked`, `hidden` or `override`). A later approval returns `not_ranked` (or `not_allowed` for `override`). `POST /v1/samples/prepare` is unchanged (AA-3.4): ranked, eligible postings only, and it also skips any Application with an override recorded.

#### Automatic submission (backend only, no endpoint)

- **The three checks** (AA-2.4): the claim (`claim`, under the criteria share lock), the pre-attempt check (`dropQueuedUnlessRanked`, after the browser lease, before any page opens) and the pre-click check (`markSubmitting`, before the single submit click). Each now tests "submittable" above, under the criteria share lock, with the posting's decision and visibility read in that transaction. `isSubmittableStatus(status, candidateOverrideAt)` is replaced by a decision comparison; a bare `candidate_override_at` never makes a posting submittable (legacy, AA-2.7). The unlocked queue-building pass may drop early with the same rule.
- **Drop** (AA-2.5, D8, amends EPIC-0004 AC 5.8): every queued or claimed automatic Application that fails a check is returned to documents ready, not queued: `submission_state = null`, `submission_kind = null`, `queued_for_local_day = null`. At the pre-click check the claim is also undone as today (`attempt_id = null`, `submitted_local_day = null`, `attempt_number - 1`), so the cap slot is free. Documents, answers, form read, `override_*` and `marked_not_submitted_at` are kept. This replaces the v1.6.0 to v1.23.1 drop to `not_submitted` for every posting-not-submittable drop, override or not, first or fresh attempt. Duplicate-requisition refusals and same-company holds are not drops and are unchanged.
- **Event:** one `submission_event` of kind `queued_posting_dropped` per drop, `detail` = the first reason that holds:

  | `detail` | When | `latestDrop.reason` | Daily summary Skipped reason |
  |---|---|---|---|
  | `closed` | status `evaluation_failed` with `evaluation_failure = posting_unavailable` (the posting is gone from its board) | `closed` | `posting closed` (`C-SKIP-7` short form) |
  | `hidden` | the posting is hidden for the Candidate | `not_submittable` | `C-AA-35` if an override is recorded, else `posting closed` |
  | `override_mismatch` | an override is recorded and does not apply, posting not ranked | `not_submittable` | `C-AA-35` |
  | `not_ranked` | no override, posting not ranked: re-decided by a criteria save, re-evaluated, or being re-checked (`checking`, `waiting_to_be_checked`, `not_checked`) at check time | `not_submittable` | `posting closed` (the v1.10.0 reason, unchanged) |

  The `ClaimRefusal` / `SubmitResult` value stays `posting_closed` internally; it is not an API value.
- **Binding** (AA-2.3, AA-2.6, N1): the check is a comparison at each check, not a latch. A posting that becomes ranked is submitted as ranked whatever the override stores; a decision that changes and changes back before a check still applies.
- **Unchanged** (AA-2.8): daily cap, both pauses, Activation Gate, automatic-enabled switch, duplicate and same-company rules, host pinning, egress, form-agent limits. `POST …/queue`, `mark-not-submitted` and `same-company/approve` add no override check: consent was given at creation.

#### Notifications (backend only, AA-4.6)

The outbox sender reads the override from the Application row when it renders (`emailFacts`, `dailySummaryFacts`). No API field changes. Inputs gain:
- `ConfirmedEmailInput.override` and `BlockedEmailInput.override`: `{ reason: OverrideReasonShort } | null`, non-null when a stored decision exists (legacy overrides get no line, `C-AA-33` reserved). The line is `C-AA-32` with `{reason}` from the deck's reason mapping: `weak_core_match` → `C-SKIP-4` short form, `no_core_responsibilities` → `C-SKIP-4a` short form, `uncovered_mandatory_prerequisite` → `C-AA-19` with the stored `skipDetail`, Industry-only exclusion → `C-SKIP-1` short form with industry. E1 places it after "Sent:", E2 after "Reason:". Identical in the HTML and text parts, values escaped; the `C-AA-19` `{prerequisite}` first passes through `untrusted()` (TM-F-04).
- Daily summary lines (Submitted, Uncertain Submissions, Failures) gain `override: boolean` (override recorded, legacy included); a true value appends `C-AA-34`. A Skipped posting line gets the marker when the requisition has an Application with an override recorded. A dropped line's reason follows the event `detail` table above.
- Cost-pause, access-request and access-request cap emails, and the counts, are unchanged.
- An Application whose details are deleted has no override fields, so it gets no marker.

#### Deleting detailed records (changed, AA-7.1, SEC-AA-05)

`POST /v1/applications/delete-details` and the `retention.daily` expiry also set `candidate_override_at`, `override_created_at`, `override_status`, `override_skip_reason`, `override_skip_detail` and `override_violated_rules` to null on the minimal record. No request or response change.

#### Migration `0026-apply-anyway-bounds`

Highest existing migration is `0025-apply-anyway`; this is `0026` (D19: if another branch merges a `0026` first, renumber at the merge). Frozen, pure SQL, imports nothing from the app, records its marker.

`up`, on `application`:

| Column | Type | Notes |
|---|---|---|
| `override_created_at` | `timestamptz` null | When the override was recorded. |
| `override_status` | `text` null, `check (override_status in ('skipped', 'excluded'))` | Stored decision. |
| `override_skip_reason` | `text` null | Stored decision. |
| `override_skip_detail` | `text` null | Stored decision. |
| `override_violated_rules` | `text[]` null | Stored decision, server order; `{}` for a stored skip. |

- Constraint `application_override_decision_check`: either all four stored-decision columns are null, or `override_status`, `override_violated_rules` and `override_created_at` are all non-null.
- Constraint `application_override_decision_overridable` (TM-F-03): `override_status` is null, or (`skipped`, `override_skip_reason` in `weak_core_match`, `uncovered_mandatory_prerequisite`, `no_core_responsibilities`, `unsupported_application_system`, `override_violated_rules = '{}'`), or (`excluded`, `override_skip_reason = 'violated_rule'`, `override_violated_rules` non-empty and `override_violated_rules <@ {industry, location}`). Amended by migration 0043 (D-A18).
- Legacy move (AA-2.7, AA-7.6): `update application set override_created_at = candidate_override_at, candidate_override_at = null where candidate_override_at is not null`. The time is copied; no decision is backfilled. Reason: a v1.23.x image treats a non-null `candidate_override_at` as submittable for any skipped or excluded posting, so leaving it set would let a rolled-back or still-running old image submit overrides this release refuses. The new image never writes `candidate_override_at`; it reads a non-null value (written by an old image during a rolling deploy) as a legacy override.
- No index: every read of these columns is by Application id or within the Candidate's list scan. Existing grants and the RLS policy on `application` cover the columns.
- `submission_event`: no DDL (`kind` and `detail` are free text). New kinds `queue_removed` and `sample_posting_dropped`; `queued_posting_dropped` now carries `detail`. Existing rows are unchanged (`detail` null). `submission_event_application_idx` (0015) serves the `latestDrop` read.

`down`: drop both constraints and the five columns, delete the marker. It does not copy times back into `candidate_override_at` (that would re-arm the v1.23.x behaviour). After `down`, every override is gone, an old image treats those Applications as having no override, and a queued one is dropped to `not_submitted` by its unchanged check (fail-closed). Applications this release already returned to documents ready stay there; events stay.

**Release notes (AA-7.6, CR-AA-08, SEC-AA-07) must state:** during a rolling deploy or after a rollback to v1.23.x, the old image sees no override (the migration cleared `candidate_override_at`), so it drops every queued override to `not_submitted` and submits none. An old image that creates an override during the window writes `candidate_override_at`; the new image shows it as a legacy override that never applies. `down` removes the stored decisions. Overrides made before this release never apply until the Candidate decides again (AA-2.7). Note for the PM: PRD AA-7.6 says "an older image ignores the new override fields"; that holds only because of the legacy move above, which this contract adds.

#### Release notes / deploy (v1.24.0)

Text for the PR description and the release notes (Gherkin `@manual @AA-7.6`):

- **Deploy order (TM-AA-36).** Stop the api and the worker, run `migrate`, then start the new images. Do not run `migrate` while a v1.23.x api or worker is up: an override created by the old api in that window, with no acknowledgement and for any skipped or excluded posting, could be submitted by the old worker. "Submits none" below holds only with this order.
- **Legacy move (TM-F-01).** 0026 copies `candidate_override_at` into `override_created_at` and clears it, with no decision backfilled. `application` has forced row-level security that admits only the bound Candidate, so the migration lifts it (`no force row level security`) for that one update and restores it (`force row level security`) in the same transaction. It then throws, failing the whole migration, if any row still has `candidate_override_at` set.
- **Rollback.** `down` drops both constraints and the stored decisions; it copies nothing back into `candidate_override_at`. An older (v1.23.x) image then sees no override and drops every queued override to `not_submitted` (fail-closed). Overrides made before this release never apply by their stored decision (AA-2.7); on a visible ranked posting they are submittable as ranked.
- **Untrusted text in emails (TM-F-04).** The prerequisite in `C-AA-19` (`uncovered_mandatory_prerequisite` `skip_detail`, model-extracted posting text) passes through `untrusted()` in the HTML and text parts: `://` and `www.` are defanged and the value is capped, then HTML-escaped.

#### MSW guidance for the Frontend Engineer (AA-7.4, CR-AA-06)

`apps/web/src/shared/testing/contract-handlers.ts` and feature handlers derive from this section:
- Add the six `ApiErrorCode` members and their messages from "Error format" (byte for byte; use the contracts package or the deck, never retyped prose).
- The create handler holds a fixture store of postings keyed by id, each with `status`, `skipReason`, `skipDetail`, `violatedRules`, `hidden`, and an optional existing Application. It answers by running the order-of-checks table exactly, using `isOverridableDecision` and the decision-equality helper (`overrideDecisionsEqual`) from `@eve/contracts`. It does not take a list of "ranked" ids from the test. Gherkin AA-7.4 rows are its unit tests.
- The posting-detail handler computes `applyAnyway` and `applicationId` from the same store, so the button and the create agree.
- Application fixtures always carry `override` (null or an object) on the summary and the Submission, and `posting` and `latestDrop` on the detail.
- The remove handler implements the remove table, including the `200` no-op for state null and `409 application_state_conflict` for `submit_claimed` and `submitting`.
- Sample approve fixtures may answer `not_ranked` and `not_allowed`; make-sample may answer `409 sample_not_allowed`.

#### New and changed contract exports (`@eve/contracts`)

In `discovery.ts`: `violatedRuleNameSchema`, `violatedRulesSchema`, `overrideDecisionSchema`, `OverrideDecision`, `applyAnywaySchema`, `ApplyAnyway`. In `override.ts`: `isOverridableDecision`, `overrideDecisionsEqual`, `OVERRIDABLE_SKIP_REASONS`, `VIOLATED_RULE_ORDER`, `sortViolatedRules`, `createApplicationAcknowledgementSchema`, `applicationOverrideSchema`, `ApplicationOverride`, `overrideNotAppliesReasonSchema`, `queuedPostingDroppedDetailSchema`, `latestDropSchema`, `latestDropReasonSchema`, `latestDropReasonOf`, `applicationPostingStateSchema`. In `submission.ts`: `removeFromQueuePath`, `removeFromQueueResponseSchema` (= `submissionSchema`), `submissionEventKindSchema`, `samplePostingDroppedDetailSchema`. In `errors.ts`: `APPLY_ANYWAY_ERROR_MESSAGES` (the five messages, byte for byte from the deck). Changed: `createApplicationRequestSchema` (+ `acknowledgement`), `applicationSummarySchema` (+ `override`), `applicationDetailSchema` (+ `posting`, `latestDrop`), `submissionSchema` (+ `override`), `jobPostingDetailSchema` (+ `applyAnyway`, `applicationId`), `sampleResultSchema.result` (+ `not_ranked`, `not_allowed`), `apiErrorCodeSchema` (+ six codes, after `feature_not_yet_available`).

## Sign-in page query contract

The backend sends the browser to `/sign-in` with these parameters (schema `signInPageQuerySchema`). The web app adds `reason=expired` itself.

| Parameter | Set by | Values | Page shows |
|---|---|---|---|
| `error` | backend | `cancelled`, `failed` | `C-AUTH-1` |
| `error` | backend | `account_refused` | `C-AUTH-3`, with `{email}` from `email` when present |
| `email` | backend | verified email, only with `account_refused` | used in `C-AUTH-3` |
| `next` | backend or web app | safe dashboard path | pass it back to `start` unchanged |
| `reason` | web app | `expired` | `C-AUTH-2` |

This closes the two contract gaps in `design-spec.r1.md` F0: the start URL and how it carries `next`, and the refused-versus-cancelled signal.

## Notes for the Frontend Engineer

- Use `toSafeReturnPath` from the contracts package when building `next`, so the SPA and the backend agree on what is a valid return path.
- On any `401` from the API: if `code` is `session_expired`, go to `/sign-in?next=<current path and hash>&reason=expired`; if `unauthenticated`, go to `/sign-in?next=<current path and hash>`.
- Signed-in user on `/sign-in`: either check `GET /v1/session` and redirect to `/dashboard`, or navigate to `start`, which redirects an active session to `next` without a second session.
- Cookies use the `__Host-` prefix, so they need `Secure`. Chrome and Firefox accept `Secure` cookies on `http://localhost`; Safari may not, so test local sign-in in Chrome or Firefox or over HTTPS. Use `localhost`, not `127.0.0.1` or a LAN IP, in local development.
- Slice 2: a resume upload is accepted with `202` and drafted in the background. Poll `GET /v1/career-profile` while `drafting.status` is `drafting`. Show `C-PROFILE-4` with "Try again" when it is `failed`.
- Slice 2: the setup checklist can derive its Anthropic, Career Profile and Approved Answers items from `GET /v1/ai-provider` (`approval`), `GET /v1/career-profile` (`inUse`), and `GET /v1/approved-answers`.
- Slice 2: `contract-handlers.ts` in `apps/web` must list every `ApiErrorCode`. A patch adding the new codes is in the backend report.
- Slice 3: `contract-handlers.ts` in `apps/web` must list the four new `ApiErrorCode` members. A patch is in `.runs/slice-03/levers/backend/` if web typecheck needs it.
- Slice 3: show board credit (`attribution`) as a normal followed link (no `rel="nofollow"`), as Remote OK's terms require.
- Vite dev: proxy `/v1` to the api process (for example `server.proxy: { "/v1": "http://localhost:3000" }`) and set the api's `PUBLIC_ORIGIN` to the Vite origin, so redirects land on the Vite server. Register `<PUBLIC_ORIGIN>/v1/auth/google/callback` in the Google OAuth client.

## Changelog

| Version | Date | Changes |
|---|---|---|
| v1.0.0 | 2026-10-16 | First contract: health, Google sign-in start and callback, session, logout, global auth and CSRF rules, error envelope, sign-in page query values. |
| v1.1.0 | 2026-10-17 | Slice 2. Added `GET /v1/ai-provider`, `POST /v1/ai-provider/approval`, Career Profile endpoints (`GET`, `GET versions/{n}`, `POST resume`, `PUT draft`, `POST draft/approve`, `DELETE draft`), Approved Answers CRUD, salary cards, candidate settings. Added error codes `bad_request`, `unsupported_media_type`, `payload_too_large` (CR-05, SEC-006: client errors were 500) and 10 slice 2 codes. `not_found` now also covers unknown ids. `toSafeReturnPath` decodes percent-escapes before its checks (CR-01); the `next` carried to `/sign-in` is re-checked (CR-02, SEC-005). Additive for clients except that `ApiErrorCode` has new members, so exhaustive maps over it must add them. |
| v1.2.0 | 2026-10-18 | QA-F2. Added error `resume_storage_unavailable` (503) for a resume the server cannot store, and drafting `failureReason` `storage_error`. That failure was previously `500 internal_error` with `failureReason: "provider_error"`, although Anthropic was never called. Additive: exhaustive maps over `ApiErrorCode` and over `failureReason` must add the new members. |
| v1.2.1 | 2026-10-18 | SEC-201 and SEC-202. No new endpoints, codes or fields. `resume_unreadable` now also covers files refused by the parsing limits (PDF pages, DOCX entries, uncompressed size and compression ratio, parse time and memory); such files used to stall the api. Anthropic requests always go to `https://api.anthropic.com/v1`; the `ANTHROPIC_BASE_URL` environment variable is ignored. |
| v1.3.0 | 2026-10-18 | Slice 2b. `resume_unreadable` carries `reason`: `pages`, `characters`, `docx_limits`, `parse_limits` or `no_text`; a heap-limit abort during parsing is `parse_limits`, not `no_text`. New drafting `failureReason` `draft_exists` (CR2-06), replacing a misleading `provider_error`. `droppedFactCount` now covers facts and headings whose quote doesn't support their claims, as well as quotes not found in the resume (CR2-02, SEC-203); a dropped heading's facts are counted. Salary amounts: exact 2-decimal check, maximum 100,000,000, also enforced by the database (CR2-03). Additive: exhaustive maps over `failureReason` must add `draft_exists`; `ApiErrorCode` is unchanged. |
| v1.4.0 | 2026-10-19 | Slice 3. Added `GET /v1/job-sources`, `POST /v1/job-sources/employer-list/approve`, `PUT /v1/job-sources/remote-boards/{key}/verification`, `PUT /v1/job-sources/remote-boards/{key}/enabled`, `GET /v1/job-postings`, `GET /v1/job-postings/{id}`, `POST /v1/job-postings/links`, `GET` and `PUT /v1/eligibility-settings`. New error codes `job_link_empty`, `job_link_invalid` (422), `job_source_not_verified`, `job_source_unavailable` (409). Closes the design-spec contract gaps for the Match counts, threshold and weak reason, the normalised monthly pay, the pause-wait status (`waiting_to_be_checked`) and the Job Source locator (`boardUrl`). Additive, but exhaustive maps over `ApiErrorCode` must add the four codes. |
| v1.5.0 | 2026-10-19 | Slice 4. Added `GET`/`PUT /v1/candidate-settings/contact`, `GET`/`POST /v1/applications`, `GET /v1/applications/{id}`, `POST /v1/applications/{id}/documents/generate`, `GET /v1/applications/{id}/documents/{resume\|cover-letter}.{pdf\|docx}`, `GET /v1/documents`. New error codes `application_not_eligible`, `contact_details_missing` (409), `document_not_available` (404). Closes the design-spec `C-DOC-3` claim gap (`blockedClaim`). Additive, but exhaustive maps over `ApiErrorCode` must add the three codes. |
| v1.5.1 | 2026-10-19 | Slice 4 repair wave 1. `ApplicationSummary.failure` gains `storage_error` (F-QA4-01: a file-system failure is no longer reported as `provider_error`) and `interrupted` (F-QA4-02: an Application left in `generating` by an api restart is reset to `documents_failed` at startup, so it can be generated again). No endpoint or error-code change. The web keeps its own `DocumentFailure` union, so it needs the two values and copy (designer: F-QA4-04). |
| v1.6.0 | 2026-10-20 | Slice 5. Added `GET /v1/submission/status`, `PUT /v1/submission/automatic`, `GET /v1/applications/{id}/submission`, sample make/approve/reject, queue, mark-confirmed, mark-not-submitted, manual-complete, same-company approve/decline, existing applications list/add/complete. Ten new error codes (`reason_empty`, four `existing_application_*_empty`, `gate_requirements_unmet`, `not_a_sample`, `application_state_conflict`, `automation_incomplete_not_requeueable`, `posting_declined`). `coverLetterStatus` now reports `uploaded`/`no_field`. Additive, but exhaustive maps over `ApiErrorCode` must add the ten codes. |
| v1.6.1 | 2026-10-20 | Slice 5 backend attempt 2. Added `GET /v1/submissions?view=blocked\|uncertain\|held\|attention` (rows of `ApplicationSummary` + `Submission`), so the Blocked, Uncertain and same-company lists need one request. `blockedSubReason: budget` is now produced (form agent). No error-code change; additive. |
| v1.7.0 | 2026-10-20 | Slice 5 repair FE5-B1. Added `POST /v1/samples/prepare`, `GET /v1/samples?state=…`, `GET /v1/submissions/summary`, `GET /v1/applications/{id}/form-answers`; `Submission` gains `blockedQuestion`, `markedNotSubmittedAt`, `declinedAt` (required in the strict schema, so web fixtures that build a `Submission` must add them). No error-code change. The worker's daily job now prepares samples and reads their forms. |
| v1.8.0 | 2026-10-20 | Slice 5 repair F-QA5-01. `SampleResult.result` gains `pending`: approval records the decision and queues the sample for the worker (pg-boss `submission.sample`, one job per Application, no retries), which submits it with the browser. The web polls `GET /v1/applications/{id}/submission` through `submit_claimed`/`submitting` until `state` is an outcome or `sample.state` is `awaiting_review` again (`C-SAMPLE-13`). `not_submitted` from the approval now means paused at approval. No new endpoint or error code. A blank `ANTHROPIC_API_KEY` is treated as unset (F-QA5-02). |
| v1.9.0 | 2026-10-20 | Slice 5 security repair. New error code `gate_passed` (409) on `POST /v1/applications/{id}/sample` after the gate (SEC-507, F-QA5B-01); exhaustive maps over `ApiErrorCode` must add it. No endpoint or field change. Behaviour without contract change: a Submission is Confirmed only on evidence from the page after the click that is on the application host, has no form or field error left, and was not on the page before the click; an application ID needs at least one digit (SEC-501, SEC-502). Only the worker runs crash recovery (SEC-508), and one browser session runs at a time (SEC-503). |
| v1.10.0 | 2026-10-20 | Slice 6. Added `GET /v1/notifications/status` (`notificationStatusSchema`, `NOTIFICATION_STATUS_PATH`) for `C-NOTIFY-1`, closing the design-spec r4 contract gap for the latest notification failure. No error-code change; additive. Behaviour without contract change: marking an Uncertain Submission confirmed now queues the success email (E1 "Marked confirmed by you"); an Uncertain Submission never gets its own email. |
| v1.11.0 | 2026-10-21 | Slice 7. Added `GET /v1/controls`, `PUT /v1/controls/global-pause`, `PUT /v1/controls/ceiling` (validation refusals are a `200` `result: "refused"` with the C-VAL-COST text), manual Outcomes (`GET`/`POST /v1/applications/{id}/outcomes`, `PATCH /v1/outcomes/{id}`) and deletion (`POST /v1/applications/delete-details`, `GET /v1/minimal-records`, `DELETE /v1/minimal-records/{id}`). Additive only, no exhaustive web map changes needed: optional `ApplicationSummary.detailsDeletedAt`, `FormAnswer.manualOnly`, `NotificationStatus.costPauseEmailFailedAt`; `ResumeDrafting.failureReason` gains `cost_paused`. No new `ApiErrorCode`. A pause during document generation returns the Application to `documents_ready` or `prepared` instead of a failure. |
| v1.12.0 | 2026-10-21 | Slice 8. `GET /v1/job-postings`: keyset paging (`limit` 1 to 100, default 25; opaque HMAC-protected `cursor` bound to tab and normalised filter), Posting filter (`families` comma list, any-of; `keyword` trimmed, at most 100, folded substring of the title, wildcards literal), response gains required `nextCursor` and `totalCount`; the 500-row cap is removed. Ranks stay global. `roleFamilySchema` gains `backend`, `mobile`, `devops_platform` (last tier), so exhaustive maps over `roleFamily` must add them; `jobPostingsResponseSchema` is strict, so test fakes must send the two new fields. A client still sending only `tab` now gets the first 25 rows. No new `ApiErrorCode`. Pre-filter skips customer-facing engineer titles for new postings; migration 0011 relabels stored `other` rows. |
| v1.12.1 | 2026-10-21 | Slice 8 repair F-QA8-01. `keyword` refuses C0 control characters other than whitespace (U+0000 to U+0008, U+000E to U+001F) and DEL with `400 bad_request`; a NUL used to reach Postgres and return `500 internal_error`. Whitespace controls are unchanged. New export `postingKeywordSchema` (the keyword rule alone, for client-side URL validation). No other parameter changes: `tab`, `limit`, `families` and `cursor` already refused control characters. No new `ApiErrorCode`. |
| v1.13.0 | 2026-10-21 | EPIC-0004 Job criteria (developed as v1.12.0 in parallel with slice 8; renumbered at the merge, migration `0012-job-criteria`). Added `GET`/`PUT /v1/candidate-settings/job-criteria` (`JOB_CRITERIA_PATH`, `jobCriteriaRequestSchema`, `jobCriteriaResponseSchema`) and optional `fieldErrors` on `bad_request` from that PUT. `skipReason` gains `technology_mismatch`. `JobPostingSummary.match` gains `thresholdPercent`; summaries gain `technologiesNotChecked`; the detail gains `technologies`; `JobPostingsResponse` gains `criteriaEmptyState`. Shared alias table and `normaliseTechnologyName` exported. No new `ApiErrorCode`. Full handoff: `epics/active/EPIC-0004-settings-job-criteria/api-contract.md`. |
| v1.13.1 | 2026-10-22 | Slice 8d (developed as v1.12.2 in parallel with EPIC-0004; renumbered at the merge, no migration). `keyword`: a value that is empty after `foldForKeywords` (zero-width, format, bidi, variation-selector or combining characters only) is no keyword; it used to filter to titled postings. New exports `keywordFoldsToEmpty` and `foldForKeywords`. `cursor`: a validly signed cursor with a timestamp outside year 0001 to 9999 or not a decimal integer is `400` (was `500`). The api's statement timeout (5 s) cancels a runaway query as `500 internal_error`. No new `ApiErrorCode`, endpoint or field. |
| v1.14.0 | 2026-10-21 | EPIC-0005 Stack posts (developed as v1.13.0; renumbered at the rebase onto committed EPIC-0004). Added `GET /v1/stack-posts`, `GET`/`POST /v1/stack-posts/alert-feeds`, `PUT /v1/stack-posts/alert-feeds/verification`, `DELETE /v1/stack-posts/alert-feeds/{id}`. New error code `alert_feeds_not_verified` (409); `fieldErrors` widens to a union with `stackPostsFieldErrorSchema`. Shared `buildStackSearchGroups`, `maskAlertFeedUrl`, `ALERT_FEED_URL_PATTERN`. Exhaustive maps over `ApiErrorCode` must add the code. Full handoff: `epics/active/EPIC-0005-stack-posts-watch/api-contract.md`. |
| v1.15.0 | 2026-10-22 | EPIC-0004 SEC-006 (developed as v1.14.0 in parallel with EPIC-0005; renumbered at the merge). `PUT /v1/candidate-settings/job-criteria` is limited to 10 attempts per 60 s per session, sliding window, in the api process. The next attempt is `429 too_many_requests` with a `Retry-After` header in whole seconds; nothing is stored or re-decided. Missing-session and CSRF refusals come first and are not counted; a `400` attempt is counted. New error code `too_many_requests` (429); exhaustive maps over `ApiErrorCode` must add it. No endpoint or field change. Full handoff: `epics/active/EPIC-0004-settings-job-criteria/api-contract.r3.md`. |
| v1.15.1 | 2026-10-22 | EPIC-0005 follow-ups (patch; developed as v1.14.1 in parallel with SEC-006; renumbered at the merge). Stack posts field problem `invalid_characters` (fields `label`, `verificationBasis`); label and basis counted in code points after trimming, control characters refused (a raw NUL is a 400, not a 500); `PUT /v1/stack-posts/alert-feeds/verification` reports `future_date` with the other field errors. New helpers `codePointLength`, `hasDisallowedControlCharacters`. No route, status, error code or response shape changes. Full handoff: `epics/active/EPIC-0005-stack-posts-watch/api-contract.md`. |
| v1.15.2 | 2026-10-23 | EPIC-0005 follow-ups batch 2 (patch, run epic-0005-g). Stack posts `invalid_characters` on `label` and `verificationBasis` also covers C1 controls (U+0080 to U+009F), bidi controls (U+061C, U+200E, U+200F, U+202A to U+202E, U+2066 to U+2069), U+200B, U+2060 and U+FEFF; ZWNJ, ZWJ and U+00A0 stay allowed, and a value v1.15.1 stored is now a 400 field error. `POST /v1/stack-posts/alert-feeds` may answer `503 service_unavailable` with `Retry-After: 5` when a database lock wait times out; nothing is stored and the same request may be retried. No new error code, field problem, route, response shape or migration. Full handoff: `epics/active/EPIC-0005-stack-posts-watch/api-contract.md`. |
| v1.16.0 | 2026-10-22 | EPIC-0003 slice A (numbered v1.12.0 on its branch, then v1.13.0 after slice 8, v1.14.0 after EPIC-0004, and v1.16.0 on merge after EPIC-0005, SEC-006, the EPIC-0005 follow-ups v1.15.1 and follow-ups batch 2 v1.15.2). Migration `0014-access-request` (was `0012-access-request`, then `0013-access-request`). Added `GET /v1/public/access-requests/proof` and `POST /v1/public/access-requests` (`access-request.ts`: paths, limits, `accessRequestProofSchema`, `accessRequestBodySchema`, `accessRequestAcceptedSchema`, `accessRequestFieldCodeSchema`, `normalizeAccessRequest`, `countCodePoints`, `trimAccessRequestEmail`). New error codes `origin_forbidden` (403), `access_request_invalid` (400), `rate_limited_ip` and `rate_limited_global` (429); the error envelope gains optional `fields`, present only with `access_request_invalid`. `NotificationStatus` gains optional `accessRequests`. `@Public()` now applies to safe methods only. Additive, but exhaustive maps over `ApiErrorCode` must add the four codes. |
| v1.17.0 | 2026-10-23 | Slice 9, automatic 12-month expiry (developed as v1.16.0 in parallel with EPIC-0003; renumbered at the merge). Added `GET /v1/retention` (`RETENTION_PATH`, `retentionResponseSchema`), `ApplicationSummary.expiresOn` (WAT date or null), `GET /v1/applications?retention=due\|waiting` (`applicationsRetentionFilterSchema`; unknown values ignored), `MinimalRecord.deletedBy` (`candidate`\|`expiry`). Worker job `retention.daily`, api orphan-file sweep, daily summary line, migration `0015-retention` (developed as `0014-retention`). No new `ApiErrorCode`. |
| v1.18.0 | 2026-10-25 | EPIC-0006 role relevance (merged first). Documented in `epics/active/EPIC-0006-role-relevance-filter/api-contract.r1.md`, including `posting_hidden` (409) and `POST /v1/job-postings/check-again`. |
| v1.19.0 | 2026-10-27 | EPIC-0007 Phase 1 hiring search links (merged first). Documented in `epics/active/EPIC-0007-hiring-posts/api-contract.r1.md`, including `GET /v1/stack-posts/hiring-search-inputs`. |
| v1.20.0 | 2026-10-27 | EPIC-0007 Phase 3 Hiring Alert feeds and Hiring posts (merged first). Documented in `epics/active/EPIC-0007-hiring-posts/api-contract.r1.md`, including the `hiring-feeds` and `hiring-posts` routes and the `in_other_list` field problem. |
| v1.21.0 | 2026-10-27 | EPIC-0002 A2 (developed as v1.18.0 in parallel with EPIC-0006, renumbered to v1.19.0 at that merge in run a2e, then to v1.21.0 after EPIC-0007's v1.19.0 and v1.20.0 in run a2i, D19). Added `GET /v1/me` (`me.ts`: `ME_PATH`, `meResponseSchema`, `convertedFeatureSchema`, `capabilitySchema`). New error code `feature_not_yet_available` (409); the error envelope gains optional `feature`, present only with that code. The guarded route list is in "EPIC-0002 A2" above. The five shared writes (job sources, eligibility settings, AI provider approval) are Operator-only: 404 for anyone else. A 500 on an authenticated request is logged with the Candidate ID. Additive, but exhaustive maps over `ApiErrorCode` must add the code. |
| v1.22.0 | 2026-10-28 | EPIC-0008 Stack posts Alert feeds per Candidate (developed as v1.21.0 in parallel with EPIC-0002 A2; renumbered at the merge, D19). Documented in `epics/active/EPIC-0008-stack-feeds-per-user/api-contract.md`. `PUT /v1/stack-posts/alert-feeds/verification` writes the caller's own record and has no role check (no `404`); `GET /v1/stack-posts/alert-feeds` `verification` is the caller's own record or `null`; registration gates on the caller's own record. Migration `0024-alert-feed-candidate-verification`. r2 (OWN-1): `GET /v1/stack-posts/alert-feeds` and `GET /v1/stack-posts/hiring-feeds` (and both verification `PUT` responses, which share their schemas) gain the required `globalPaused: boolean`, the global pause flag only; `alertFeedsResponseSchema` and `hiringAlertFeedsResponseSchema` stay strict, so a client built before v1.22.0 rejects the new field until it reloads. No path, request field, code or message change. |
| v1.23.0 | 2026-10-28 | Apply anyway (developed as v1.17.0; renumbered at the merge after EPIC-0008, D19). `POST /v1/applications` accepts `skipped` and `excluded` postings as well as `ranked`; `application_not_eligible` now covers only `checking`, `waiting_to_be_checked` and `evaluation_failed`, with a new message. A hidden posting is still `409 posting_hidden`. Migration `0025-apply-anyway` (developed as `0015-apply-anyway`) adds `application.candidate_override_at`. Automatic submission keeps a queued override whose posting is skipped or excluded and still visible. No new route, field or error code. |
| v1.23.1 | 2026-10-29 | EPIC-0008 hardening (SEC-E8-02). `PUT /v1/stack-posts/alert-feeds/verification` refuses any `content-type` other than `application/json` with a plain `400 bad_request` and no write, as the Hiring verification PUT does. Documented in `epics/active/EPIC-0008-stack-feeds-per-user/api-contract.md`. No schema, code or message change. |
| v1.24.0 | 2026-10-29 | Apply anyway: bounds and consent (repair of #55, `prd-apply-anyway.md` r1, D1 to D8, N1). `POST /v1/applications` gains `acknowledgement: { confirmed: true, decision }`, a fixed order of checks and four new refusals: `override_not_allowed`, `override_acknowledgement_missing`, `override_decision_changed`, `override_application_state` (409); `application_not_eligible` adds `not_checked`. Only weak-Match skips and Industry-only exclusions are overridable; the override stores the decision and applies only while it equals the current one or the posting is ranked. An existing markable Application is marked instead of created. `JobPostingDetail` gains `applyAnyway` and `applicationId`; `ApplicationSummary` and `Submission` gain `override` (`applies`, `notAppliesReason`); `ApplicationDetail` gains `posting` and `latestDrop`. New `POST /v1/applications/{id}/remove-from-queue`. `POST …/sample` gains `409 sample_not_allowed`; `SampleResult.result` gains `not_ranked` and `not_allowed`; the sample pre-click check requires a ranked posting. Every posting-not-submittable drop now returns the Application to documents ready (was `not_submitted`) and logs `queued_posting_dropped` with a `detail`. Override fields are cleared on detail deletion. Emails mark overrides. Migration `0026-apply-anyway-bounds` (five `override_*` columns; legacy `candidate_override_at` moved to `override_created_at` with no decision). Six new `ApiErrorCode` members; strict schemas gain required keys, so fakes and exhaustive maps must add them. Unreleased; r2 note (2026-10-30, PRD r2, N2): "Applies" also requires an overridable stored decision, with constraint `application_override_decision_overridable`; new "Release notes / deploy" subsection (TM-AA-36, TM-F-01, rollback, TM-F-04). |
| v1.25.0 | 2026-10-31 | EPIC-0002 B1 Job Preferences in the rules (developed as v1.23.0 after EPIC-0008's v1.22.0; renumbered v1.24.0 at the merge after apply anyway's v1.23.0 and EPIC-0008 hardening's v1.23.1, then v1.25.0 at the merge after apply anyway bounds' v1.24.0, D19). Added `GET`/`PUT /v1/me/preferences` and `GET /v1/me/preferences/versions` (D40) in `preferences.ts`. New error codes `preferences_stale` and `timezone_change_rate_limited` (409); the envelope gains `currentVersion` and `timeZoneLockedUntil`, and `fieldErrors` widens with `preferencesFieldErrorSchema`. `skipReasonSchema` gains `excluded_role_family` and `keyword_mismatch`; `postingsTabSchema` gains `excluded_family`, and `skipped` no longer holds `excluded_role_family`. `PUT /v1/eligibility-settings` removed (404); the `GET` stays. `too_many_requests` also covers `PUT /v1/me/preferences` (10 per 60 s per session). D41: the first time zone set is free. Migration `0027` adds `candidate_posting.preferences_version`. D44: `ruleNameSchema` gains `seniority` and `employment_type` (seven stored rules, after `industry`). Exhaustive maps over `ApiErrorCode`, `SkipReason`, `RuleNameValue` and the tab must add the new members. D47 (owner decision, 2026-10-31): `queued_posting_preferences_changed` is logged only for a keyword skip, an excluded role family or a failed Eligibility re-check; every other drop logs `queued_posting_dropped` (as v1.24.0 requires). |
| v1.25.1 | 2026-11-01 | EPIC-0002 B1 patch (code review CR-B1-02, architecture r6 "B1 amendment (code review CR-B1-02)"). Corrects the B1 "Queued Applications" paragraph: the Eligibility re-check runs for every queued Application the check finds submittable, whether or not an Apply anyway override (or a legacy `candidate_override_at`) is recorded. It runs at the claim, the locked check in `submit` and the pre-click check. A rule the stored result had not violated and the current Job Preferences version violates drops it with `queued_posting_preferences_changed` and detail `not_ranked`, and nothing is submitted. The earlier sentence exempting overrides contradicted v1.24.0, under which an override never covers an Eligibility violation. No route, field, schema, error code or message change. |
| v1.28.0 | 2026-11-10 | Manual apply lane (owner decision 2026-11-10). `tab` gains `manual`: the postings skipped only because Eve cannot submit through the employer's system (`skipReason: "unsupported_application_system"`). Those rows leave `skipped` (Not a match) and appear on `manual` alone; `all` still lists them. `isOverridableDecision` now accepts that skip reason, so the existing create-for-posting path can prepare documents for a manual posting; the posting's `applyMode` stays `manual`, so the submission layer still refuses to queue or send it, and the web shows the same consent dialog with manual copy. Additive: exhaustive maps over `postingsTabSchema` must add `manual`. No new error code, endpoint or response field. |
| v1.29.0 | 2026-11-10 | Lead pipeline (owner decision 2026-11-10, "all-in-one" job search). Added `GET /v1/leads`, `PUT /v1/leads/{jobPostingId}` (`{ stage }`) and `DELETE /v1/leads/{jobPostingId}`. A lead is the Candidate's own stage for a posting they hold — `saved`, `applied`, `interviewing`, `offer`, `rejected` — independent of an Application, so manual-apply jobs are trackable too. Migration 0038 adds the `lead` table (forced RLS, Candidate policy, one row per Candidate and posting, cascade from `candidate_posting`). `PUT` on a posting the Candidate does not hold is `404 not_found`; an unknown stage or a malformed id is `400 bad_request`. Additive: no change to any existing route, field or error code. |
| v1.30.0 | 2026-11-10 | EPIC-0009 blocked claim detail. `ApplicationSummary` (and so the detail, list item, create response, submission rows and sample rows) gains optional, nullable `blockedClaimCause` (a bounded string, today one of `unsupported_terms`, `number_order`, `no_fact`, `contact_detail`, `names_target`, `unknown_fact`, `not_confirmed`; clients treat any other value as unknown), `blockedClaimTerms` (at most 20 strings of 1 to 120 units, as written, only for the first three causes) and `blockedClaimMoreTerms` (integer ≥ 0, sent with the terms). The api leaves null keys out. New exports `BLOCKED_CLAIM_CAUSES`, `blockedClaimCauseSchema`, `BLOCKED_CLAIM_TERMS_CAUSES`, `BLOCKED_CLAIM_TERMS_LIMIT`, `BLOCKED_CLAIM_TERM_MAX`. `POST /v1/applications/{id}/documents/generate` from `documents_blocked` returns its documented `202` (it was a `500`). Migration 0039. Web deploys first. No new route, field on a request, status code or error code. |
| v1.31.0 | 2026-11-10 | EPIC-0014 Outreach messages. Added `GET /v1/applications/{id}/outreach`, `POST /v1/applications/{id}/outreach/{kind}/write` (no body) and `PUT /v1/applications/{id}/outreach/{kind}/reader-name` in `outreach.ts`: `outreachKindSchema`, `outreachRunStatusSchema`, `outreachItemSchema` (required nullable `firstFailedSentence`, a quote returned only with `lastFailure: "blocked"`), `outreachResponseSchema` (`items`, `approvedProfileVersion`) and `readerNameRequestSchema`. New error code `outreach_reader_name_invalid` (422); exhaustive maps over `ApiErrorCode` must add it. Additive: no existing route, schema, status or field changes; Application summary and detail are untouched. Migration 0040. |
| v1.32.0 | 2026-11-21 | FEAT-0017 job added skills, behind `ADDED_FACTS_ENABLED` (off: new routes 404, new keys absent). New `added-facts.ts`: `GET`/`POST /v1/applications/{id}/added-facts`, `PATCH`/`DELETE …/added-facts/{factId}` (`expectedVersion` in body or query), `POST …/added-facts/confirm` (confirms and queues, returns `Submission`); `addedFactsViewSchema`, `addedFactSchema`, `addedFactUsedSchema`, `applicationMatchSchema`, request and response schemas, `ADDED_FACT_LIMITS` (10 one-liners, 40 skill-only, 300 characters). `ApplicationDetail.addedFacts` and `TailoredDocument.addedFactsUsed` (optional). Blocked causes gain `skill_only_in_bullet` and `added_fact_hedge` (no terms). Queue drop details gain `documents_stale`, `added_facts_unconfirmed`. New error codes `added_facts_frozen`, `added_facts_busy`, `added_facts_conflict`, `documents_stale`, `added_facts_not_lifted`, `added_facts_confirmation_required` (409), `added_facts_invalid`, `added_facts_limit` (422, with `addedFactFieldErrorSchema` `fieldErrors`); exhaustive maps over `ApiErrorCode` must add them. `POST …/queue`, `…/sample`, `…/sample/approve` gain `documents_stale`; `…/queue` gains `added_facts_confirmation_required`. Migration 0042. |
