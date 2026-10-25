import { describe, expect, it } from "vitest"

import {
  buildHiringSearchGroups,
  hiringFamilies,
  hiringHintTerms,
  hiringSearchInputsResponseSchema,
  resolveHiringFamily,
} from "./hiring-contracts-shim"

/**
 * Pins the temporary shim to api-contract.md's worked example and rules, so
 * the web's rendering tests run on the contract's output. Deleted with the
 * shim at integration (the contracts package owns the builder's tests).
 */
describe("hiring contracts shim (api-contract.md, Phase 1)", () => {
  it("reproduces the contract's worked example byte for byte", () => {
    const [group, ...rest] = buildHiringSearchGroups({
      family: "senior_frontend",
      frameworks: ["React"],
      technologies: ["TypeScript"],
      hintTerms: ["remote", "relocation", "visa sponsorship"],
    })
    expect(rest).toEqual([])
    expect(group.linkedinExpression).toBe(
      '("we\'re hiring" OR "we are hiring" OR "now hiring" OR "join our team") AND ("frontend engineer" OR "frontend developer" OR "front-end engineer") AND ("React" OR "TypeScript") AND ("remote" OR "relocation" OR "visa sponsorship")'
    )
    expect(group.linkedin).toBe(
      "https://www.linkedin.com/search/results/content/?keywords=(%22we%27re%20hiring%22%20OR%20%22we%20are%20hiring%22%20OR%20%22now%20hiring%22%20OR%20%22join%20our%20team%22)%20AND%20(%22frontend%20engineer%22%20OR%20%22frontend%20developer%22%20OR%20%22front-end%20engineer%22)%20AND%20(%22React%22%20OR%20%22TypeScript%22)%20AND%20(%22remote%22%20OR%20%22relocation%22%20OR%20%22visa%20sponsorship%22)&sortBy=%22date_posted%22&datePosted=%22past-week%22"
    )
    expect(group.google).toBe(
      "https://www.google.com/search?q=site%3Alinkedin.com%2Fposts%20(%22we%27re%20hiring%22%20OR%20%22we%20are%20hiring%22%20OR%20%22now%20hiring%22%20OR%20%22join%20our%20team%22)%20(%22frontend%20engineer%22%20OR%20%22frontend%20developer%22%20OR%20%22front-end%20engineer%22)%20(%22React%22%20OR%20%22TypeScript%22)%20(%22remote%22%20OR%20%22relocation%22%20OR%20%22visa%20sponsorship%22)&tbs=qdr%3Aw"
    )
    expect(group.alertsQuery).toBe(
      'site:linkedin.com/posts ("we\'re hiring" OR "we are hiring" OR "now hiring" OR "join our team") ("frontend engineer" OR "frontend developer" OR "front-end engineer") ("React" OR "TypeScript") ("remote" OR "relocation" OR "visa sponsorship")'
    )
    expect(group.label).toBe("React, TypeScript")
  })

  it("gives one any-technology group with no technology clause for empty lists, and [] for other", () => {
    const groups = buildHiringSearchGroups({ family: "senior_frontend", frameworks: [], technologies: [], hintTerms: [] })
    expect(groups).toHaveLength(1)
    expect(groups[0].label).toBe("")
    expect(groups[0].terms).toEqual([])
    expect(groups[0].linkedinExpression).toBe(
      '("we\'re hiring" OR "we are hiring" OR "now hiring" OR "join our team") AND ("frontend engineer" OR "frontend developer" OR "front-end engineer")'
    )
    expect(buildHiringSearchGroups({ family: "other", frameworks: ["React"], technologies: [], hintTerms: [] })).toEqual([])
  })

  it("splits 40 terms into 10 groups of 4", () => {
    const terms = Array.from({ length: 40 }, (_, i) => `T${i + 1}`)
    const groups = buildHiringSearchGroups({ family: "backend", frameworks: [], technologies: terms, hintTerms: [] })
    expect(groups.map((g) => g.terms.length)).toEqual(Array(10).fill(4))
  })

  it("hint terms follow the three booleans; null gives none", () => {
    expect(hiringHintTerms(null)).toEqual([])
    expect(hiringHintTerms({ remoteAccepted: true, relocationAccepted: false, sponsorshipNeededForRelocation: true })).toEqual(["remote"])
    expect(hiringHintTerms({ remoteAccepted: false, relocationAccepted: true, sponsorshipNeededForRelocation: true })).toEqual([
      "relocation",
      "visa sponsorship",
    ])
  })

  it("families keep catalog order and drop other; resolve falls back to the first", () => {
    expect(hiringFamilies(["backend", "senior_frontend", "other", "fullstack"])).toEqual(["senior_frontend", "fullstack", "backend"])
    expect(resolveHiringFamily(["backend", "fullstack"], null)).toBe("fullstack")
    expect(resolveHiringFamily(["backend", "fullstack"], "backend")).toBe("backend")
    expect(resolveHiringFamily(["backend", "fullstack"], "Backend")).toBe("fullstack")
    expect(resolveHiringFamily(["other"], "senior_frontend")).toBeNull()
  })

  it("the response parse is strict", () => {
    expect(hiringSearchInputsResponseSchema.parse({ hintTerms: ["remote"] })).toEqual({ hintTerms: ["remote"] })
    expect(() => hiringSearchInputsResponseSchema.parse({ hintTerms: ["onsite"] })).toThrow()
    expect(() => hiringSearchInputsResponseSchema.parse({ hintTerms: [], extra: 1 })).toThrow()
  })
})
