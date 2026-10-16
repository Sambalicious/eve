import {
  CSRF_HEADER,
  LOGOUT_PATH,
  SESSION_PATH,
  type ApiErrorCode,
  type ApiErrorResponse,
  type SessionResponse,
} from "@job-assistant/contracts"
import { http, HttpResponse } from "msw"

/** A CSRF token shaped like the contract's: base64url, 43 characters. */
export const TEST_CSRF_TOKEN = "dGVzdC1jc3JmLXRva2VuLWZvci12aXRlc3QtcnVucy0"

/** Exact messages from api-contract.md, "Error format". */
const ERROR_MESSAGES = {
  unauthenticated: "Sign in to continue.",
  session_expired:
    "Your session ended. Sign in with Google again to continue where you left off.",
  csrf_invalid: "The request is missing a valid CSRF token.",
  not_found: "Not found.",
  service_unavailable: "The service is unavailable. Try again shortly.",
  internal_error: "Something went wrong.",
} as const satisfies Record<ApiErrorCode, string>

const ERROR_STATUS = {
  unauthenticated: 401,
  session_expired: 401,
  csrf_invalid: 403,
  not_found: 404,
  service_unavailable: 503,
  internal_error: 500,
} as const satisfies Record<ApiErrorCode, number>

export function apiErrorResponse(code: ApiErrorCode) {
  const body: ApiErrorResponse = { error: { code, message: ERROR_MESSAGES[code] } }
  return HttpResponse.json(body, { status: ERROR_STATUS[code] })
}

/** `GET /v1/session` for a signed-in Candidate. */
export const signedInSession = http.get(SESSION_PATH, () => {
  const body: SessionResponse = { csrfToken: TEST_CSRF_TOKEN }
  return HttpResponse.json(body, { headers: { "cache-control": "no-store" } })
})

export const noSession = http.get(SESSION_PATH, () =>
  apiErrorResponse("unauthenticated")
)

export const expiredSession = http.get(SESSION_PATH, () =>
  apiErrorResponse("session_expired")
)

/** `POST /v1/auth/logout`: 204 with the right CSRF header, 403 otherwise. */
export const logoutEndpoint = http.post(LOGOUT_PATH, ({ request }) => {
  if (request.headers.get(CSRF_HEADER) !== TEST_CSRF_TOKEN) {
    return apiErrorResponse("csrf_invalid")
  }
  return new HttpResponse(null, { status: 204 })
})

/** Default handlers: an unauthenticated browser, as on first visit. */
export const defaultHandlers = [noSession, logoutEndpoint]
