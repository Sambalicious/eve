import type { JobPostingDetail } from "@eve/contracts"

import { approvedState, defaultJobCriteria, type CareerSetupState } from "@/shared/testing/career-setup-api"
import { dated, rankedPosting, strongMatch, UNDATED, type DiscoveryState } from "@/shared/testing/discovery-api"

/**
 * Designer-preview scenarios for EPIC-0006 (dev only, never in a build). Each
 * seeds the contract fakes; open `/<route>?scenario=<name>` on the preview server
 * (`EVE_PREVIEW=1 vite`) or the links in `frontend-spec.md`.
 */
export interface PreviewScenario {
  readonly description: string
  readonly discovery: Partial<DiscoveryState>
  readonly career?: Partial<CareerSetupState>
}

/** The stored, hidden link the `paste-hidden` scenario answers as "already have". */
export const PASTE_KNOWN_URL = "https://jobs.lever.co/hooli/junior-fe"

/** Fixed ids so frontend-spec.md can link to each hidden detail page. */
export const previewIds = {
  hiddenOff: "60000000-0000-4000-8000-000000000001",
  hiddenEntry: "60000000-0000-4000-8000-000000000002",
  hiddenUndated: "60000000-0000-4000-8000-000000000003",
  hiddenOld: "60000000-0000-4000-8000-000000000004",
  visible: "60000000-0000-4000-8000-000000000005",
  notChecked: "60000000-0000-4000-8000-000000000006",
} as const

function board(): JobPostingDetail[] {
  const visible = rankedPosting({
    id: previewIds.visible,
    title: "Senior Frontend Engineer",
    company: "Globex",
    rank: 1,
    match: strongMatch(),
    attribution: { name: "Himalayas", url: "https://himalayas.app" },
    ...dated(45),
  })
  return [
    visible,
    rankedPosting({ title: "Staff Engineer", company: "Initech", rank: 2, roleFamily: "software_engineering", ...dated(38, "updated") }),
    rankedPosting({ title: "Hands-on Tech Lead", company: "Hooli", rank: 3, roleFamily: "technical_lead", attribution: { name: "We Work Remotely", url: "https://weworkremotely.com" }, ...dated(60, "updated") }),
    rankedPosting({ title: "Product Engineer", company: "Contoso", rank: 4, roleFamily: "product_engineering", ...dated(3) }),
    rankedPosting({ title: "Backend Engineer", company: "Umbrella", status: "skipped", rank: null, roleFamily: "backend", skipReason: "weak_core_match", match: { ...strongMatch(), verdict: "weak", weakReason: "coverage_below_threshold", coveredCount: 6, totalCount: 10 }, ...dated(12) }),
    rankedPosting({ id: previewIds.notChecked, title: "Platform Engineer", company: "Acme", status: "not_checked", rank: null, roleFamily: "platform_engineering", eligibility: null, ...dated(33) }),
    rankedPosting({ title: "Senior Fullstack Engineer", company: "Lumon", status: "evaluation_failed", rank: null, roleFamily: "fullstack", evaluationFailure: "provider_error", eligibility: null, ...dated(9) }),
    rankedPosting({ title: "iOS Engineer", company: "Pied Piper", status: "evaluation_failed", rank: null, roleFamily: "mobile", evaluationFailure: "not_configured", eligibility: null, ...dated(20) }),
    rankedPosting({ title: "Engineering Manager", company: "Vandelay", status: "evaluation_failed", rank: null, roleFamily: "people_management", evaluationFailure: "no_career_profile", eligibility: null, ...dated(2) }),
  ]
}

function hiddenOnes(): JobPostingDetail[] {
  const off = rankedPosting({ id: previewIds.hiddenOff, title: "Senior Data Engineer", company: "Initech", roleFamily: "data_ml", hiddenReason: "off_target", ...dated(4) })
  const entry = rankedPosting({ id: previewIds.hiddenEntry, title: "Junior Frontend Developer", company: "Hooli", hiddenReason: "below_seniority_floor", ...dated(4) })
  const undated = rankedPosting({ id: previewIds.hiddenUndated, title: "Senior Frontend Engineer", company: "Contoso", hiddenReason: "undated", ...UNDATED })
  const old = rankedPosting({
    id: previewIds.hiddenOld,
    title: "Solutions Architect",
    company: "Acme",
    roleFamily: "solutions_customer",
    status: "evaluation_failed",
    evaluationFailure: "not_configured",
    eligibility: null,
    hiddenReason: "older_than_60_days",
    ...dated(84),
  })
  return [off, entry, undated, old]
}

