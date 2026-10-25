import { foldForKeywords } from "./rule-result.js"

/**
 * EPIC-0006 (AC-2.2): the seniority marker stored on `job_posting`, a shared
 * fact. `entry`: the title has an entry-level marker and no mid-or-higher one.
 * `mid_plus`: it has a mid-or-higher marker. `none`: neither. Untitled: null
 * (never below the floor, AC-2.4). Whole words after `foldForKeywords`; the
 * title only, never the description or company. Migration 0020 carries a
 * frozen copy (0020-frozen.spec.ts keeps them equal).
 */
export type SeniorityMarker = "entry" | "mid_plus" | "none"

const MID_PLUS = /\b(mid|mid-level|intermediate|senior|sr|staff|principal|lead)\b/
const ENTRY =
  /\b(intern|internship|junior|jr|graduate|grad|new grad|entry level|entry-level|apprentice|apprenticeship|trainee|stagiaire|alternance|becario|becaria|pasante|praktikant|praktikantin|werkstudent|werkstudentin)\b/

export function seniorityMarker(title: string | null): SeniorityMarker | null {
  if (title === null || title.trim() === "") return null
  const folded = foldForKeywords(title)
  if (MID_PLUS.test(folded)) return "mid_plus"
  return ENTRY.test(folded) ? "entry" : "none"
}
