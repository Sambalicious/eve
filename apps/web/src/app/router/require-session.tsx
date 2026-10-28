import { useQuery } from "@tanstack/react-query"
import { Navigate, Outlet, useLocation } from "react-router-dom"

import { sessionQueryOptions, useSessionEnding } from "@/entities/session"
import { isUnauthorizedError } from "@/shared/api"
import { PageLoadError } from "./page-load-error"
import { RootFallback } from "./root-layout"

/**
 * Renders the dashboard routes only for a signed-in Candidate. Without a
 * session it goes to sign-in with the requested path, query, and hash as
 * `next`, and with `reason=expired` when the session ended. The reason comes
 * from the app-wide session ending, not this query alone (FU-1).
 */
export function RequireSession() {
  const location = useLocation()
  const session = useQuery(sessionQueryOptions())
  const sessionEnding = useSessionEnding()

  if (isUnauthorizedError(session.error)) {
    return <Navigate to={sessionEnding.signInPath(session.error, location)} replace />
  }
  if (session.data) return <Outlet />
  if (session.isError) return <PageLoadError onRetry={() => void session.refetch()} />
  return <RootFallback />
}
