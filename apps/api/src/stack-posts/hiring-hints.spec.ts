import { Logger } from "@nestjs/common"
import { afterEach, describe, expect, it, vi } from "vitest"

import { ownerValues } from "../db/migrations/0018-owner-preferences.js"
import type { CandidateTx } from "../db/tenant-database.js"
import { PREFERENCES_PARSE_FAILED, excludedCountryNames, hiringInputsIn, parseHintPreferences, targetCountryGroups } from "./hiring-hints.js"

/**
 * EPIC-0007 Phase 1 (contract v1.19.0, AC 2.5, 2.6; threat model P1-7) and D19.
 * The 0018 owner values give all three terms and the five excluded countries: if
 * EPIC-0002 slice B1 renames a key, this fails.
 */
const OWNER = ownerValues("Africa/Lagos", "23:00", { amount: "5000.00", currency: "USD" })
const OWNER_EXCLUDED = ["Oman", "Turkey", "Jordan", "Lebanon", "Thailand"]

/** A CandidateTx stand-in that answers the one `job_preferences` select with `row`. */
function trxReturning(row: { values: unknown } | undefined): { trx: CandidateTx; wheres: unknown[][] } {
  const wheres: unknown[][] = []
  const query = {
    select: () => query,
    where: (...args: unknown[]) => {
      wheres.push(args)
      return query
    },
    executeTakeFirst: async () => row,
  }
  return { trx: { selectFrom: (table: string) => (table === "job_preferences" ? query : undefined) } as unknown as CandidateTx, wheres }
}

afterEach(() => vi.restoreAllMocks())

describe("parseHintPreferences", () => {
  it("reads the three 0018 booleans and ignores every other key", () => {
    expect(parseHintPreferences(OWNER)).toEqual({ remoteAccepted: true, relocationAccepted: true, sponsorshipNeededForRelocation: true })
  })

  it.each([[null], ["x"], [[]], [{}], [{ remoteAccepted: "true", relocationAccepted: true, sponsorshipNeededForRelocation: true }], [{ remoteAccepted: true, relocationAccepted: true }]])("is null for %j", (values) => {
    expect(parseHintPreferences(values)).toBeNull()
  })
})

describe("excludedCountryNames (D19)", () => {
  it("maps the 0018 codes to display names in stored order", () => {
    expect(excludedCountryNames(OWNER)).toEqual(OWNER_EXCLUDED)
  })

  it("skips unknown codes and duplicates, and reads the new IN and PK codes", () => {
    expect(excludedCountryNames({ excludedRelocationCountries: ["IN", "XX", "PK", "IN"] })).toEqual(["India", "Pakistan"])
  })

  it.each([[null], ["x"], [[]], [{}], [{ excludedRelocationCountries: "OM" }], [{ excludedRelocationCountries: [1] }]])("is [] for %j", (values) => {
    expect(excludedCountryNames(values)).toEqual([])
  })
})

describe("targetCountryGroups (D20)", () => {
  it("maps codes to their display name and city terms, in saved order", () => {
    expect(targetCountryGroups({ targetCountries: ["SA", "AE", "QA"] })).toEqual([
      { name: "Saudi Arabia", terms: ["riyadh", "jeddah"] },
      { name: "United Arab Emirates", terms: ["uae", "dubai", "abu dhabi"] },
      { name: "Qatar", terms: ["doha"] },
    ])
  })

  it("skips unknown codes and duplicates, and carries the new IN and PK codes", () => {
    expect(targetCountryGroups({ targetCountries: ["IN", "XX", "PK", "IN"] })).toEqual([
      { name: "India", terms: ["bangalore", "bengaluru", "mumbai", "delhi", "new delhi", "hyderabad", "pune", "chennai", "gurgaon", "noida"] },
      { name: "Pakistan", terms: ["karachi", "lahore", "islamabad", "rawalpindi", "faisalabad"] },
    ])
  })

  it.each([[null], ["x"], [[]], [{}], [{ targetCountries: "SA" }], [{ targetCountries: [1] }]])("is [] for %j", (values) => {
    expect(targetCountryGroups(values)).toEqual([])
  })
})

describe("hiringInputsIn (AC 2.5, 2.6, D19, D20)", () => {
  it("the Operator's 0018 Job Preferences give all three hint terms, the five countries and no search country", async () => {
    const { trx, wheres } = trxReturning({ values: OWNER })
    expect(await hiringInputsIn(trx, "candidate-a")).toEqual({ hintTerms: ["remote", "relocation", "visa sponsorship"], excludedCountryTerms: OWNER_EXCLUDED, targetCountries: [] })
    expect(wheres).toEqual([["candidate_id", "=", "candidate-a"]])
  })

  it("reads the searched countries from the row", async () => {
    const values = { ...OWNER, targetCountries: ["SA", "AE"] }
    expect((await hiringInputsIn(trxReturning({ values }).trx, "a")).targetCountries).toEqual([
      { name: "Saudi Arabia", terms: ["riyadh", "jeddah"] },
      { name: "United Arab Emirates", terms: ["uae", "dubai", "abu dhabi"] },
    ])
  })

  it("pay floor, hours, industries, employment types and seniority add no term", async () => {
    const values = { ...OWNER, remoteAccepted: false, relocationAccepted: false, payFloor: { amount: "9999.00" }, employmentTypes: ["contract"], seniorityLevels: "senior", excludedIndustries: ["remote"] }
    expect(await hiringInputsIn(trxReturning({ values }).trx, "a")).toEqual({ hintTerms: [], excludedCountryTerms: OWNER_EXCLUDED, targetCountries: [] })
  })

  it("no Job Preferences row gives [] for every list without a log", async () => {
    const warn = vi.spyOn(Logger.prototype, "warn")
    expect(await hiringInputsIn(trxReturning(undefined).trx, "a")).toEqual({ hintTerms: [], excludedCountryTerms: [], targetCountries: [] })
    expect(warn).not.toHaveBeenCalled()
  })

  it("an unreadable row gives [] for every list and logs the event with no value (P1-7)", async () => {
    const warn = vi.spyOn(Logger.prototype, "warn").mockImplementation(() => undefined)
    const values = { remoteAccepted: "SECRET-VALUE", relocationAccepted: true, sponsorshipNeededForRelocation: true, excludedRelocationCountries: ["IN"], targetCountries: ["SA"] }
    expect(await hiringInputsIn(trxReturning({ values }).trx, "a")).toEqual({ hintTerms: [], excludedCountryTerms: [], targetCountries: [] })
    expect(warn.mock.calls).toEqual([[PREFERENCES_PARSE_FAILED]])
    expect(PREFERENCES_PARSE_FAILED).toBe("hiring.preferences_parse_failed")
  })
})
