import { queryOptions } from "@tanstack/react-query"

import { fetchFormAnswers, fetchSamples, fetchSubmission, fetchSubmissionList, fetchSubmissionStatus, fetchSubmissionSummary } from "../api/submission-repository"
import type { SampleState, SubmissionListView } from "./submission"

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

/** One Activation Gate tab (`GET /v1/samples?state=…`). */
export function samplesQueryOptions(state: SampleState) {
  return queryOptions({ queryKey: [...submissionQueryKey, "samples", state], queryFn: () => fetchSamples(state) })
}

/** Counts for Home's Needs you list and the sidebar badges. */
export function submissionSummaryQueryOptions() {
  return queryOptions({ queryKey: [...submissionQueryKey, "summary"], queryFn: fetchSubmissionSummary })
}

/** The answers a sample's form will receive (C-SAMPLE-14 to 17). Under the submission key, so adding an Approved Answer refetches it with the rest. */
export function formAnswersQueryOptions(id: string) {
  return queryOptions({ queryKey: [...submissionQueryKey, "form-answers", id], queryFn: () => fetchFormAnswers(id) })
}
