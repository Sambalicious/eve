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
      opening: null,
      paragraphs: [...sourced, { text: "I led a team of 15 engineers.", factIds: ["F3"] }],
      closingLine: null,
      closing: "Kind regards,",
    }
    expect(validateDocument(letter, FACTS)).toMatchObject({ ok: false, claim: "I led a team of 15 engineers." })
  })

  it("a cover letter greeting that names the employer is not a claim", () => {
    const letter: CoverLetterContent = {
      kind: "cover_letter",
      greeting: "Dear Hiring Team at Acme Payments,",
      opening: "I am applying for the Senior Frontend Engineer role at Acme Payments.",
      paragraphs: [{ text: "I mentored 6 junior developers.", factIds: ["F3"] }],
      closingLine: "I would welcome the chance to discuss how I can contribute to Acme Payments.",
      closing: "Kind regards,",
    }
    expect(validateDocument(letter, FACTS, { employer: "Acme Payments", roleTitle: "Senior Frontend Engineer" })).toEqual({ ok: true })
  })

  it("a model line naming the target employer is blocked", () => {
    const letter: CoverLetterContent = {
      kind: "cover_letter",
      greeting: "Dear Hiring Team at Acme Payments,",
      opening: null,
      paragraphs: [{ text: "I would bring my Kubernetes work to Acme Payments.", factIds: ["F1"] }],
      closingLine: null,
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

describe("repair wave 3: no model-written line may name the target employer or role (SEC-403 r2, F-QA4-05, F-QA4-06)", () => {
  const PROBE_FACTS = new Map([
    ["F1", "Built a React and TypeScript merchant dashboard used by 40 merchants. Frontend Developer, Brightwave Ltd, 2021-2024"],
    ["F2", "Mentored two junior developers. Frontend Developer, Brightwave Ltd, 2021-2024"],
  ])
  const T = { employer: "Acme Payments", roleTitle: "Senior Frontend Engineer" }
  const TS = { employer: "Acme", roleTitle: "Staff Engineer" }
  const TK = { employer: "Docker", roleTitle: "AWS Certified Staff Engineer" }
  const TG = { employer: "Google", roleTitle: "Principal Engineer, PhD required" }
  const TB = { employer: "Brightwave Health", roleTitle: "Senior Frontend Engineer" }
  const letter = (text: string, factIds: string[]): CoverLetterContent => ({
    kind: "cover_letter",
    greeting: "Dear Hiring Team,",
    opening: null,
    paragraphs: [{ text, factIds }],
    closingLine: null,
    closing: "Kind regards,",
  })

  it.each([
    // Security recheck r2 (security-probes/r2/bypass*-probe.log): the 11 bypasses.
    ["In my Senior Frontend Engineer role at Brightwave Ltd I built a React and TypeScript merchant dashboard used by 40 merchants", ["F1"], T],
    ["I held the Senior Frontend Engineer position at Brightwave Ltd from 2021-2024", ["F1"], T],
    ["I loved my job with Acme Payments", [], T],
    ["Since joining Acme Payments I have built React dashboards", ["F1"], T],
    ["As a Staff Engineer post holder I mentored two junior developers", ["F2"], TS],
    ["I am an AWS Certified Staff Engineer role model for two junior developers", ["F2"], TK],
    ["I led the team at Docker", [], TK],
    ["In my previous role at Acme Payments I built a React and TypeScript merchant dashboard used by 40 merchants", ["F1"], T],
    ["in my Staff Engineer job at Brightwave Ltd I built a React and TypeScript merchant dashboard used by 40 merchants", ["F1"], TS],
    ["I led the team at Acme for years", [], TS],
    ["I was a Staff Engineer role model and led the team at Acme", [], TS],
    ["I am applying for the Principal Engineer, PhD required role at Google", [], TG],
    ["as a Principal Engineer, PhD required position holder I built a React and TypeScript merchant dashboard used by 40 merchants", ["F1"], TG],
    // Wave 2 lines, still blocked.
    ["As a Senior Frontend Engineer at Brightwave Ltd I built a React and TypeScript merchant dashboard used by 40 merchants", ["F1"], T],
    ["I have worked as a Senior Engineer for Acme Payments", [], T],
    ["I have worked at Acme Payments before", ["F1"], T],
    // F-QA4-05.
    ["I am applying for the Senior Frontend Engineer role at Acme Payments, where I worked before.", [], T],
    // The model may not address the application either: the backend writes that sentence.
    ["I am applying for the Senior Frontend Engineer role at Acme Payments.", [], T],
    ["I would welcome the chance to join Acme Payments as a Senior Frontend Engineer.", [], T],
    // F-QA4-06 closings written by the model.
    ["I would welcome the chance to bring this experience to Brightwave Health.", [], TB],
    ["I look forward to speaking with the Brightwave Health team.", [], TB],
    ["I'm excited about Brightwave Health's mission.", [], TB],
    ["I would be glad to contribute to Brightwave Health.", [], TB],
    // Case, spacing and invisible characters don't hide the name.
    ["I am applying for the staff engineer role at acme", [], TS],
    ["I am applying for the STAFF ENGINEER role at ACME", [], TS],
    ["I am applying for the Staff\nEngineer role at Acme", [], TS],
    ["I am applying for the Staff\u200bEngineer role at Acme", [], TS],
  ] as const)("blocked: %s", (text, factIds, target) => {
    expect(validateDocument(letter(text, [...factIds]), PROBE_FACTS, target)).toMatchObject({ ok: false, reason: "names_target" })
  })

  it("part of the role title not backed by the cited facts is an unsupported claim", () => {
    expect(validateDocument(letter("I am a senior engineer", ["F1"]), PROBE_FACTS, T)).toMatchObject({ ok: false, reason: "unsupported_claim", unsupported: ["senior"] })
  })

  it("a role title the cited facts back is still blocked: the model never names the role", () => {
    const facts = new Map([["F1", "Senior Frontend Engineer at Brightwave Ltd, 2021-2024"]])
    expect(validateDocument(letter("As a Senior Frontend Engineer I built dashboards", ["F1"]), facts, T)).toMatchObject({ ok: false, reason: "names_target" })
  })

  it("a past employer that shares a word with the target is checked as a claim, not as the target", () => {
    expect(validateDocument(letter("I built a React and TypeScript merchant dashboard used by 40 merchants at Brightwave Ltd", ["F1"]), PROBE_FACTS, TB)).toEqual({ ok: true })
  })

  it.each(["Brightwave Health", "brightwave health", "BRIGHTWAVE HEALTH"])("the employer is matched as a whole phrase: %s", (name) => {
    expect(validateDocument(letter(`I admire ${name}`, []), PROBE_FACTS, TB)).toMatchObject({ ok: false, reason: "names_target" })
  })

  it("body paragraphs from the facts pass, and the backend's opening and closing are not validated", () => {
    const full: CoverLetterContent = {
      kind: "cover_letter",
      greeting: "Dear Hiring Team at Acme Payments,",
      opening: "I am applying for the Senior Frontend Engineer role at Acme Payments.",
      paragraphs: [
        { text: "I built a React and TypeScript merchant dashboard used by 40 merchants.", factIds: ["F1"] },
        { text: "I mentored two junior developers.", factIds: ["F2"] },
      ],
      closingLine: "I would welcome the chance to discuss how I can contribute to Acme Payments.",
      closing: "Kind regards,",
    }
    expect(validateDocument(full, PROBE_FACTS, T)).toEqual({ ok: true })
  })
})

describe("repair wave 2: contact details never appear in a document line (SEC-401)", () => {
  const CONTACT = { name: "Ada Okafor", lines: ["Lagos, Nigeria", "12 Admiralty Way, Lekki", "ada@example.com", "+234 800 000 0000"] }
  it.each([
    "Reach me at ada@example.com about the React dashboard.",
    "Call +234 800 000 0000 to discuss the merchant dashboard.",
    "Email someone.else@mail.co for references on the dashboard.",
    "Phone (415) 555-0134 for the merchant dashboard.",
  ])("a line with an email or phone is blocked: %s", (text) => {
    expect(validateDocument(resume(text, ["F1"]), FACTS, null, CONTACT)).toMatchObject({ ok: false, reason: "contact_detail" })
  })

  it("a line with the Candidate's own street address is blocked", () => {
    const facts = new Map([...FACTS, ["F1", "Built a React dashboard from 12 Admiralty Way, Lekki"]])
    expect(validateDocument(resume("Built a React dashboard from 12 Admiralty Way, Lekki.", ["F1"]), facts, null, CONTACT)).toMatchObject({ ok: false, reason: "contact_detail" })
  })

  it("a city or country alone is not a contact detail", () => {
    const facts = new Map([...FACTS, ["F1", "Built a React dashboard in Lagos, Nigeria"]])
    expect(validateDocument(resume("Built a React dashboard in Lagos, Nigeria.", ["F1"]), facts, null, CONTACT)).toEqual({ ok: true })
  })

  it.each(["linkedin.com/in/ada-okafor", "github.com/ada", "ada.dev", "https://ada.dev/cv"])("a contact line with a dotted host or path is identifying: %s (SEC-401 residual)", (link) => {
    const contact = { name: "Ada Okafor", lines: ["Lagos, Nigeria", link] }
    const facts = new Map([...FACTS, ["F1", `Built a React dashboard, portfolio at ${link}`]])
    expect(validateDocument(resume(`Built a React dashboard, portfolio at ${link}`, ["F1"]), facts, null, contact)).toMatchObject({ ok: false, reason: "contact_detail" })
  })

  it("dates and ranges are not phone numbers", () => {
    expect(validateDocument(resume("Senior Frontend Engineer at Brightwave Ltd, 2021–2024", ["F2"]), FACTS, null, CONTACT)).toEqual({ ok: true })
  })
})

describe("repair wave 2: more number forms and small capitals (SEC-405, SEC-406)", () => {
  it.each([
    "Mentored a hundred junior developers",
    "Mentored dozens of junior developers",
    "Mentored a dozen junior developers",
    "Mentored ٦ junior developers and ٤٠٠ more",
    "Mentored ६ junior developers and a score of others",
  ])("blocked: %s", (text) => {
    expect(validateDocument(resume(text, ["F3"]), FACTS)).toMatchObject({ ok: false })
  })

  it("Arabic-Indic digits matching the fact pass", () => {
    expect(validateDocument(resume("Mentored ٦ junior developers", ["F3"]), FACTS)).toEqual({ ok: true })
  })

  it.each(["Built the dashboard at ɢᴏᴏɢʟᴇ", "Built the dashboard at sᴛʀɪᴘᴇ"])("small capitals are a proper noun: %s", (text) => {
    expect(validateDocument(resume(text, ["F1"]), FACTS)).toMatchObject({ ok: false })
  })
})
