import type { EmploymentType, EvaluationFailure, RoleFamily, RuleName, RuleResult, SkipReason } from "./job-posting"

/** Copy from design-spec.r4.md (copy catalogue, status vocabulary). Exact strings. */
export const jobPostingCopy = {
  pageTitle: "Job Postings",
  tabs: { ranked: "Ranked", skipped: "Skipped and excluded", all: "All" },
  ruleLabel: {
    location: "Location",
    sponsorship: "Sponsorship",
    pay: "Pay",
    hours: "Hours",
    industry: "Industry",
  } satisfies Record<RuleName, string>,
  resultLabel: {
    met: "Met",
    unverified: "Unverified",
    violated: "Violated",
    not_applicable: "Not applicable",
  } satisfies Record<RuleResult, string>,
  /** "Unverified: {rule}" labels (eligibility.feature). */
  unverified: (rule: RuleName) => `Unverified: ${rule}`,
  allRulesMet: "All rules met",
  postingDoesntSay: "The posting doesn't say.",
  /** C-ELIG-1. */
  sponsorshipNotApplicable: "Remote from Nigeria, so sponsorship doesn't apply.",
  normalizedPay: (usd: string) => `Normalized: USD ${formatUsd(usd)} per month gross`,
  strongMatch: "Strong core Match",
  weakMatch: "Weak core Match",
  notCovered: "Not covered",
  noCoreFound: "None found in the posting.",
  /** C-MATCH-1. */
  matchRule: (threshold: number) =>
    `A strong core Match needs at least ${threshold}% of the core responsibilities backed by a fact in your Career Profile, and no unmet mandatory requirement.`,
  /** C-MATCH-2. */
  matchCoverage: (covered: number, total: number, percent: number) =>
    `${covered} of ${total} core responsibilities backed by a fact (${percent}%).`,
  /** C-MATCH-3, singular and plural forms. */
  weakUnmet: (requirement: string, count: number) =>
    count > 1
      ? `Weak because ${count} mandatory requirements aren't met, starting with "${requirement}". No fact in your Career Profile covers them.`
      : `Weak because a mandatory requirement isn't met: "${requirement}". No fact in your Career Profile covers it.`,
  /** C-MATCH-4. */
  weakCoverage: (percent: number, threshold: number) =>
    `Weak because only ${percent}% of the core responsibilities are backed by a fact. It needs ${threshold}%.`,
  /** C-MATCH-5. */
  weakNoCore:
    "Weak because the assistant couldn't find any core responsibilities in this posting, so there's nothing to match against.",
  matchGroups: {
    core: "Core responsibilities",
    mandatory: "Mandatory prerequisites",
    niceToHave: "Nice-to-have",
  },
  status: {
    checking: "Checking",
    waiting: "Waiting to be checked",
    skipped: "Skipped",
    excluded: "Excluded",
  },
  /** C-SKIP-1 to C-SKIP-4a. */
  skip: {
    violated: (rule: string) => `Excluded: violated ${rule} rule.`,
    uncovered: (prerequisite: string) => `Skipped: uncovered mandatory prerequisite "${prerequisite}".`,
    unsupported: (system: string) =>
      `Not submitted automatically: ${system} isn't a supported Application System. You can prepare it as a Manual Application.`,
    weak: "Skipped: core Match isn't strong enough.",
    noCore: "Skipped: no core responsibilities found in the posting, so the Match can't be checked.",
  },
  /** Status vocabulary: "Manual Application", secondary badge. */
  manualApplication: "Manual Application",
  via: (name: string) => `via ${name}`,
  openEmployerPage: "Open employer page",
  showFullPosting: "Show full posting",
  showLess: "Show less",
  employmentTypeLabel: "Employment type",
  roleFamilyLabel: "Role family",
  applicationSystemLabel: "Application System",
  requisitionLabel: "Requisition ID",
  /** C-EMPTY-2. */
  emptyFirstRun: {
    title: "No Job Postings yet",
    text: "Discovery runs every day at 08:00 WAT across your enabled Job Sources. You can also paste a job link.",
    action: "Choose Job Sources",
  },
  /** Ranked tab empty, later. */
  emptyRanked: {
    title: "Nothing eligible right now",
    text: "No current Job Posting passes Eligibility with a strong core Match. Skipped ones are on the Skipped and excluded tab.",
  },
  /** C-ERR-3 for a posting. */
  notFound: {
    title: "Not found",
    text: "This Job Posting doesn't exist or its records were cleared.",
    action: "Back to Job Postings",
  },
  /** C-ERR-4. */
  pollTimedOut: "This is taking longer than usual. Refresh later to see the result.",
  /** C-LINK-11 (count form) and its link. */
  waitingNotice: (q: number) =>
    `${q} saved link(s) aren't checked yet. They're checked when the cost pause ends, then ranked with the rest.`,
  seeThem: "See them",
} as const

/**
 * Role family labels from F4 and match-and-ranking.feature ("senior frontend",
 * "hands-on technical lead", "fullstack", "product engineering").
 * OPEN[designer] FE3-2: no copy for people_management and other.
 */
export const roleFamilyLabel: Record<RoleFamily, string> = {
  senior_frontend: "Senior frontend",
  technical_lead: "Hands-on technical lead",
  fullstack: "Fullstack",
  product_engineering: "Product engineering",
  backend: "Backend",
  mobile: "Mobile",
  devops_platform: "DevOps and platform",
  people_management: "People management",
  other: "Other",
}

/** From the E1 email template line "Employment type: …". */
export const employmentTypeLabel: Record<EmploymentType, string> = {
  direct: "Direct employment",
  employer_of_record: "Employer of record",
  contract: "Independent contractor",
}

/**
 * OPEN[designer] FE3-3: the catalogue has no copy for evaluation failures.
 * These lines say what happened and what to do, in the catalogue's tone.
 */
export const evaluationFailureLine: Record<EvaluationFailure, string> = {
  not_approved: "Not checked: Anthropic isn't approved yet.",
  not_configured: "Not checked: the Anthropic API key isn't configured on the server.",
  provider_error: "Not checked: Anthropic didn't answer. Paste the link again later.",
  invalid_output: "Not checked: the AI answer couldn't be used. Paste the link again later.",
  timed_out: "Not checked: the check took too long. Paste the link again later.",
  no_career_profile: "Not checked: approve your Career Profile first.",
  posting_unavailable: "Not checked: the posting couldn't be read.",
}

/** The skip line a posting shows, or null when its reason has no copy (not_software_role, OPEN[designer] FE3-1). */
export function skipLine(reason: SkipReason | null, detail: string | null, system: string): string | null {
  switch (reason) {
    case "violated_rule":
      return jobPostingCopy.skip.violated(detail ?? "")
    case "uncovered_mandatory_prerequisite":
      return jobPostingCopy.skip.uncovered(detail ?? "")
    case "unsupported_application_system":
      return jobPostingCopy.skip.unsupported(detail ?? system)
    case "weak_core_match":
      return jobPostingCopy.skip.weak
    case "no_core_responsibilities":
      return jobPostingCopy.skip.noCore
    case "not_software_role":
      return NOT_SOFTWARE_LINE
    case null:
      return null
  }
}

/** OPEN[designer] FE3-1: contract says "(none)" for this reason; a row still needs a reason line. */
const NOT_SOFTWARE_LINE = "Skipped: not a software engineering role."

/** "2000.27" to "2,000.27". */
function formatUsd(value: string): string {
  const [whole, cents = "00"] = value.split(".")
  return `${Number(whole).toLocaleString("en-US")}.${cents.padEnd(2, "0")}`
}
