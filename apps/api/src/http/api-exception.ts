import { HttpException, HttpStatus } from "@nestjs/common"
import type { ApiErrorCode } from "@job-assistant/contracts"

const STATUS_BY_CODE: Record<ApiErrorCode, HttpStatus> = {
  unauthenticated: HttpStatus.UNAUTHORIZED,
  session_expired: HttpStatus.UNAUTHORIZED,
  csrf_invalid: HttpStatus.FORBIDDEN,
  not_found: HttpStatus.NOT_FOUND,
  service_unavailable: HttpStatus.SERVICE_UNAVAILABLE,
  internal_error: HttpStatus.INTERNAL_SERVER_ERROR,
}

/** Message text for each error code. These strings are part of the API contract. */
export const API_ERROR_MESSAGES: Record<ApiErrorCode, string> = {
  unauthenticated: "Sign in to continue.",
  session_expired:
    "Your session ended. Sign in with Google again to continue where you left off.",
  csrf_invalid: "The request is missing a valid CSRF token.",
  not_found: "Not found.",
  service_unavailable: "The service is unavailable. Try again shortly.",
  internal_error: "Something went wrong.",
}

/** An HTTP error carrying a contract error code. The filter renders it. */
export class ApiException extends HttpException {
  constructor(readonly code: ApiErrorCode) {
    super(API_ERROR_MESSAGES[code], STATUS_BY_CODE[code])
  }
}
