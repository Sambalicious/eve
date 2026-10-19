/** Default strong core Match threshold (AC 4.11). The live value is a backend setting. */
export const DEFAULT_MATCH_THRESHOLD = 0.7

export type MatchItem = Readonly<{ text: string; factId: string | null }>

export type MatchInput = Readonly<{
  core: readonly MatchItem[]
  mandatory: readonly MatchItem[]
  niceToHave: readonly MatchItem[]
}>

export type WeakReason = "unmet_mandatory" | "coverage_below_threshold" | "no_core_responsibilities"

export type MatchOutcome = Readonly<{
  verdict: "strong" | "weak"
  weakReason: WeakReason | null
  core: MatchItem[]
  mandatory: MatchItem[]
  niceToHave: MatchItem[]
  coveredCount: number
  totalCount: number
  threshold: number
  unmetMandatory: string[]
}>

/**
 * AC 4.10 to 4.12, in code. A fact ID counts only if it is in the approved
 * Career Profile; anything else becomes "not covered". Strong needs
 * covered / total >= threshold with no rounding (compared as covered >=
 * threshold * total in integers of ten-thousandths) and no unmet mandatory
 * prerequisite. Nice-to-have items never change the verdict.
 */
export function evaluateMatch(input: MatchInput, approvedFactIds: ReadonlySet<string>, threshold: number): MatchOutcome {
  const keep = (item: MatchItem): MatchItem => ({
    text: item.text,
    factId: item.factId !== null && approvedFactIds.has(item.factId) ? item.factId : null,
  })
  const core = input.core.map(keep)
  const mandatory = input.mandatory.map(keep)
  const niceToHave = input.niceToHave.map(keep)
  const coveredCount = core.filter((item) => item.factId !== null).length
  const totalCount = core.length
  const unmetMandatory = mandatory.filter((item) => item.factId === null).map((item) => item.text)
  const weakReason = weakReasonFor(coveredCount, totalCount, unmetMandatory.length, threshold)
  return {
    verdict: weakReason === null ? "strong" : "weak",
    weakReason,
    core,
    mandatory,
    niceToHave,
    coveredCount,
    totalCount,
    threshold,
    unmetMandatory,
  }
}

function weakReasonFor(covered: number, total: number, unmet: number, threshold: number): WeakReason | null {
  if (unmet > 0) return "unmet_mandatory"
  if (total === 0) return "no_core_responsibilities"
  // Integer comparison avoids float error: 7/10 against 0.7 must pass.
  const thresholdBasisPoints = Math.round(threshold * 10_000)
  return covered * 10_000 >= thresholdBasisPoints * total ? null : "coverage_below_threshold"
}
