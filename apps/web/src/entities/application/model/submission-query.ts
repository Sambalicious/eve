import { queryOptions } from "@tanstack/react-query"

import { fetchSubmission, fetchSubmissionList, fetchSubmissionStatus } from "../api/submission-repository"
import type { SubmissionListView } from "./submission"

export const submissionQueryKey = ["submission"] as const

/** While a submission runs, poll its state (design-spec Real-time updates; F2 contract gap: poll until final). */
export const SUBMITTING_POLL_MS = 5_000

export function submissionStatusQueryOptions() {
  return queryOptions({ queryKey: [...submissionQueryKey, "status"], queryFn: fetchSubmissionStatus })
}

export function submissionQueryOptions(id: string) {
  return queryOptions({
    queryKey: [...submissionQueryKey, "one", id],
    queryFn: () => fetchSubmission(id),
    refetchInterval: (query) => {
      const state = query.state.data?.state
      return state === "submit_claimed" || state === "submitting" ? SUBMITTING_POLL_MS : false
    },
  })
}

export function submissionListQueryOptions(view: SubmissionListView) {
  return queryOptions({ queryKey: [...submissionQueryKey, "list", view], queryFn: () => fetchSubmissionList(view) })
}
