import { SESSION_PATH, sessionResponseSchema } from "@job-assistant/contracts"

import { apiRequest } from "@/shared/api"
import type { Session } from "../model/session"

/**
 * Confirms the session and reads its CSRF token. Rejects with a 401 `ApiError`
 * (`unauthenticated` or `session_expired`) when there is no valid session.
 */
export async function fetchSession(): Promise<Session> {
  const response = await apiRequest(SESSION_PATH)
  const body = sessionResponseSchema.parse(await response.json())
  return { csrfToken: body.csrfToken }
}
