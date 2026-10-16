import {
  type ArgumentsHost,
  Catch,
  type ExceptionFilter,
  HttpException,
  HttpStatus,
  Logger,
} from "@nestjs/common"
import type { ApiErrorCode, ApiErrorResponse } from "@job-assistant/contracts"
import type { FastifyReply } from "fastify"

import { API_ERROR_MESSAGES, ApiException } from "./api-exception.js"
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
    const body: ApiErrorResponse = { error: { code, message: API_ERROR_MESSAGES[code] } }
    reply.status(status).send(body)
  }

  private classify(exception: unknown): { status: number; code: ApiErrorCode } {
    if (exception instanceof ApiException) {
      return { status: exception.getStatus(), code: exception.code }
    }
    if (exception instanceof HttpException && exception.getStatus() === HttpStatus.NOT_FOUND) {
      return { status: HttpStatus.NOT_FOUND, code: "not_found" }
    }
    this.logger.error(
      exception instanceof Error ? `${exception.name}: ${exception.message}` : "Unknown error"
    )
    return { status: HttpStatus.INTERNAL_SERVER_ERROR, code: "internal_error" }
  }
}
