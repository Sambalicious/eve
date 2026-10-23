import {
  type ArgumentsHost,
  Catch,
  type ExceptionFilter,
  HttpException,
  HttpStatus,
  Logger,
} from "@nestjs/common"
import type { ApiErrorCode, ApiErrorResponse } from "@eve/contracts"
import type { FastifyReply } from "fastify"
import pg from "pg"

import { API_ERROR_MESSAGES, ApiException } from "./api-exception.js"

/** Client errors Fastify or Nest raise before a handler runs, mapped to contract codes (CR-05). */
const CLIENT_ERROR_CODES: ReadonlyMap<number, ApiErrorCode> = new Map([
  [HttpStatus.BAD_REQUEST, "bad_request"],
  [HttpStatus.NOT_FOUND, "not_found"],
  [HttpStatus.PAYLOAD_TOO_LARGE, "payload_too_large"],
  [HttpStatus.UNSUPPORTED_MEDIA_TYPE, "unsupported_media_type"],
])
import { SESSION_COOKIE, clearCookieOptions } from "../auth/cookies.js"

/** Renders every error as the contract envelope. Never echoes internal details. */
@Catch()
export class ApiExceptionFilter implements ExceptionFilter {
  private readonly logger = new Logger(ApiExceptionFilter.name)

  catch(exception: unknown, host: ArgumentsHost): void {
    const reply = host.switchToHttp().getResponse<FastifyReply>()
    const { status, code } = this.classify(exception)
    if (code === "unauthenticated" || code === "session_expired") {
      reply.clearCookie(SESSION_COOKIE, clearCookieOptions)
    }
    if (exception instanceof ApiException && (code === "too_many_requests" || code === "service_unavailable") && exception.retryAfterSeconds !== undefined) {
      reply.header("retry-after", String(exception.retryAfterSeconds))
    }
    const reason = exception instanceof ApiException && code === "resume_unreadable" ? exception.reason : undefined
    const fieldErrors = exception instanceof ApiException && code === "bad_request" && exception.fieldErrors?.length ? [...exception.fieldErrors] : undefined
    const body: ApiErrorResponse = {
      error: { code, message: API_ERROR_MESSAGES[code], ...(reason ? { reason } : {}), ...(fieldErrors ? { fieldErrors } : {}) },
    }
    reply.status(status).send(body)
  }

  private classify(exception: unknown): { status: number; code: ApiErrorCode } {
    if (exception instanceof ApiException) {
      return { status: exception.getStatus(), code: exception.code }
    }
    const clientStatus = clientErrorStatus(exception)
    const clientCode = clientStatus === undefined ? undefined : CLIENT_ERROR_CODES.get(clientStatus)
    if (clientStatus !== undefined && clientCode !== undefined) {
      this.logger.debug?.(`Client error ${clientStatus}: ${clientCode}`)
      return { status: clientStatus, code: clientCode }
    }
    this.logger.error(describeServerError(exception))
    return { status: HttpStatus.INTERNAL_SERVER_ERROR, code: "internal_error" }
  }
}

/**
 * The 4xx status of an error a client caused: Nest's HttpException, or a Fastify
 * error carrying `statusCode` (malformed JSON, unsupported media type, body limit).
 */
function clientErrorStatus(exception: unknown): number | undefined {
  const status =
    exception instanceof HttpException
      ? exception.getStatus()
      : exception instanceof Error && "statusCode" in exception && typeof exception.statusCode === "number"
        ? exception.statusCode
        : undefined
  return status !== undefined && status >= 400 && status < 500 ? status : undefined
}

/**
 * The log line for a 500. Slice 8d (8d.12, SEC-803): a Postgres error is logged
 * by its SQLSTATE only (for example `57014` when the statement timeout cancels a
 * query). Its message can quote parameter values, and the SQL text and
 * parameters are never logged.
 */
export function describeServerError(exception: unknown): string {
  if (exception instanceof pg.DatabaseError) return `Database error ${exception.code ?? "unknown"}`
  return exception instanceof Error ? `${exception.name}: ${exception.message}` : "Unknown error"
}
