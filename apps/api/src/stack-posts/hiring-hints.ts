import { Logger } from "@nestjs/common"
import { type HiringHintPreferences, type HiringHintTerm, type HiringSearchInputsResponse, hiringHintTerms } from "@eve/contracts"
import { z } from "zod"

import type { CandidateTx } from "../db/tenant-database.js"
import { PLACES } from "../discovery/rules/places.js"

/**
 * EPIC-0007 Phase 1 (contract v1.19.0, architecture r1 SA-4): the three Job
 * Preferences booleans the hiring search links read. Non-strict: every other
 * key (pay floor, hours, countries, industries, employment types, seniority)
 * is ignored here, so none of them adds a hint term (AC 2.6). The keys are
 * 0018's and provisional until EPIC-0002 slice B1; a rename fails
 * `hiring-hints.spec.ts`.
 */
const hintPreferencesSchema = z.object({
  remoteAccepted: z.boolean(),
  relocationAccepted: z.boolean(),
  sponsorshipNeededForRelocation: z.boolean(),
})

/** D19/D20: the country lists, read leniently from the same row. */
const countryListsSchema = z.object({
  excludedRelocationCountries: z.array(z.string()).optional(),
  targetCountries: z.array(z.string()).optional(),
})

/** The event logged, with no values (threat model P1-7), when a stored row cannot be read. */
export const PREFERENCES_PARSE_FAILED = "hiring.preferences_parse_failed"

const logger = new Logger("HiringHints")

/** A stored `job_preferences.values`, or null when it lacks one of the three booleans. Pure. */
export function parseHintPreferences(values: unknown): HiringHintPreferences | null {
  const parsed = hintPreferencesSchema.safeParse(values)
  return parsed.success ? parsed.data : null
}

/**
 * D19: the country display names the search links can negate, in stored order,
 * unique. Unknown codes are skipped; a row without the key gives [].
 * Pure. The names come from `places.ts`, so the link and the eligibility rule
 * (`locations.ts`) speak the same language.
 */
export function excludedCountryNames(values: unknown): string[] {
  const parsed = countryListsSchema.safeParse(values)
  if (!parsed.success) return []
  const names: string[] = []
  for (const code of parsed.data.excludedRelocationCountries ?? []) {
    const place = PLACES.find((candidate) => candidate.code === code)
    if (place !== undefined && !names.includes(place.name)) names.push(place.name)
  }
  return names
}

/**
 * D20: the searched countries, by display name, each with the city names its Google
 * clause may quote. Unknown codes are skipped, duplicates collapse, and a row without
 * the key gives [] (no country filter). Pure. Names come from `places.ts`.
 */
export function targetCountryGroups(values: unknown): HiringSearchInputsResponse["targetCountries"] {
  const parsed = countryListsSchema.safeParse(values)
  if (!parsed.success) return []
  const groups: HiringSearchInputsResponse["targetCountries"] = []
  for (const code of parsed.data.targetCountries ?? []) {
    const place = PLACES.find((candidate) => candidate.code === code)
    if (place === undefined || groups.some((group) => group.name === place.name)) continue
    const lower = place.name.toLocaleLowerCase("en")
    const terms = place.names.filter((name) => name.toLocaleLowerCase("en") !== lower)
    groups.push({ name: place.name, terms: [...terms] })
  }
  return groups
}

export type HiringSearchInputs = Readonly<{
  hintTerms: HiringHintTerm[]
  excludedCountryTerms: string[]
  targetCountries: HiringSearchInputsResponse["targetCountries"]
}>

/**
 * AC 2.5, D19, D20: the scope Candidate's hint terms, excluded countries and
 * searched countries, read in the caller's `CandidateTx` (forced RLS plus
 * `candidate_id`). No row gives [] for every list silently; an unreadable row
 * gives [] for every list and logs
 * `hiring.preferences_parse_failed` without any value. Reads only.
 */
export async function hiringInputsIn(trx: CandidateTx, candidateId: string): Promise<HiringSearchInputs> {
  const row = await trx.selectFrom("job_preferences").select("values").where("candidate_id", "=", candidateId).executeTakeFirst()
  if (row === undefined) return { hintTerms: [], excludedCountryTerms: [], targetCountries: [] }
  const preferences = parseHintPreferences(row.values)
  if (preferences === null) {
    logger.warn(PREFERENCES_PARSE_FAILED)
    return { hintTerms: [], excludedCountryTerms: [], targetCountries: [] }
  }
  return {
    hintTerms: hiringHintTerms(preferences),
    excludedCountryTerms: excludedCountryNames(row.values),
    targetCountries: targetCountryGroups(row.values),
  }
}
