import type { FxTable } from "./fx-rates.js"
import type { PostingExtraction } from "./posting-extraction.js"
import { verifyExtraction } from "./posting-extraction.js"
import {
  type EligibilityDecision,
  type EligibilityOutcome,
  type StructuredFields,
  decideEligibility,
  evaluateEligibility,
} from "./rules/eligibility.js"
import type { HoursSettings } from "./rules/hours.js"
import { type MatchOutcome, evaluateMatch } from "./rules/match.js"
import { type RoleFamily, classifyRoleFamily } from "./rules/ranking.js"

export type VerdictInput = Readonly<{
  title: string | null
  postingText: string
  structured: StructuredFields
  extraction: PostingExtraction
  approvedFactIds: ReadonlySet<string>
  /** From evaluation_setting. Posting text and model output never reach this value. */
  matchThreshold: number
  hours: HoursSettings
  rates: FxTable
  evaluatedOn: Date
}>

export type PostingVerdict = Readonly<{
  eligibility: EligibilityOutcome
  decision: EligibilityDecision
  match: MatchOutcome
  roleFamily: RoleFamily
  status: "ranked" | "excluded" | "skipped"
  skipReason: "violated_rule" | "uncovered_mandatory_prerequisite" | "weak_core_match" | "no_core_responsibilities" | null
  skipDetail: string | null
}>

/**
 * Decides a posting from verified facts, in code (AC 4.1 to 4.12, 10.7, 10.8).
 * A violated rule excludes first; then an uncovered mandatory prerequisite,
 * missing core responsibilities, or low coverage skips. Only the threshold
 * argument, read from the settings table, moves the Match line.
 */
export function decidePosting(input: VerdictInput): PostingVerdict {
  const verified = verifyExtraction(input.extraction, input.postingText)
  const eligibility = evaluateEligibility({
    postingText: input.postingText,
    facts: verified.facts,
    structured: input.structured,
    settings: input.hours,
    rates: input.rates,
    evaluatedOn: input.evaluatedOn,
  })
  const decision = decideEligibility(eligibility)
  const match = evaluateMatch(verified.match, input.approvedFactIds, input.matchThreshold)
  const roleFamily = classifyRoleFamily(input.title ?? "", match.core.map((item) => item.text))
  const base = { eligibility, decision, match, roleFamily }
  if (!decision.eligible) {
    return { ...base, status: "excluded", skipReason: "violated_rule", skipDetail: decision.violatedRules[0] ?? null }
  }
  if (match.weakReason === "unmet_mandatory") {
    return { ...base, status: "skipped", skipReason: "uncovered_mandatory_prerequisite", skipDetail: match.unmetMandatory[0] ?? null }
  }
  if (match.weakReason === "no_core_responsibilities") {
    return { ...base, status: "skipped", skipReason: "no_core_responsibilities", skipDetail: null }
  }
  if (match.weakReason === "coverage_below_threshold") {
    return { ...base, status: "skipped", skipReason: "weak_core_match", skipDetail: null }
  }
  return { ...base, status: "ranked", skipReason: null, skipDetail: null }
}
