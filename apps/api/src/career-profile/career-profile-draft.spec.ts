import { describe, expect, it } from "vitest"

import { buildVerifiedSections } from "./career-profile-draft.js"
import { normaliseForQuote } from "./source-quote.js"

const resumeText = normaliseForQuote(
  "Brightwave Ltd, Senior Frontend Engineer, 2021-2024\nLed a team of 4 frontend engineers at Brightwave Ltd, 2021-2024\nSkills: React, TypeScript"
)
let counter = 0
const newId = () => `id-${++counter}`

describe("buildVerifiedSections", () => {
  it("keeps facts whose quotes appear in the resume and stores the quote", () => {
    counter = 0
    const result = buildVerifiedSections(
      {
        sections: [
          {
            kind: "experience",
            title: "Senior Frontend Engineer",
            organization: "Brightwave Ltd",
            period: "2021-2024",
            sourceQuote: "Brightwave Ltd, Senior Frontend Engineer, 2021-2024",
            facts: [{ text: "Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024", sourceQuote: "Led a team of 4 frontend engineers at Brightwave Ltd" }],
          },
        ],
      },
      resumeText,
      newId
    )
    expect(result.rejectedFacts).toBe(0)
    expect(result.sections).toEqual([
      {
        id: "id-1",
        kind: "experience",
        title: "Senior Frontend Engineer",
        organization: "Brightwave Ltd",
        period: "2021-2024",
        sourceQuote: "Brightwave Ltd, Senior Frontend Engineer, 2021-2024",
        facts: [{ id: "id-2", text: "Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024", sourceQuote: "Led a team of 4 frontend engineers at Brightwave Ltd" }],
      },
    ])
  })

  it("drops a fact whose quote is not in the resume, and counts it", () => {
    const result = buildVerifiedSections(
      {
        sections: [
          {
            kind: "skills",
            title: "Skills",
            organization: null,
            period: null,
            sourceQuote: "Skills: React, TypeScript",
            facts: [
              { text: "React", sourceQuote: "Skills: React" },
              { text: "Kubernetes", sourceQuote: "Skills: Kubernetes" },
            ],
          },
        ],
      },
      resumeText,
      newId
    )
    expect(result.rejectedFacts).toBe(1)
    expect(result.sections[0]?.facts.map((fact) => fact.text)).toEqual(["React"])
  })

  it("drops a whole section whose own quote is invented, counting its facts", () => {
    const result = buildVerifiedSections(
      {
        sections: [
          {
            kind: "experience",
            title: "Staff Engineer",
            organization: "Google",
            period: "2024-2025",
            sourceQuote: "Google, Staff Engineer, 2024-2025",
            facts: [{ text: "Led a team of 4 frontend engineers", sourceQuote: "Led a team of 4 frontend engineers" }],
          },
        ],
      },
      resumeText,
      newId
    )
    expect(result.sections).toEqual([])
    expect(result.rejectedFacts).toBe(1)
  })

  it("drops a section left with no verified facts", () => {
    const result = buildVerifiedSections(
      {
        sections: [
          {
            kind: "skills",
            title: "Skills",
            organization: null,
            period: null,
            sourceQuote: "Skills: React, TypeScript",
            facts: [{ text: "Rust", sourceQuote: "Rust expert" }],
          },
        ],
      },
      resumeText,
      newId
    )
    expect(result.sections).toEqual([])
    expect(result.rejectedFacts).toBe(1)
  })
})
