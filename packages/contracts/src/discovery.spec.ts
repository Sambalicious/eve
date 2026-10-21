import { describe, expect, it } from "vitest"

import {
  JOB_POSTINGS_CURSOR_MAX_LENGTH,
  JOB_POSTINGS_DEFAULT_LIMIT,
  jobPostingsPath,
  jobPostingsQuerySchema,
  jobPostingsResponseSchema,
  roleFamilySchema,
} from "./index.js"

const parse = (query: Record<string, unknown>) => jobPostingsQuerySchema.safeParse(query)

describe("v1.12.0 GET /v1/job-postings query (slice 8, 8P.1, 8P.12, 8F.2, 8F.4)", () => {
  it("defaults: tab all, limit 25, no filter, no cursor", () => {
    expect(parse({})).toEqual({ success: true, data: { tab: "all", limit: JOB_POSTINGS_DEFAULT_LIMIT, families: [], keyword: null, cursor: null } })
    expect(JOB_POSTINGS_DEFAULT_LIMIT).toBe(25)
  })

  it.each(["1", "2", "25", "99", "100"])("accepts limit %s", (limit) => {
    expect(parse({ limit }).data?.limit).toBe(Number(limit))
  })

  it.each(["0", "101", "-1", "-25", "2.5", "25.0", "ten", "1e2", "1000", "", "025", "+5", " 5", "0x10"])("refuses limit %j", (limit) => {
    expect(parse({ limit }).success).toBe(false)
  })

  it("refuses a repeated parameter (an array) and unknown parameters", () => {
    expect(parse({ limit: ["1", "2"] }).success).toBe(false)
    expect(parse({ families: ["backend", "mobile"] }).success).toBe(false)
    for (const extra of ["page", "offset", "sort", "family", "q"]) expect(parse({ [extra]: "x" }).success).toBe(false)
  })

  it.each(["Ranked", "excluded", "ALL"])("refuses tab %s", (tab) => {
    expect(parse({ tab }).success).toBe(false)
  })

  it("families: comma list, deduplicated and sorted; empty means none", () => {
    expect(parse({ families: "mobile,backend,backend" }).data?.families).toEqual(["backend", "mobile"])
    expect(parse({ families: "" }).data?.families).toEqual([])
    expect(parse({ families: roleFamilySchema.options.join(",") }).data?.families).toHaveLength(9)
  })

  it.each(["robotics", "Backend", "BACKEND", "frontend", "devops", "backend,", ",backend", "backend,,mobile", "backend, mobile", "senior-frontend", "null"])(
    "refuses families %j",
    (families) => {
      expect(parse({ families }).success).toBe(false)
    }
  )

  it("keyword: trimmed; blank means none; at most 100 characters after trimming", () => {
    expect(parse({ keyword: "  react  " }).data?.keyword).toBe("react")
    expect(parse({ keyword: "   \t  " }).data?.keyword).toBeNull()
    expect(parse({ keyword: "" }).data?.keyword).toBeNull()
    expect(parse({ keyword: "a".repeat(100) }).data?.keyword).toBe("a".repeat(100))
    expect(parse({ keyword: `${" ".repeat(10)}${"a".repeat(100)}${" ".repeat(10)}` }).data?.keyword).toBe("a".repeat(100))
    expect(parse({ keyword: "a".repeat(101) }).success).toBe(false)
    expect(parse({ keyword: ` ${"a".repeat(101)} ` }).success).toBe(false)
    // Length is counted in UTF-16 code units, as the browser's maxlength counts it.
    expect(parse({ keyword: "😀".repeat(50) }).success).toBe(true)
    expect(parse({ keyword: "😀".repeat(51) }).success).toBe(false)
  })

  it("cursor: 1 to 1,024 characters; an empty cursor is refused", () => {
    expect(JOB_POSTINGS_CURSOR_MAX_LENGTH).toBe(1024)
    expect(parse({ cursor: "abc" }).data?.cursor).toBe("abc")
    expect(parse({ cursor: "" }).success).toBe(false)
    expect(parse({ cursor: "a".repeat(1024) }).success).toBe(true)
    expect(parse({ cursor: "a".repeat(1025) }).success).toBe(false)
  })
})

describe("v1.12.0 GET /v1/job-postings response and role families", () => {
  it("role families: the nine keys in display order (8R.1, 8R.7)", () => {
    expect(roleFamilySchema.options).toEqual([
      "senior_frontend",
      "technical_lead",
      "fullstack",
      "product_engineering",
      "backend",
      "mobile",
      "devops_platform",
      "people_management",
      "other",
    ])
  })

  it("requires nextCursor and totalCount", () => {
    expect(jobPostingsResponseSchema.safeParse({ postings: [], waitingToBeCheckedCount: 0, nextCursor: null, totalCount: 0 }).success).toBe(true)
    expect(jobPostingsResponseSchema.safeParse({ postings: [], waitingToBeCheckedCount: 0 }).success).toBe(false)
    expect(jobPostingsResponseSchema.safeParse({ postings: [], waitingToBeCheckedCount: 0, nextCursor: "", totalCount: 0 }).success).toBe(false)
    expect(jobPostingsResponseSchema.safeParse({ postings: [], waitingToBeCheckedCount: 0, nextCursor: null, totalCount: -1 }).success).toBe(false)
  })

  it("builds the path in the order tab, families, keyword, limit, cursor, leaving out defaults", () => {
    expect(jobPostingsPath({ tab: "ranked" })).toBe("/v1/job-postings?tab=ranked")
    expect(jobPostingsPath({ tab: "all", families: ["mobile", "backend"], keyword: "100% react", limit: 1, cursor: "a.b" })).toBe(
      "/v1/job-postings?tab=all&families=mobile%2Cbackend&keyword=100%25+react&limit=1&cursor=a.b"
    )
    expect(jobPostingsPath({ tab: "skipped", families: [], keyword: "  " })).toBe("/v1/job-postings?tab=skipped")
  })
})
