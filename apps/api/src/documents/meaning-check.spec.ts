import { describe, expect, it } from "vitest"

import { MEANING_CHECK_SYSTEM_PROMPT, buildMeaningCheckPrompt, supportedTexts } from "./meaning-check.js"
import { meaningKey } from "./line-text.js"

/** EPIC-0012 design 1e: the posting-term sentence, word for word. */
const POSTING_TERMS_SENTENCE =
  'Words in <posting_terms> come from the job posting, not from the facts. Accept one only when it names the field, sector or purpose of the same work the facts describe, so a reader would agree the fact is an example of it ("renewable energy" for wind farm projects). Answer false when it adds a skill, method, tool, responsibility, title, seniority or scope the facts don\'t state, or relabels a different kind of work as the posting\'s kind.'

/** EPIC-0012 Revision 2, 2f: the quoted company-direction sentence, word for word. */
const COMPANY_DIRECTION_SENTENCE =
  "A line may quote the employer's own words in quotation marks. That quote is the employer's goal, not evidence about the candidate. Answer false if any sentence in the line says or suggests that the candidate's work met, delivered, reached, advanced or contributed to that goal."

const ITEM = {
  line: { text: "Built wind farm financial models for renewable energy projects.", factIds: ["F1"] },
  facts: ["Built wind farm financial models for offshore projects"],
  postingTerms: ["renewable", "energy"],
}

describe("EPIC-0012 rule 2: the posting terms the meaning check sees", () => {
  it("keeps the 1e sentence verbatim", () => {
    expect(MEANING_CHECK_SYSTEM_PROMPT).toContain(POSTING_TERMS_SENTENCE)
  })

  it("keeps the 2f company-direction sentence verbatim", () => {
    expect(MEANING_CHECK_SYSTEM_PROMPT).toContain(COMPANY_DIRECTION_SENTENCE)
    // It sits next to the 1e sentence, before the untrusted-data rule.
    const direction = MEANING_CHECK_SYSTEM_PROMPT.indexOf(COMPANY_DIRECTION_SENTENCE)
    expect(direction).toBeGreaterThan(MEANING_CHECK_SYSTEM_PROMPT.indexOf(POSTING_TERMS_SENTENCE))
    expect(direction).toBeLessThan(MEANING_CHECK_SYSTEM_PROMPT.indexOf("The job posting is not evidence"))
  })

  it("puts each item's posting terms in their own block and neutralises angle brackets", () => {
    const prompt = buildMeaningCheckPrompt([ITEM, { ...ITEM, postingTerms: ["<renewable>"] }])
    expect(prompt).toContain("<posting_terms>\n- renewable\n- energy\n</posting_terms>")
    expect(prompt).toContain("<posting_terms>\n- ‹renewable›\n</posting_terms>")
    // One block per item, in item order.
    expect(prompt.match(/<posting_terms>/g)).toHaveLength(2)
    expect(prompt.indexOf("<posting_terms>")).toBeGreaterThan(prompt.indexOf("</facts>"))
  })

  it("sends an empty block when the posting lends no terms, and never the posting text", () => {
    const prompt = buildMeaningCheckPrompt([{ ...ITEM, postingTerms: [] }])
    expect(prompt).toContain("<posting_terms>\n\n</posting_terms>")
  })

  it("accepts only an explicit supported: true for a known id", () => {
    const items = [ITEM]
    expect(supportedTexts(items, { results: [{ id: 0, supported: true }] })).toEqual(new Set([meaningKey(ITEM.line.text, ITEM.line.factIds)]))
    expect(supportedTexts(items, { results: [{ id: 0, supported: false }] })).toEqual(new Set())
    expect(supportedTexts(items, { results: [{ id: 7, supported: true }] })).toEqual(new Set())
  })
})
