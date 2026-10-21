import { locateAts } from "./application-url.js"
import { foldForKeywords } from "./rules/rule-result.js"

/**
 * Deterministic pre-filters that run before any AI cost (architecture r1,
 * Journey 1). The order sets the reason shown when several apply.
 *
 * "Existing application or requisition record" has no table until slice 5;
 * the requisition-key unique index already stops a second Job Posting, so a
 * posting found again is never re-evaluated (see DiscoveryRepository.storeOnce).
 */
const SOFTWARE_TITLE =
  /\b(engineer|engineering|developer|programmer|software|frontend|front-end|front end|full[- ]?stack|backend|back-end|web|react|typescript|javascript|tech(nical)? lead|architect|sre|devops)\b/
const NON_SOFTWARE_TITLE =
  /\b(sales|account executive|recruiter|marketing|customer success|support specialist|designer|accountant|lawyer|counsel|nurse|driver|copywriter)\b/
/**
 * Slice 8 (8S.1, D8-13): customer-facing engineer titles that do not write
 * product code for a living. Skipped even though they contain "engineer".
 */
const NON_SOFTWARE_ENGINEER_TITLE =
  /\b(sales engineer|sales engineering|pre-sales engineer|presales engineer|pre sales engineer|support engineer|support engineering|customer success engineer|customer engineer|solutions engineer|solution engineer|solutions engineering|field engineer|field application engineer|field applications engineer)\b/
/** Slice 8 (8S.2, D8-14): whole words, so "HR" at the end of a title or before a comma counts. */
const HR_TITLE = /\b(hr|human resources)\b/
/** Only these whole words save an HR title; "engineering" as a department name does not. */
const ENGINEER_OR_DEVELOPER = /\b(engineer|developer)\b/

export type PreFilterResult =
  | Readonly<{ pass: true }>
  | Readonly<{ pass: false; reason: "not_software_role" }>

export function isSoftwareTitle(title: string): boolean {
  const folded = foldForKeywords(title)
  if (NON_SOFTWARE_ENGINEER_TITLE.test(folded)) return false
  if (HR_TITLE.test(folded) && !ENGINEER_OR_DEVELOPER.test(folded)) return false
  return SOFTWARE_TITLE.test(folded) && !(NON_SOFTWARE_TITLE.test(folded) && !/\bengineer/.test(folded))
}

/** Skips postings whose title is not a software role. Runs only when a posting is first stored (8S.5). Unknown titles pass (the model never decides this). */
export function preFilter(posting: Readonly<{ title: string | null }>): PreFilterResult {
  if (posting.title !== null && posting.title.trim() !== "" && !isSoftwareTitle(posting.title)) {
    return { pass: false, reason: "not_software_role" }
  }
  return { pass: true }
}

/**
 * AC 3.4: only Greenhouse, Lever and Ashby postings can be submitted
 * automatically, and never one from a board whose terms require manual apply.
 */
export function applyModeFor(applicationUrl: string, manualOnly: boolean): "automatic" | "manual" {
  return !manualOnly && locateAts(applicationUrl) !== null ? "automatic" : "manual"
}
