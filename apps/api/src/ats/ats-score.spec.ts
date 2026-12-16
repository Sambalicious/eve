import { describe, expect, it } from "vitest"

import { atsFit, atsKeywords, containsKeyword, keywordsStatedBy, normaliseForAts, scoreAts } from "./ats-score.js"

describe("ATS keyword matching", () => {
  it("forgives case, punctuation inside names, aliases and plurals", () => {
    expect(normaliseForAts("Next.js, Node.js & CI/CD")).toBe("nextjs nodejs cicd")
    expect(containsKeyword(normaliseForAts("Built apps in NextJS"), "Next.js")).toBe(true)
    expect(containsKeyword(normaliseForAts("Used Postgres daily"), "PostgreSQL")).toBe(true)
    expect(containsKeyword(normaliseForAts("Owned the design systems"), "design system")).toBe(true)
    expect(containsKeyword(normaliseForAts("Wrote JavaScript"), "JS")).toBe(true)
  })

  it("never matches a keyword inside another word or an everyday word", () => {
    expect(containsKeyword(normaliseForAts("The next release"), "Next.js")).toBe(false)
    expect(containsKeyword(normaliseForAts("Reactive streams"), "React")).toBe(false)
  })
})

describe("ATS keywords and score", () => {
  const keywords = atsKeywords(
    [{ name: "React" }, { name: "TypeScript" }, { name: "Vue" }, { name: "GitLab" }, { name: "react" }],
    [{ name: "accessibility" }, { name: "design systems" }],
    "GitLab"
  )

  it("dedupes keywords and leaves out the employer's own name", () => {
    expect(keywords.map((k) => k.keyword)).toEqual(["React", "TypeScript", "Vue", "accessibility", "design systems"])
  })

  it("tells matched, missing (in the profile) and gaps (not in the profile) apart", () => {
    const score = scoreAts(keywords, "Built React and TypeScript apps with a focus on accessibility.", "React TypeScript accessibility design systems")
    expect(score).toEqual({ score: 60, total: 5, matched: ["React", "TypeScript", "accessibility"], missing: ["design systems"], gaps: ["Vue"] })
  })

  it("a list of alternatives is one requirement that any of them meets", () => {
    const listed = atsKeywords(
      [
        { name: "Vue", quote: "Vue, React, or Angular" },
        { name: "React", quote: "Vue, React, or Angular" },
        { name: "Angular", quote: "Vue, React, or Angular" },
        { name: "Docker", quote: "Docker or Kubernetes" },
        { name: "Kubernetes", quote: "Docker or Kubernetes" },
        { name: "TypeScript", quote: "strong TypeScript" },
      ],
      null,
      null
    )
    const score = scoreAts(listed, "React and TypeScript", "React TypeScript")
    expect(score).toEqual({ score: 67, total: 3, matched: ["React", "TypeScript"], missing: [], gaps: ["Docker / Kubernetes"] })
    expect(atsFit(listed, "React TypeScript")).toBe(67)
  })

  it("ATS fit is the share of keywords the profile states", () => {
    expect(atsFit(keywords, "React TypeScript accessibility design systems")).toBe(80)
    expect(atsFit([], "anything")).toBe(0)
  })
})

describe("keywords the profile states, with the facts that state them", () => {
  const facts = [
    { id: "F1", text: "Built a React and TypeScript dashboard" },
    { id: "F2", text: "Built React Native screens" },
    { id: "F3", text: "Migrated React apps" },
    { id: "F4", text: "Led React training" },
    { id: "F5", text: "Wrote the API documentation" },
    { id: "F6", text: "Maintained the design system" },
  ]

  it("lists each posting keyword a fact states, with at most three facts, and drops a keyword no fact states", () => {
    const keywords = atsKeywords([{ name: "React" }, { name: "TypeScript" }, { name: "Kubernetes" }], null, null)
    expect(keywordsStatedBy(keywords, facts)).toEqual([
      { keyword: "React", factIds: ["F1", "F2", "F3"] },
      { keyword: "TypeScript", factIds: ["F1"] },
    ])
  })

  it("matches the keyword the way the ATS does, so a plural or an alias counts", () => {
    const keywords = atsKeywords(null, [{ name: "design systems" }], null)
    expect(keywordsStatedBy(keywords, facts)).toEqual([{ keyword: "design systems", factIds: ["F6"] }])
  })

  it("returns nothing when the profile states none of the posting's keywords", () => {
    expect(keywordsStatedBy(atsKeywords([{ name: "Go" }, { name: "Rust" }], null, null), facts)).toEqual([])
  })
})
