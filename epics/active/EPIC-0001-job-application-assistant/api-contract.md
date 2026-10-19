# EPIC-0001 API contract handoff, slices 1 and 2

Owner: Backend Engineer. Version `v1.3.0`. Source of truth for types and schemas: `packages/contracts` (`@job-assistant/contracts`). Import constants and schemas from that package; do not retype them.

Scope: slice 1 (health, Google sign-in, session, logout, global auth rule) and slice 2 (AI provider approval, Career Profile, Approved Answers, salary answers, work authorization). Every /v1 endpoint follows the rules in "Authentication" and "Error format".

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

v1.3.0: `resume_unreadable` also carries `reason` (schema `resumeRefusalReasonSchema`), which names the limit and never file content:

```json
{ "error": { "code": "resume_unreadable", "message": "Couldn't draft a Career Profile from this file.", "reason": "pages" } }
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
| `service_unavailable` | 503 | `The service is unavailable. Try again shortly.` | `GET /v1/health` when Postgres does not answer. |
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
- **Error responses:** `400`, `401`, `403`.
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

### Every other `/v1` route (later slices)

- **Auth required:** yes, enforced by a global guard. A new controller is protected without opting in; only `@Public()` opts out.
- Unauthenticated: `401 unauthenticated` or `401 session_expired`, error envelope only, and the handler does not run, so no state changes. This is the backend behaviour behind every "An unauthenticated request cannot ..." and "Unauthenticated requests receive no data" scenario.
- State-changing methods also need `x-csrf-token`, else `403 csrf_invalid` with the handler not run.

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
- Vite dev: proxy `/v1` to the api process (for example `server.proxy: { "/v1": "http://localhost:3000" }`) and set the api's `PUBLIC_ORIGIN` to the Vite origin, so redirects land on the Vite server. Register `<PUBLIC_ORIGIN>/v1/auth/google/callback` in the Google OAuth client.

## Changelog

| Version | Date | Changes |
|---|---|---|
| v1.0.0 | 2026-10-16 | First contract: health, Google sign-in start and callback, session, logout, global auth and CSRF rules, error envelope, sign-in page query values. |
| v1.1.0 | 2026-10-17 | Slice 2. Added `GET /v1/ai-provider`, `POST /v1/ai-provider/approval`, Career Profile endpoints (`GET`, `GET versions/{n}`, `POST resume`, `PUT draft`, `POST draft/approve`, `DELETE draft`), Approved Answers CRUD, salary cards, candidate settings. Added error codes `bad_request`, `unsupported_media_type`, `payload_too_large` (CR-05, SEC-006: client errors were 500) and 10 slice 2 codes. `not_found` now also covers unknown ids. `toSafeReturnPath` decodes percent-escapes before its checks (CR-01); the `next` carried to `/sign-in` is re-checked (CR-02, SEC-005). Additive for clients except that `ApiErrorCode` has new members, so exhaustive maps over it must add them. |
| v1.2.0 | 2026-10-18 | QA-F2. Added error `resume_storage_unavailable` (503) for a resume the server cannot store, and drafting `failureReason` `storage_error`. That failure was previously `500 internal_error` with `failureReason: "provider_error"`, although Anthropic was never called. Additive: exhaustive maps over `ApiErrorCode` and over `failureReason` must add the new members. |
| v1.2.1 | 2026-10-18 | SEC-201 and SEC-202. No new endpoints, codes or fields. `resume_unreadable` now also covers files refused by the parsing limits (PDF pages, DOCX entries, uncompressed size and compression ratio, parse time and memory); such files used to stall the api. Anthropic requests always go to `https://api.anthropic.com/v1`; the `ANTHROPIC_BASE_URL` environment variable is ignored. |
| v1.3.0 | 2026-10-18 | Slice 2b. `resume_unreadable` carries `reason`: `pages`, `characters`, `docx_limits`, `parse_limits` or `no_text`; a heap-limit abort during parsing is `parse_limits`, not `no_text`. New drafting `failureReason` `draft_exists` (CR2-06), replacing a misleading `provider_error`. `droppedFactCount` now covers facts and headings whose quote doesn't support their claims, as well as quotes not found in the resume (CR2-02, SEC-203); a dropped heading's facts are counted. Salary amounts: exact 2-decimal check, maximum 100,000,000, also enforced by the database (CR2-03). Additive: exhaustive maps over `failureReason` must add `draft_exists`; `ApiErrorCode` is unchanged. |
