import { describe, expect, it } from "vitest"

import type { CoverLetterContent, ResumeContent } from "./document-model.js"
import { validateDocument } from "./document-claims.js"

/** Gherkin r5 tailored-documents.feature background. */
const FACTS = new Map([
  ["F1", "Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd"],
  ["F2", "Senior Frontend Engineer at Brightwave Ltd, 2021–2024"],
  ["F3", "Mentored 6 junior developers"],
  ["F4", "Cut release cycle from 2 weeks to 3 days"],
])

function resume(line: string, factIds: readonly string[]): ResumeContent {
  return {
    kind: "resume",
    summary: [],
    experience: [{ heading: { text: "Senior Frontend Engineer, Brightwave Ltd, 2021–2024", factIds: ["F2"] }, bullets: [{ text: line, factIds }] }],
    skills: [],
    education: [],
  }
}

describe("every claim maps to a Career Profile fact (AC 5.3)", () => {
  it("a faithful resume passes", () => {
    const content: ResumeContent = {
      kind: "resume",
      summary: [{ text: "Senior Frontend Engineer who builds from scratch to production and mentors developers.", factIds: ["F1", "F2", "F3"] }],
      experience: [
        {
          heading: { text: "Senior Frontend Engineer, Brightwave Ltd, 2021–2024", factIds: ["F2"] },
          bullets: [
            { text: "Built a React and TypeScript merchant dashboard from scratch to production.", factIds: ["F1"] },
            { text: "Cut the release cycle from 2 weeks to 3 days.", factIds: ["F4"] },
            { text: "Mentored 6 junior developers.", factIds: ["F3"] },
          ],
        },
      ],
      skills: [{ text: "React, TypeScript", factIds: ["F1"] }],
      education: [],
    }
    expect(validateDocument(content, FACTS)).toEqual({ ok: true })
  })

  it("rephrasing and reordering is allowed (gherkin: maps to F1)", () => {
    expect(validateDocument(resume("Shipped a merchant dashboard from zero to production in React and TypeScript", ["F1"]), FACTS)).toEqual({ ok: true })
  })

  it.each([
    "10 years of Kubernetes experience",
    "Increased revenue by 40%",
    "Senior Frontend Engineer, 2018–2024",
    "AWS Certified Solutions Architect",
    "Staff Engineer at Brightwave Ltd",
    "Led a team of 15 engineers",
    "10 years of kubernetes experience",
    "Expert in rust and golang",
  ])("an unsourced claim is blocked and returned: %s", (claim) => {
    const result = validateDocument(resume(claim, ["F1", "F2"]), FACTS)
    expect(result).toMatchObject({ ok: false, claim })
  })

  it("a line that cites a fact ID outside the approved profile is blocked", () => {
    expect(validateDocument(resume("Built a React and TypeScript merchant dashboard", ["F99"]), FACTS)).toMatchObject({ ok: false, reason: "unknown_fact" })
  })

  it("a claim-bearing line that cites no fact is blocked", () => {
    expect(validateDocument(resume("Mentored 6 junior developers", []), FACTS)).toMatchObject({ ok: false, reason: "no_fact" })
  })

  it("a heading with a changed title or date is blocked", () => {
    const content: ResumeContent = { ...resume("Mentored 6 junior developers", ["F3"]) }
    const changed: ResumeContent = {
      ...content,
      experience: [{ ...content.experience[0]!, heading: { text: "Staff Engineer, Brightwave Ltd, 2021–2024", factIds: ["F2"] } }],
    }
    expect(validateDocument(changed, FACTS)).toMatchObject({ ok: false, claim: "Staff Engineer, Brightwave Ltd, 2021–2024" })
  })

  it("one unsourced claim among 12 sourced ones blocks the cover letter (boundary)", () => {
    const sourced = Array.from({ length: 12 }, () => ({ text: "I mentored 6 junior developers.", factIds: ["F3"] }))
    const letter: CoverLetterContent = {
      kind: "cover_letter",
      greeting: "Dear Hiring Team at Acme Payments,",
      paragraphs: [...sourced, { text: "I led a team of 15 engineers.", factIds: ["F3"] }],
      closing: "Kind regards,",
    }
    expect(validateDocument(letter, FACTS)).toMatchObject({ ok: false, claim: "I led a team of 15 engineers." })
  })

  it("a cover letter greeting that names the employer is not a claim", () => {
    const letter: CoverLetterContent = {
      kind: "cover_letter",
      greeting: "Dear Hiring Team at Acme Payments,",
      paragraphs: [{ text: "I am applying for the Senior Frontend Engineer role. I mentored 6 junior developers.", factIds: ["F2", "F3"] }],
      closing: "Kind regards,",
    }
    expect(validateDocument(letter, FACTS, { employer: "Acme Payments", roleTitle: "Senior Frontend Engineer" })).toEqual({ ok: true })
  })

  it("the target employer and role may be named in the letter without a fact, nothing else", () => {
    const letter: CoverLetterContent = {
      kind: "cover_letter",
      greeting: "Dear Hiring Team at Acme Payments,",
      paragraphs: [{ text: "I would bring my Kubernetes work to Acme Payments.", factIds: ["F1"] }],
      closing: "Kind regards,",
    }
    expect(validateDocument(letter, FACTS, { employer: "Acme Payments", roleTitle: "Senior Frontend Engineer" })).toMatchObject({ ok: false })
  })

  it("no mentoring fact means a mentoring line is blocked (AC 5.4 sad path)", () => {
    const withoutMentoring = new Map([...FACTS].filter(([id]) => id !== "F3"))
    expect(validateDocument(resume("Mentored 6 junior developers", ["F1"]), withoutMentoring)).toMatchObject({ ok: false })
  })

  it("a draft-only fact never validates (only approved facts are passed in)", () => {
    expect(validateDocument(resume("Staff Engineer at Brightwave Ltd", ["F9"]), FACTS)).toMatchObject({ ok: false, reason: "unknown_fact" })
  })
})
