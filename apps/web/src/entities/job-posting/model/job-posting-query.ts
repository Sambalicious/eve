import { queryOptions } from "@tanstack/react-query"

import { fetchJobPosting, fetchJobPostings } from "../api/job-posting-repository"
import type { JobPostingList, PostingsTab } from "./job-posting"

export const jobPostingsQueryKey = ["job-postings"] as const

/** Transient items poll every 5 s until they settle (design-spec, Real-time updates). */
export const CHECKING_POLL_MS = 5_000

export function jobPostingsQueryOptions(tab: PostingsTab) {
  return queryOptions({
    queryKey: [...jobPostingsQueryKey, "list", tab],
    queryFn: () => fetchJobPostings(tab),
    refetchInterval: (query) => (hasChecking(query.state.data) ? CHECKING_POLL_MS : false),
  })
}

export function jobPostingQueryOptions(id: string) {
  return queryOptions({
    queryKey: [...jobPostingsQueryKey, "detail", id],
    queryFn: () => fetchJobPosting(id),
    refetchInterval: (query) => (query.state.data?.status === "checking" ? CHECKING_POLL_MS : false),
  })
}

function hasChecking(list: JobPostingList | undefined): boolean {
  return list?.postings.some((p) => p.status === "checking") ?? false
}
