import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"

import { describe, expect, it } from "vitest"

import { apiErrorCodeSchema, apiErrorResponseSchema } from "./errors.js"
import { ME_PATH, capabilitySchema, convertedFeatureSchema, meResponseSchema } from "./me.js"

/**
 * EPIC-0002 A2, contract v1.19.0 (run a2e, F-CR-03): main's EPIC-0006 took
 * v1.18.0 (`posting_hidden`), so A2's `GET /v1/me` and `feature_not_yet_available`
 * are the next minor version (architecture r6: one minor bump per slice,
 * numbered from main at merge time). Expected values come from the contract
 * handoff, not from the schemas.
 */
const source = (file: string) => readFileSync(fileURLToPath(new URL(file, import.meta.url)), "utf8")
const KOFI = "5b7c2a1e-3f4d-4e6a-9b8c-1d2e3f4a5b6c"

describe("v1.19.0 GET /v1/me", () => {
  it("path, features and capabilities", () => {
    expect(ME_PATH).toBe("/v1/me")
    expect(convertedFeatureSchema.options).toEqual(["submission", "notifications", "spend"])
    expect(capabilitySchema.options).toEqual(["available", "not_yet"])
  })

  it("accepts the A2 body and refuses unknown keys", () => {
    const body = { candidateId: KOFI, email: "kofi@example.test", isOperator: false, capabilities: { submission: "not_yet", notifications: "not_yet", spend: "not_yet" } }
    expect(meResponseSchema.parse(body)).toEqual(body)
    expect(meResponseSchema.safeParse({ ...body, extra: 1 }).success).toBe(false)
    expect(meResponseSchema.safeParse({ ...body, capabilities: { ...body.capabilities, spend: "soon" } }).success).toBe(false)
  })
})

describe("v1.19.0 feature_not_yet_available", () => {
  it("follows v1.18.0's posting_hidden in the code list", () => {
    const codes = apiErrorCodeSchema.options
    expect(codes.slice(-2)).toEqual(["posting_hidden", "feature_not_yet_available"])
  })

  it("the envelope carries feature only as a converted feature", () => {
    expect(apiErrorResponseSchema.parse({ error: { code: "feature_not_yet_available", message: "m", feature: "spend" } }).error.feature).toBe("spend")
    expect(apiErrorResponseSchema.safeParse({ error: { code: "feature_not_yet_available", message: "m", feature: "other" } }).success).toBe(false)
  })

  it("source comments label A2's additions v1.19.0, never v1.18.0", () => {
    expect(source("./me.ts")).toMatch(/EPIC-0002 A2 \(contract v1\.19\.0\)/)
    const errors = source("./errors.ts")
    expect(errors).toMatch(/v1\.19\.0: EPIC-0002 A2/)
    expect(errors).toMatch(/`feature` \(v1\.19\.0\)/)
    expect(errors).not.toMatch(/v1\.18\.0[^\n]*(EPIC-0002|feature_not_yet_available|`feature`)/)
  })
})
