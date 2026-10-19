import type { JobPosting } from "@/entities/job-posting"

/** A posting's role and company as one line; a link the backend couldn't read shows its URL. */
export function postingName(posting: Pick<JobPosting, "title" | "company" | "applicationUrl">): string {
  if (!posting.title) return posting.applicationUrl
  return posting.company ? `${posting.title} at ${posting.company}` : posting.title
}
