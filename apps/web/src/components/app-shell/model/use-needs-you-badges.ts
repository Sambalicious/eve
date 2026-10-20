import { useQuery } from "@tanstack/react-query"

import { submissionListQueryOptions, submissionStatusQueryOptions, useSamples, type SubmissionRow } from "@/entities/application"

/**
 * Sidebar counts for the Needs you group (design-spec Navigation): Blocked
 * Applications (same-company holds included) and Uncertain Submissions from
 * one `attention` request, and samples awaiting review until the gate
 * passes. A zero count shows no badge.
 */
export function useNeedsYouBadges(): { samples: string | null; blocked: string | null; uncertain: string | null } {
  const { data } = useQuery(submissionListQueryOptions("attention"))
  const status = useQuery(submissionStatusQueryOptions())
  const { awaiting } = useSamples()
  const samples = status.data && status.data.gatePassedAt === null && awaiting.length > 0 ? String(awaiting.length) : null
  return { samples, blocked: count(data, "blocked"), uncertain: count(data, "uncertain") }
}

function count(rows: SubmissionRow[] | undefined, state: "blocked" | "uncertain"): string | null {
  const n = rows?.filter((row) => row.submission.state === state).length ?? 0
  return n > 0 ? String(n) : null
}
