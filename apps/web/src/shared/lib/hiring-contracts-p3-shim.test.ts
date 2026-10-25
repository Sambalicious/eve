import { describe, expect, it } from "vitest"
import { alertFeedsResponseSchema, stackPostsResponseSchema } from "@eve/contracts"

import {
  apiErrorResponseSchema,
  HIRING_ALERT_FEED_LIMIT,
  HIRING_ALERT_FEEDS_PATH,
  HIRING_FEED_VERIFICATION_PATH,
  HIRING_POSTS_PATH,
  hiringAlertFeedsResponseSchema,
  hiringPostsResponseSchema,
  stackPostsFieldErrorSchema,
} from "./hiring-contracts-p3-shim"

/** Pins the shim to api-contract.r1.md (Phase 3). Delete with the shim at the swap. */
describe("EPIC-0007 Phase 3 contract shim", () => {
  it("paths and the per-Candidate limit are the contract's", () => {
    expect(HIRING_ALERT_FEEDS_PATH).toBe("/v1/stack-posts/hiring-feeds")
    expect(HIRING_FEED_VERIFICATION_PATH).toBe("/v1/stack-posts/hiring-feeds/verification")
    expect(HIRING_POSTS_PATH).toBe("/v1/stack-posts/hiring-posts")
    expect(HIRING_ALERT_FEED_LIMIT).toBe(10)
  })

  it("the response schemas are the EPIC-0005 shapes (strict, limit 10)", () => {
    expect(hiringAlertFeedsResponseSchema).toBe(alertFeedsResponseSchema)
    expect(hiringPostsResponseSchema).toBe(stackPostsResponseSchema)
    expect(() => hiringAlertFeedsResponseSchema.parse({ verification: null, feeds: [], limit: 10, canRecordVerification: true })).toThrow()
    expect(hiringAlertFeedsResponseSchema.parse({ verification: null, feeds: [], limit: 10 })).toEqual({ verification: null, feeds: [], limit: 10 })
  })

  it("accepts url / in_other_list and keeps every EPIC-0005 problem", () => {
    expect(stackPostsFieldErrorSchema.parse({ field: "url", position: null, problem: "in_other_list" })).toEqual({
      field: "url",
      position: null,
      problem: "in_other_list",
    })
    expect(stackPostsFieldErrorSchema.parse({ field: "url", position: null, problem: "duplicate" }).problem).toBe("duplicate")
    expect(stackPostsFieldErrorSchema.safeParse({ field: "url", position: null, problem: "nope" }).success).toBe(false)
    expect(stackPostsFieldErrorSchema.safeParse({ field: "url", position: null, problem: "in_other_list", extra: 1 }).success).toBe(false)
  })

  it("the error envelope carries in_other_list and stays strict", () => {
    const body = {
      error: { code: "bad_request", message: "The request is not valid.", fieldErrors: [{ field: "url", position: null, problem: "in_other_list" }] },
    }
    expect(apiErrorResponseSchema.parse(body)).toEqual(body)
    expect(apiErrorResponseSchema.parse({ error: { code: "not_found", message: "Not found." } })).toEqual({
      error: { code: "not_found", message: "Not found." },
    })
    expect(apiErrorResponseSchema.safeParse({ error: { code: "bad_request", message: "x", extra: 1 } }).success).toBe(false)
    expect(apiErrorResponseSchema.safeParse({ error: { code: "bad_request", message: "x", fieldErrors: [] } }).success).toBe(false)
  })
})
