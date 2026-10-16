import {
  type CanActivate,
  type ExecutionContext,
  Injectable,
} from "@nestjs/common"
import { Reflector } from "@nestjs/core"
import { CSRF_HEADER } from "@job-assistant/contracts"
import type { FastifyRequest } from "fastify"
import { timingSafeEqual } from "node:crypto"

import { ApiException } from "../http/api-exception.js"
import { SESSION_COOKIE } from "./cookies.js"
import { IS_PUBLIC } from "./public.decorator.js"
import { type ActiveSession, SessionService } from "./session.service.js"

const SAFE_METHODS = new Set(["GET", "HEAD", "OPTIONS"])

declare module "fastify" {
  interface FastifyRequest {
    dashboardSession?: ActiveSession
  }
}

/**
 * Global guard: every route needs an active session unless marked `@Public()`.
 * State-changing methods also need the session's CSRF token in `x-csrf-token`.
 */
@Injectable()
export class AuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly sessions: SessionService
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    if (this.isPublic(context)) return true

    const request = context.switchToHttp().getRequest<FastifyRequest>()
    const lookup = await this.sessions.resume(request.cookies[SESSION_COOKIE])
    if (lookup.kind === "missing") throw new ApiException("unauthenticated")
    if (lookup.kind === "expired") throw new ApiException("session_expired")

    if (!SAFE_METHODS.has(request.method) && !hasMatchingCsrf(request, lookup.session)) {
      throw new ApiException("csrf_invalid")
    }
    request.dashboardSession = lookup.session
    return true
  }

  private isPublic(context: ExecutionContext): boolean {
    return (
      this.reflector.getAllAndOverride<boolean>(IS_PUBLIC, [
        context.getHandler(),
        context.getClass(),
      ]) === true
    )
  }
}

function hasMatchingCsrf(request: FastifyRequest, session: ActiveSession): boolean {
  const header = request.headers[CSRF_HEADER]
  if (typeof header !== "string") return false
  const presented = Buffer.from(header)
  const expected = Buffer.from(session.csrfToken)
  return presented.length === expected.length && timingSafeEqual(presented, expected)
}
