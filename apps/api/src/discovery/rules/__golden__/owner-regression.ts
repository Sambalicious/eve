import { FX_RATES } from "../../fx-rates.js"
import { decidePosting } from "../../posting-verdict.js"
import { DEFAULT_MATCH_THRESHOLD } from "../match.js"
import { rankPostings } from "../ranking.js"
import { OWNER_FACT_IDS, OWNER_POSTINGS } from "./owner-postings.js"

/** The owner's values as they are on main before EPIC-0002 (evaluation_setting defaults). */
export const OWNER_EVALUATION = Object.freeze({
  matchThreshold: DEFAULT_MATCH_THRESHOLD,
  hours: Object.freeze({ hoursCutoff: "23:00", hoursTimeZone: "Africa/Lagos" }),
  evaluatedOn: "2026-10-20T09:00:00.000Z",
})

export const OWNER_SNAPSHOT_FILE = "owner-regression.snap.json"

/**
 * EPIC-0002 A0: every fixture posting through today's rules with the owner's
 * values. Records verdicts, every rule result and quote, Unverified labels,
 * Match, role family and the `rankPostings` order of the ranked postings.
 * Returned as the exact file text, so the spec compares bytes.
 */
export function buildOwnerSnapshot(): string {
  const facts = new Set(OWNER_FACT_IDS)
  const evaluatedOn = new Date(OWNER_EVALUATION.evaluatedOn)
  const verdicts = OWNER_POSTINGS.map((posting) => {
    const verdict = decidePosting({
      title: posting.title,
      postingText: posting.postingText,
      structured: posting.structured,
      extraction: posting.extraction,
      approvedFactIds: facts,
      matchThreshold: OWNER_EVALUATION.matchThreshold,
      hours: OWNER_EVALUATION.hours,
      rates: FX_RATES,
      evaluatedOn,
    })
    return { posting, verdict }
  })
  const ranking = rankPostings(
    verdicts
      .filter(({ verdict }) => verdict.status === "ranked")
      .map(({ posting, verdict }) => ({
        id: posting.id,
        family: verdict.roleFamily,
        coverage: verdict.match.totalCount === 0 ? 0 : verdict.match.coveredCount / verdict.match.totalCount,
        discoveredAt: new Date(posting.discoveredAt),
        fromEmployerBoard: posting.fromEmployerBoard,
      }))
  )
  const snapshot = {
    note: "EPIC-0002 A0 owner Eligibility golden. Regenerate only in its own commit with a reason.",
    owner: OWNER_EVALUATION,
    fxRateDate: FX_RATES.date,
    postings: verdicts.map(({ posting, verdict }) => ({
      id: posting.id,
      title: posting.title,
      status: verdict.status,
      skipReason: verdict.skipReason,
      skipDetail: verdict.skipDetail,
      eligible: verdict.decision.eligible,
      violatedRules: verdict.decision.violatedRules,
      unverifiedLabels: verdict.decision.unverifiedLabels,
      arrangement: verdict.eligibility.arrangement,
      relocationCountry: verdict.eligibility.relocationCountry,
      employmentType: verdict.eligibility.employmentType,
      rules: verdict.eligibility.rules,
      match: {
        verdict: verdict.match.verdict,
        weakReason: verdict.match.weakReason,
        coveredCount: verdict.match.coveredCount,
        totalCount: verdict.match.totalCount,
        unmetMandatory: verdict.match.unmetMandatory,
      },
      roleFamily: verdict.roleFamily,
    })),
    ranking,
  }
  return `${JSON.stringify(snapshot, null, 2)}\n`
}
