import { roleFamilySchema } from "@eve/contracts"
import { describe, expect, it } from "vitest"

import { TIER } from "../../discovery/rules/ranking.js"
import { ownerValues } from "./0018-owner-preferences.js"

/**
 * EPIC-0002 A1 (D16, architecture r4): the owner's stored role family keys are
 * the contracts `roleFamily` enum, `senior_frontend` included. No catalog
 * rename: the key slice B reads is the key ranking.ts and the API use.
 */
describe("migration 0018: owner role family tiers", () => {
  const tiers = ownerValues("Africa/Lagos", "23:00", { amount: "5000.00", currency: "USD" }).roleFamilyTiers

  it("keys every tier by a member of the contracts roleFamily enum", () => {
    for (const key of Object.keys(tiers)) expect(roleFamilySchema.options).toContain(key)
  })

  it("covers every role family exactly once, with senior_frontend in tier 1", () => {
    expect(Object.keys(tiers).sort()).toEqual([...roleFamilySchema.options].sort())
    expect(tiers).toMatchObject({ senior_frontend: 1 })
  })

  it("keeps ranking.ts's tiers, shifted from 0..2 to 1..3", () => {
    const shifted = Object.fromEntries(Object.entries(TIER).map(([family, tier]) => [family, tier + 1]))
    expect(tiers).toEqual(shifted)
  })
})
