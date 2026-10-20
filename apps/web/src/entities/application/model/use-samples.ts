import { useQueries, useQuery } from "@tanstack/react-query"

import type { Application } from "./application"
import { applicationsQueryOptions } from "./application-query"
import type { SampleState, Submission } from "./submission"
import { submissionQueryOptions } from "./submission-query"

export interface SampleRow {
  readonly application: Application
  readonly submission: Submission
}

/**
 * Activation Gate samples. The contract has no list of samples (FE5-B1), so
 * this reads the Applications list and each documents-ready Application's
 * Submission, and keeps the ones with a sample state. One request per
 * candidate Application: acceptable for one Candidate's handful of samples,
 * and replaced by a list view once the backend adds one.
 */
export function useSamples() {
  const applications = useQuery(applicationsQueryOptions())
  const candidates = (applications.data ?? []).filter((app) => app.state === "documents_ready")
  const submissions = useQueries({ queries: candidates.map((app) => submissionQueryOptions(app.id)) })
  const isError = applications.isError || submissions.some((q) => q.isError)
  const isLoading = !applications.data || submissions.some((q) => !q.data && !q.isError)
  const rows: SampleRow[] = candidates.flatMap((application, i) => {
    const submission = submissions[i]?.data
    return submission?.sample ? [{ application, submission }] : []
  })
  const byState = (state: SampleState) => rows.filter((row) => row.submission.sample?.state === state)
  return {
    isError,
    isLoading,
    retry: () => void applications.refetch(),
    awaiting: byState("awaiting_review"),
    approved: byState("approved"),
    rejected: byState("rejected"),
  }
}