export const scenarios = {
  board: {
    description: "Operator board: rows aged 31-60, Not checked yet, failure lines, hidden line (1,293), Check again (4) queues checks",
    discovery: {
      postings: [...board(), ...hiddenOnes()],
      extraHiddenCounts: { offTarget: 1246, belowSeniorityFloor: 11, olderThan60Days: 33 },
      waitingToBeCheckedCount: 0,
    },
  },
  invitee: {
    description: "Non-Operator: Check again moves to waiting (waiting toast); Ranked shows the invitee waiting notice",
    discovery: {
      postings: [...board(), ...hiddenOnes()],
      waitingToBeCheckedCount: 2,
      waitingReason: "checks_not_enabled",
      checkAgainMovesTo: "waiting_to_be_checked",
    },
  },
  "cost-pause": {
    description: "Operator during the cost pause: Ranked waiting notice (cost_pause text)",
    discovery: { postings: board(), waitingToBeCheckedCount: 3, waitingReason: "cost_pause" },
  },
  "nothing-new": {
    description: "Check again finds nothing left to claim (another tab claimed it): nothing-new info toast",
    discovery: { postings: board(), nextCheckAgain: "nothing_left" },
  },
  "check-again-error": {
    description: "Check again answers 500: inline error in the dialog; confirm again succeeds",
    discovery: { postings: board(), nextCheckAgain: "internal_error" },
  },
  "check-again-csrf": {
    description: "Check again answers 403 csrf_invalid: the API message verbatim in the dialog",
    discovery: { postings: board(), nextCheckAgain: "csrf_invalid" },
  },
  "all-hidden-undated": {
    description: "Tonight after the migration: every posting undated (2,222) -> all-hidden, bodyUndated",
    discovery: { postings: [hiddenOnes()[2]], extraHiddenCounts: { undated: 2221 } },
  },
  "all-hidden-settings": {
    description: "Every posting off-target -> all-hidden, settings body",
    discovery: { postings: [hiddenOnes()[0]], extraHiddenCounts: { offTarget: 9 } },
  },
  "worst-case": {
    description: "Worst case: 4-digit counts on all four reasons, 10,000 recheckable, long names",
    discovery: {
      postings: [
        rankedPosting({
          title: "Principal Staff Software Engineer, Developer Platform and Internal Tooling (Remote, EMEA)",
          company: "Solutions and Customer Engineering International Holdings",
          rank: 1,
          attribution: { name: "We Work Remotely", url: "https://weworkremotely.com" },
          ...dated(60, "updated"),
        }),
        ...Array.from({ length: 3 }, () => rankedPosting({ status: "evaluation_failed", rank: null, evaluationFailure: "not_configured", eligibility: null })),
      ],
      extraHiddenCounts: { offTarget: 9999, belowSeniorityFloor: 1234, undated: 2222, olderThan60Days: 5678 },
    },
  },
  "paste-hidden": {
    description:
      "Paste result for hidden links (B7): paste any new URL -> 'Saved, but hidden: no posted date.'; paste " +
      "https://jobs.lever.co/hooli/junior-fe -> 'You already have this Job Posting. It's hidden: entry-level role.'",
    discovery: {
      postings: [
        ...board(),
        rankedPosting({
          id: previewIds.hiddenEntry,
          title: "Junior Frontend Developer",
          company: "Hooli",
          applicationUrl: PASTE_KNOWN_URL,
          applyUrl: PASTE_KNOWN_URL,
          hiddenReason: "below_seniority_floor",
          ...dated(4),
        }),
      ],
      nextPasted: (url: string) =>
        rankedPosting({
          applicationUrl: url,
          applyUrl: url,
          title: "Senior Frontend Engineer",
          company: "Globex",
          status: "not_checked",
          rank: null,
          eligibility: null,
          match: null,
          hiddenReason: "undated",
          ...UNDATED,
        }),
    },
  },
  empty: {
    description: "First run: no postings, no hidden line",
    discovery: { postings: [] },
  },
} satisfies Record<string, PreviewScenario>

export type ScenarioName = keyof typeof scenarios

/** Approved provider plus Job criteria that fill the Stack posts and Hiring search links (EPIC-0007 Phase 1 preview). */
export const previewCareer: Partial<CareerSetupState> = {
  ...approvedState(),
  jobCriteria: {
    ...defaultJobCriteria(),
    frameworks: ["React", "Next.js", "NestJS"],
    technologies: ["TypeScript", "Playwright", "AWS"],
    version: 1,
  },
}
