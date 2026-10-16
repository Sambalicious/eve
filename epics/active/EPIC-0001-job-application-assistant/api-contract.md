# EPIC-0001 API contract handoff, slice 1 (foundation)

Owner: Backend Engineer. Version `v1.0.0`. Source of truth for types and schemas: `packages/contracts` (`@job-assistant/contracts`). Import constants and schemas from that package; do not retype them.

Scope is slice 1 only: health, Google sign-in, session, logout, and the global auth rule. Every later /v1 endpoint inherits the rules in "Authentication" and "Error format".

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

| `code` | HTTP | `message` (exact) | When |
|---|---|---|---|
| `unauthenticated` | 401 | `Sign in to continue.` | No session cookie on a guarded route. |
| `session_expired` | 401 | `Your session ended. Sign in with Google again to continue where you left off.` | A session cookie the server no longer holds: idle-expired, logged out, or never issued. The row is deleted and the cookie cleared. |
| `csrf_invalid` | 403 | `The request is missing a valid CSRF token.` | State-changing request on a guarded route with a missing or wrong `x-csrf-token`. Checked after the session. |
| `not_found` | 404 | `Not found.` | Unknown route. |
| `service_unavailable` | 503 | `The service is unavailable. Try again shortly.` | `GET /v1/health` when Postgres does not answer. |
| `internal_error` | 500 | `Something went wrong.` | Any unhandled server error. Details go to the server log only. |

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
- Vite dev: proxy `/v1` to the api process (for example `server.proxy: { "/v1": "http://localhost:3000" }`) and set the api's `PUBLIC_ORIGIN` to the Vite origin, so redirects land on the Vite server. Register `<PUBLIC_ORIGIN>/v1/auth/google/callback` in the Google OAuth client.

## Changelog

| Version | Date | Changes |
|---|---|---|
| v1.0.0 | 2026-10-16 | First contract: health, Google sign-in start and callback, session, logout, global auth and CSRF rules, error envelope, sign-in page query values. |
