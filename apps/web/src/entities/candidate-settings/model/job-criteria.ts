/**
 * The Candidate's Job criteria (EPIC-0004, contract v1.12.0): the minimum core
 * Match and the two technology lists Eve applies when it decides a posting.
 */
export interface JobCriteria {
  /** Whole number 1 to 100. */
  readonly minCoreMatchPercent: number
  /** Trimmed, as typed, in the order saved. */
  readonly frameworks: readonly string[]
  readonly technologies: readonly string[]
  /** Read-only; increments on every successful save. */
  readonly version: number
}

/** What a save sends: the whole section, never a partial update (AC 1.4). */
export type JobCriteriaInput = Omit<JobCriteria, "version">

export type JobCriteriaListName = "frameworks" | "technologies"

/** The technology criterion is on when either list has an entry (AC 3.6). */
export function isTechnologyCriterionOn(criteria: Pick<JobCriteria, "frameworks" | "technologies">): boolean {
  return criteria.frameworks.length + criteria.technologies.length > 0
}
