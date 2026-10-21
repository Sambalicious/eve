/** Job Posting as the dashboard uses it (CONTEXT.md: Job Posting, Eligibility, Match). */

export type PostingStatus =
  | "checking"
  | "waiting_to_be_checked"
  | "ranked"
  | "excluded"
  | "skipped"
  | "evaluation_failed"

export type SkipReason =
  | "unsupported_application_system"
  | "not_software_role"
  | "violated_rule"
  | "uncovered_mandatory_prerequisite"
  | "weak_core_match"
  | "no_core_responsibilities"
  /** Contract v1.12.0 (EPIC-0004). */
  | "technology_mismatch"

export type EvaluationFailure =
  | "not_approved"
  | "not_configured"
  | "provider_error"
  | "invalid_output"
  | "timed_out"
  | "no_career_profile"
  | "posting_unavailable"

export type RuleName = "location" | "sponsorship" | "pay" | "hours" | "industry"
export type RuleResult = "met" | "unverified" | "violated" | "not_applicable"

export type RoleFamily =
  | "senior_frontend"
  | "technical_lead"
  | "fullstack"
  | "product_engineering"
  | "people_management"
  | "other"

export type EmploymentType = "direct" | "employer_of_record" | "contract"

export type PostingsTab = "ranked" | "skipped" | "all"

/** A remote board's credit, shown as "via {name}" with a followed link. */
export interface Attribution {
  readonly name: string
  readonly url: string
}

export interface JobPosting {
  readonly id: string
  readonly title: string | null
  readonly company: string | null
  readonly applicationUrl: string
  readonly requisitionId: string
  readonly applicationSystem: string
  /** Where Apply starts. Himalayas: its applicationLink, never an ATS link. */
  readonly applyUrl: string
  readonly isManual: boolean
  readonly attribution: Attribution | null
  readonly status: PostingStatus
  readonly skipReason: SkipReason | null
  readonly skipDetail: string | null
  readonly evaluationFailure: EvaluationFailure | null
  readonly roleFamily: RoleFamily | null
  readonly rank: number | null
  readonly unverifiedLabels: readonly RuleName[]
  /** `thresholdPercent` is the minimum core Match the stored decision used (contract v1.12.0). */
  readonly coverage: { readonly covered: number; readonly total: number; readonly thresholdPercent: number } | null
  /** True only when the technology criterion is on now and the posting has no technology data (AC 4.5, 3.6). */
  readonly technologiesNotChecked: boolean
  readonly discoveredAt: string
}

export interface JobPostingList {
  readonly postings: readonly JobPosting[]
  readonly waitingToBeCheckedCount: number
  /** AC 6.3: the Ranked tab is empty because of the Job criteria. Same value on every tab. */
  readonly criteriaEmptyState: boolean
}

/** One verified technology the posting mentions (AC 4.4). */
export interface PostingTechnology {
  readonly name: string
  /** Verbatim posting text. Render as text, never HTML. */
  readonly quote: string
  /** Matches an entry in the Candidate's lists. Always false while both lists are empty. */
  readonly inCriteria: boolean
}

export interface EligibilityRule {
  readonly rule: RuleName
  readonly result: RuleResult
  /** Verbatim posting text; null means the posting doesn't say. */
  readonly quote: string | null
}

export interface Eligibility {
  readonly arrangement: "remote" | "relocation" | "onsite"
  readonly relocationCountry: string | null
  readonly rules: readonly EligibilityRule[]
  /** "2000.27": monthly gross maximum in USD, or null. */
  readonly normalizedMonthlyMaxUsd: string | null
  readonly fxRateDate: string | null
  readonly evaluatedAt: string
}

export interface MatchItem {
  readonly text: string
  /** Approved Career Profile fact ID, or null for "Not covered". */
  readonly factId: string | null
  readonly factText: string | null
}

export type WeakReason = "unmet_mandatory" | "coverage_below_threshold" | "no_core_responsibilities"

export interface Match {
  readonly verdict: "strong" | "weak"
  readonly weakReason: WeakReason | null
  readonly covered: number
  readonly total: number
  readonly thresholdPercent: number
  readonly careerProfileVersion: number
  readonly coreResponsibilities: readonly MatchItem[]
  readonly mandatoryPrerequisites: readonly MatchItem[]
  readonly niceToHave: readonly MatchItem[]
}

export interface JobPostingDetail extends JobPosting {
  /** Untrusted posting text. Render as text, never HTML. */
  readonly postingText: string
  readonly employmentType: EmploymentType | null
  readonly eligibility: Eligibility | null
  readonly match: Match | null
  /** `null` = no technology data ("not checked"); `[]` = checked, none found. */
  readonly technologies: readonly PostingTechnology[] | null
}

/** C-MATCH-2: coverage rounded down, so 69.9% never reads as a pass. */
export function coveragePercent(covered: number, total: number): number {
  return total === 0 ? 0 : Math.floor((covered * 100) / total)
}
