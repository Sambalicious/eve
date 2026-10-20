import { useQuery } from "@tanstack/react-query"

import { submissionStatusQueryOptions, submissionSummaryQueryOptions } from "@/entities/application"

/**
 * Sidebar counts for the Needs you group (design-spec Navigation), from one
 * summary request: Blocked Applications (same-company holds included),
 * Uncertain Submissions, and samples awaiting review until the gate passes.
 * A zero count shows no badge.
 */
export function useNeedsYouBadges(): { samples: string | null; blocked: string | null; uncertain: string | null } {
  const { data } = useQuery(submissionSummaryQueryOptions())
  const status = useQuery(submissionStatusQueryOptions())
  const gatePending = status.data !== undefined && status.data.gatePassedAt === null
  return {
    samples: gatePending ? badge(data?.samples.awaitingReview) : null,
    blocked: badge(data && data.blocked + data.held),
    uncertain: badge(data?.uncertain),
  }
}

function badge(n: number | undefined): string | null {
  return n ? String(n) : null
}
