import { Navigate, useLocation } from "react-router-dom"

import { useViewer } from "@/entities/viewer"

/**
 * `/stack-posts` becomes `/find-jobs` (AC-5.6). The Hiring view keeps its `view`, `page` and `family` params
 * and its `#hiring-posts` anchor, so email links keep working. The Stack view's page moves to `spage`
 * (Hiring posts own `page` on the new screen) and its `#posts` anchor to `#practitioner-posts`.
 */
export function stackPostsTarget(search: string, hash: string): string {
  const params = new URLSearchParams(search)
  if (params.get("view") === "hiring") return `/find-jobs${search}${hash}`
  params.delete("view")
  const page = params.get("page")
  if (page !== null) {
    params.delete("page")
    params.set("spage", page)
  }
  const query = params.toString()
  const anchor = hash === "" || hash === "#posts" ? "#practitioner-posts" : hash
  return `/find-jobs${query ? `?${query}` : ""}${anchor}`
}

export function StackPostsRedirect() {
  const { search, hash } = useLocation()
  return <Navigate to={stackPostsTarget(search, hash)} replace />
}

/** `/sources` becomes Find jobs at the job boards for the Operator, and at Set up alerts for everyone else (AC-5.6). */
export function SourcesRedirect() {
  const { search, hash } = useLocation()
  const { isOperator } = useViewer()
  const anchor = hash !== "" ? hash : isOperator ? "#job-sources" : "#set-up-alerts"
  return <Navigate to={`/find-jobs${search}${anchor}`} replace />
}
