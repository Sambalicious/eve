import {
  apiErrorResponseSchema,
  CSRF_HEADER,
  type ApiErrorCode,
} from "@job-assistant/contracts"

/** An error response from the API. `code` is null when the body is not the contract envelope. */
export class ApiError extends Error {
  readonly status: number
  readonly code: ApiErrorCode | null

  constructor(status: number, code: ApiErrorCode | null, message: string) {
    super(message)
    this.name = "ApiError"
    this.status = status
    this.code = code
  }
}

type ApiRequest =
  | { method?: "GET" }
  | { method: "POST" | "PUT" | "PATCH" | "DELETE"; csrfToken: string }

/**
 * Sends a request to the API on the dashboard's own origin, with the session
 * cookie, and returns the response when it is a success. Any other status
 * becomes an `ApiError`. State-changing methods carry the CSRF token.
 */
export async function apiRequest(
  path: string,
  request: ApiRequest = {}
): Promise<Response> {
  const response = await fetch(new URL(path, window.location.origin), {
    method: request.method ?? "GET",
    credentials: "same-origin",
    cache: "no-store",
    headers: buildHeaders(request),
  })
  if (!response.ok) throw await toApiError(response)
  return response
}

/** True for the 401 the API returns when there is no valid session. */
export function isUnauthorizedError(error: unknown): error is ApiError {
  return error instanceof ApiError && error.status === 401
}

function buildHeaders(request: ApiRequest): Headers {
  const headers = new Headers({ accept: "application/json" })
  if ("csrfToken" in request) headers.set(CSRF_HEADER, request.csrfToken)
  return headers
}

async function toApiError(response: Response): Promise<ApiError> {
  const body: unknown = await response.json().catch(() => null)
  const envelope = apiErrorResponseSchema.safeParse(body)
  if (!envelope.success) {
    return new ApiError(response.status, null, `HTTP ${response.status}`)
  }
  const { code, message } = envelope.data.error
  return new ApiError(response.status, code, message)
}
