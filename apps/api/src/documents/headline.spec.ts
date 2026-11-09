import { describe, expect, it } from "vitest"

import { HEADLINE_MAX_WORDS, headlineDecision, headlineFor } from "./headline.js"

/** The checklist from design-decisions section 3: every case below is one line of it. */
describe("resume headline support (EPIC-0012 rule 1)", () => {
  it("prints the posting title when one profile title holds its words as one contiguous run", () => {
    expect(headlineFor("Sustainability Consultant", ["Sustainability Consultant"])).toBe("Sustainability Consultant")
    expect(headlineFor("Senior Frontend Engineer", ["Senior Frontend Engineer"])).toBe("Senior Frontend Engineer")
  })

  // Revision 2, R12: the run is in order. A reversed or interruptible title prints nothing.
  it("needs the posting title's words in one run and in their written order (Revision 2, R12)", () => {
    expect(headlineFor("Engineer Senior Frontend", ["Senior Frontend Engineer"])).toBeNull()
    expect(headlineFor("Data Engineer", ["Senior Data Platform Engineer"])).toBeNull()
    expect(headlineFor("Head of Finance", ["Finance Head"])).toBeNull()
  })

  it("needs the posting title's stop words as written, but they never make it unsupportable", () => {
    expect(headlineFor("Head of Finance", ["Head of Finance"])).toBe("Head of Finance")
    expect(headlineFor("Head of Finance", ["Head Finance"])).toBeNull()
    // A bracketed second role is one segment, so a contiguous run inside it prints (Revision 2, R12).
    expect(headlineFor("Head of Finance", ["Sustainability Analyst (Head of Finance from 2023)"])).toBe("Head of Finance")
  })

  it("prints nothing for a posting title in two segments, even when the words are supported (Revision 2, M1)", () => {
    expect(headlineFor("Analyst, Sustainability", ["Sustainability Analyst"])).toBeNull()
    expect(headlineFor("Sustainability Analyst / Consultant", ["Sustainability Analyst"])).toBeNull()
  })

  it("ignores profile words the posting title does not have: a subset is enough", () => {
    expect(headlineFor("Consultant", ["Senior Consultant"])).toBe("Consultant")
    expect(headlineFor("Frontend Engineer", ["Senior Frontend Engineer", "Head of Finance"])).toBe("Frontend Engineer")
  })

  it("treats seniority words as ordinary words: Lead is not Senior", () => {
    expect(headlineFor("Lead Engineer", ["Senior Engineer"])).toBeNull()
    expect(headlineFor("Senior Engineer", ["Lead Engineer"])).toBeNull()
    expect(headlineFor("Principal Engineer", ["Staff Engineer"])).toBeNull()
  })

  it("never combines two profile titles into a third", () => {
    expect(headlineFor("Head of Sustainability", ["Sustainability Analyst", "Head of Finance"])).toBeNull()
    expect(headlineDecision("Head of Sustainability", ["Sustainability Analyst", "Head of Finance"]).missing).toBe(1)
  })

  it("matches plurals on both sides", () => {
    expect(headlineFor("Data Scientists", ["Data Scientist"])).toBe("Data Scientists")
    expect(headlineFor("Data Scientist", ["Data Scientists"])).toBe("Data Scientist")
  })

  it("compares acronyms as written, dot for dot, with no expansion", () => {
    expect(headlineFor("ESG Analyst", ["E.S.G. Analyst"])).toBe("ESG Analyst")
    // A dotted printed title is refused by letterName (sentence punctuation), so dots only appear on the profile side.
    expect(headlineFor("E.S.G. Analyst", ["ESG Analyst"])).toBeNull()
  })

  it("joins two adjacent words into one both ways: front end and frontend", () => {
    expect(headlineFor("Frontend Developer", ["Front End Developer"])).toBe("Frontend Developer")
    expect(headlineFor("Front End Developer", ["Frontend Developer"])).toBe("Front End Developer")
  })

  it("removes parenthesised parts such as (m/f/d) before printing", () => {
    expect(headlineFor("Senior Frontend Engineer (m/f/d)", ["Senior Frontend Engineer"])).toBe("Senior Frontend Engineer")
    expect(headlineFor("Senior Frontend Engineer (m/w/x) (Remote)", ["Senior Frontend Engineer"])).toBe("Senior Frontend Engineer")
  })

  it("prints nothing for a title holding a digit", () => {
    expect(headlineFor("Senior Engineer 2", ["Senior Engineer 2"])).toBeNull()
    expect(headlineFor("Engineer 3 (Remote)", ["Engineer 3"])).toBeNull()
  })

  it("prints nothing for a location suffix the profile does not state", () => {
    expect(headlineFor("Senior Frontend Engineer - London", ["Senior Frontend Engineer"])).toBeNull()
    expect(headlineDecision("Senior Frontend Engineer - London", ["Senior Frontend Engineer"]).missing).toBe(1)
  })

  it("prints nothing when letterName rejects the title", () => {
    expect(headlineFor("Former Head of Finance", ["Former Head of Finance"])).toBeNull()
    expect(headlineFor("Senior Engineer. I hold a PhD", ["Senior Engineer. I hold a PhD"])).toBeNull()
    expect(headlineDecision("Former Head of Finance", ["Former Head of Finance"])).toEqual({ headline: null, missing: 0 })
  })

  it("drops stop words, so only meaningful words must be supported", () => {
    expect(headlineFor("Head of the Finance Office", ["Head of the Finance Office"])).toBe("Head of the Finance Office")
    expect(headlineFor("Head of Finance", ["Head of Finance"])).toBe("Head of Finance")
  })

  it("treats a title written with ' and ' as two segments, so it never prints (Revision 1, R5)", () => {
    expect(headlineFor("Head of Finance and Operations", ["Head of Finance and Operations"])).toBeNull()
  })

  it("refuses a title longer than the printed limit", () => {
    const long = "Senior Principal Staff Head Chief Director VP Lead Engineer"
    expect(long.split(" ").length).toBeGreaterThan(HEADLINE_MAX_WORDS)
    expect(headlineFor(long, [long])).toBeNull()
  })

  it("accepts an owner-approved alternate title as one extra single title", () => {
    expect(headlineFor("Head of Sustainability", ["Head of Finance"], ["Head of Sustainability"])).toBe("Head of Sustainability")
  })

  it("prints nothing and counts every word when the profile has no title to offer", () => {
    expect(headlineDecision("Sustainability Consultant", [])).toEqual({ headline: null, missing: 2 })
    expect(headlineFor(null, ["Sustainability Consultant"])).toBeNull()
    expect(headlineDecision(undefined, ["Sustainability Consultant"])).toEqual({ headline: null, missing: 0 })
  })
})
