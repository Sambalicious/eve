import { describe, expect, it } from "vitest"

import {
  completionWordIn,
  directionAllowance,
  isQuoteLike,
  sentencesOf,
  unsourcedQuotationIn,
  withoutDirectionQuote,
} from "./company-direction.js"

/**
 * EPIC-0012 rule 4 (design 2d, 2e): a letter sentence may carry one span copied exactly from a stored
 * forward statement, inside quotation marks, in a sentence that says "you" or "your" about the employer
 * and holds no first-person word. Only that span leaves the claim and number checks.
 */
const QUOTES = ["Our aim is to halve operational emissions by 2030", "We will cut water use by 40% across the group"]

/** Everything a line may point at in the provenance tests: the stored quotes and one cited fact's words. */
const SOURCES = [...QUOTES, "Mentored 6 junior developers"]

/** Whitespace runs are noise in these checks; the words are what matter. */
const collapsed = (text: string | null) => text?.replace(/\s+/g, " ").trim() ?? null

describe("EPIC-0012 rule 4: the quoted direction span", () => {
  it("removes an exactly copied span of three or more words and spends the allowance", () => {
    const allowance = directionAllowance()
    const text = "Your aim to “halve operational emissions by 2030” is clear."
    expect(collapsed(withoutDirectionQuote(text, QUOTES, allowance))).toBe("Your aim to is clear.")
    expect(allowance.used).toBe(true)
  })

  it("accepts straight quotes as well as typographic ones", () => {
    expect(collapsed(withoutDirectionQuote('Your plan to "halve operational emissions by 2030" is clear.', QUOTES, directionAllowance()))).toBe(
      "Your plan to is clear."
    )
  })

  it("takes a span from the middle of a stored quote, copied word for word", () => {
    expect(collapsed(withoutDirectionQuote("Your target of “cut water use by 40%” is clear.", QUOTES, directionAllowance()))).toBe(
      "Your target of is clear."
    )
  })

  it("leaves an altered quote in place, so its number still fails", () => {
    expect(withoutDirectionQuote("Your aim to “halve operational emissions by 2035” is clear.", QUOTES, directionAllowance())).toBeNull()
    // R4: a word outside the span that is not a frame word blocks the strip, so the altered number stays.
    expect(withoutDirectionQuote("Your aim to “halve operational emissions” is 2035.", QUOTES, directionAllowance())).toBeNull()
  })

  it("leaves an unquoted span in place", () => {
    expect(withoutDirectionQuote("Your 2030 agenda sets a clear test.", QUOTES, directionAllowance())).toBeNull()
  })

  it("refuses a span shorter than three words", () => {
    expect(withoutDirectionQuote("Your aim to “by 2030” sets a test.", QUOTES, directionAllowance())).toBeNull()
  })

  it("refuses a sentence that says nothing about the employer", () => {
    expect(withoutDirectionQuote("The plan to “halve operational emissions by 2030” is clear.", QUOTES, directionAllowance())).toBeNull()
  })

  it.each([
    ["I", "Your aim to “halve operational emissions by 2030” is one I helped deliver."],
    ["we", "Your aim to “halve operational emissions by 2030” is one we helped deliver."],
    ["our", "Your aim to “halve operational emissions by 2030” matches our work."],
    ["I've", "Your aim to “halve operational emissions by 2030” is one I've helped deliver."],
    ["we're", "Your aim to “halve operational emissions by 2030” is one we're helping deliver."],
  ])("refuses a direction sentence with a first-person word (%s)", (_word, text) => {
    expect(withoutDirectionQuote(text, QUOTES, directionAllowance())).toBeNull()
  })

  it("allows one span per letter: a spent allowance strips nothing", () => {
    const allowance = directionAllowance()
    expect(withoutDirectionQuote("Your aim to “halve operational emissions by 2030” is clear.", QUOTES, allowance)).not.toBeNull()
    expect(withoutDirectionQuote("Your plan to “cut water use by 40%” is clear.", QUOTES, allowance)).toBeNull()
  })

  it("strips nothing when the posting has no direction quotes", () => {
    expect(withoutDirectionQuote("Your aim to “halve operational emissions by 2030” sets a test.", [], directionAllowance())).toBeNull()
  })

  it("strips only the first sentence that meets the form", () => {
    const text = "Your aim to “halve operational emissions by 2030” is clear. Your plan to “cut water use by 40%” is clear."
    const stripped = withoutDirectionQuote(text, QUOTES, directionAllowance())
    expect(collapsed(stripped)).toBe("Your aim to is clear. Your plan to “cut water use by 40%” is clear.")
  })
})

describe("EPIC-0012 rule 4: sentences split as the letter repair splits them", () => {
  it("splits on a full stop before a capital", () => {
    expect(sentencesOf("Your aim is clear. I built the models.")).toEqual(["Your aim is clear.", "I built the models."])
  })

  it("does not split after an abbreviation", () => {
    expect(sentencesOf("I built models, e.g. wind farm models. I cut cost.")).toEqual(["I built models, e.g. wind farm models.", "I cut cost."])
  })
})

/** Revision 3, R19: every quoted span in a document line must repeat words the line can point at. */
describe("EPIC-0012 Revision 3, R19: a quotation must come from somewhere", () => {
  it.each([
    ["a whole stored quote", "“halve operational emissions by 2030”"],
    ["a run from the middle of a stored quote", "“water use by 40% across”"],
    ["one token", "“emissions”"],
    ["a phrase from a cited fact", "“mentored 6 junior developers”"],
  ])("a span backed by a source passes (%s)", (_name, span) => {
    expect(unsourcedQuotationIn(`Your plan to ${span} is clear.`, SOURCES)).toBeNull()
  })

  it.each([
    ["words no source holds", "Your plan to “double revenue within the decade” is clear.", "double revenue within the decade"],
    ["a span cut inside a token", "Your plan to “alve operational emissions” is clear.", "alve operational emissions"],
    ["a token inserted in a run", "Your plan to “halve operational emissions by 2035” is clear.", "halve operational emissions by 2035"],
  ])("a span no source backs is returned (%s)", (_name, text, span) => {
    expect(unsourcedQuotationIn(text, SOURCES)).toBe(span)
  })

  it("two quotations in one sentence are checked as one stretch", () => {
    // Revision 5, R23 (C1): the whole stretch from the first mark to the last is one envelope, so two separate
    // quotations fail unless that stretch itself is one run of one source.
    expect(unsourcedQuotationIn("Your aim to “BY 2030” and “not a quote” are clear.", SOURCES)).toBe("BY 2030” and “not a quote")
    expect(unsourcedQuotationIn("You wrote «halve operational emissions by 2030» and „water use by 40%“ there.", SOURCES)).not.toBeNull()
  })

  it.each([
    ["a contraction", "I'm proud of the team's work."],
    ["a possessive plural", "The teams' goals are clear."],
    ["a straight single quote inside a word", "It's the model's own number."],
  ])("%s is not a quotation", (_name, text) => {
    expect(unsourcedQuotationIn(text, SOURCES)).toBeNull()
  })

  it("a single quote at a word boundary is a quotation and is checked", () => {
    expect(unsourcedQuotationIn("Your plan to 'double revenue' is clear.", SOURCES)).toBe("double revenue")
    expect(unsourcedQuotationIn("Your plan to 'halve operational emissions by 2030' is clear.", SOURCES)).toBeNull()
  })

  it("an unbalanced double mark fails closed on its whole sentence", () => {
    expect(unsourcedQuotationIn("Your plan to “halve operational emissions by 2030 is clear.", SOURCES)).toBe(
      "Your plan to “halve operational emissions by 2030 is clear."
    )
  })
})

/**
 * Revision 5, R23: a quotation is found by content, not by pairing marks. Every quote-like mark that could
 * bound a quotation is active; the text between the first and the last is checked as one run of one source,
 * and two layout tests keep anything outside that region from reading as quoted.
 */
describe("EPIC-0012 Revision 5, R23: quotation provenance by content", () => {
  const FAB = "double revenue within the decade"
  const STORED = "halve operational emissions by 2030"

  it.each([
    ["„…” (low-9 opened, right mark closed)", "„", "”"],
    ["”…” (two right marks)", "”", "”"],
    ["“…“ (two left marks)", "“", "“"],
    ["»…« (reversed guillemets)", "»", "«"],
    ["‹…› (single guillemets)", "‹", "›"],
    ["「…」 (corner brackets)", "「", "」"],
    ["『…』 (white corner brackets)", "『", "』"],
    ["﹁…﹂ (presentation forms)", "﹁", "﹂"],
    ["〝…〞 (ditto marks)", "〝", "〞"],
    ["＂…＂ (fullwidth marks)", "＂", "＂"],
    ["’…’ (right single marks)", "’", "’"],
    ["‘…’ (left single marks)", "‘", "’"],
    ["‚…‘ (low single opened, left single closed)", "‚", "‘"],
    ["´…´ (acute accents)", "´", "´"],
    ["′…′ (primes)", "′", "′"],
    ["＇…＇ (fullwidth apostrophes)", "＇", "＇"],
    ["`…` (backticks)", "`", "`"],
  ])("%s is a quotation and its span is checked", (_name, open, close) => {
    expect(unsourcedQuotationIn(`Your plan to ${open}${FAB}${close} is clear.`, SOURCES)).toBe(FAB)
  })

  it.each([
    ["‚…‘", "‚", "‘"],
    ["’…’", "’", "’"],
    ["「…」", "「", "」"],
  ])("a sourced phrase in %s passes", (_name, open, close) => {
    expect(unsourcedQuotationIn(`Your plan to ${open}${STORED}${close} is clear.`, SOURCES)).toBeNull()
  })

  it("an inner possessive or apostrophe never ends the span early", () => {
    expect(unsourcedQuotationIn("Your plan to ‘double the team’s revenue within the decade’ is clear.", SOURCES)).toBe(
      "double the team’s revenue within the decade"
    )
    expect(unsourcedQuotationIn("Your plan to ‘double the teams’ revenue within the decade’ is clear.", SOURCES)).toBe(
      "double the teams’ revenue within the decade"
    )
  })

  it("an opener after a dash or a colon opens a span", () => {
    expect(unsourcedQuotationIn(`Your plan–‘${FAB}’–is clear.`, SOURCES)).toBe(FAB)
    expect(unsourcedQuotationIn(`Your plan:'${FAB}' is clear.`, SOURCES)).toBe(FAB)
  })

  it("a single opener with no closer fails closed on its whole sentence", () => {
    expect(unsourcedQuotationIn("Your plan to 'double revenue is clear.", SOURCES)).toBe("Your plan to 'double revenue is clear.")
  })

  it("a mark inside a word opens a span when something closes it", () => {
    expect(unsourcedQuotationIn("Your plan'double revenue' is clear.", SOURCES)).toBe("double revenue")
  })

  it.each([
    ["a decade before a plural s", "In the '90s I built models."],
    ["an elision", "'Twas a pleasure."],
    ["a contraction", "I'm proud of the team's work."],
    ["a plural possessive", "The teams' goals are clear."],
    ["a singular possessive", "I built my team's models."],
    ["a name", "I worked with O'Brien."],
    ["a name ending in a mark", "I met the founder at Dunkin' Donuts."],
    ["a mark inside a name", "I built models in Hawai'i."],
  ])("%s is not a quotation", (_name, text) => {
    expect(unsourcedQuotationIn(text, SOURCES)).toBeNull()
  })

  it("two quotations in one sentence are one envelope, so two separate sources fail closed (C1)", () => {
    expect(unsourcedQuotationIn("the 'A' and 'B' awards", ["the A award", "the B award"])).not.toBeNull()
    // The companion: one source holding the whole stretch from the first mark to the last is still one run.
    expect(unsourcedQuotationIn("the 'A award' and more", ["the A award and more"])).toBeNull()
  })
})

/**
 * Revision 5, R23: the pins from the design. N1 to N15 are new adversarial readings; L1 to L8, N16 and the
 * name-mark row must pass; the fact-self rows pin S0; C1 to C6 are the accepted costs; (i) and (ii) are the
 * stated residuals. Sources are the stored quotes plus the WIND fact, or the named fact.
 */
describe("EPIC-0012 Revision 5, R23: adversarial and must-pass pins", () => {
  const FAB = "double revenue within the decade"
  const WIND = "Built wind farm financial models for offshore projects, forecasting revenue and cost"
  const AWARD = 'Won the "analyst of the year" award for the forecasting models'
  const TEAMS = "Built the teams' shared forecasting models"
  const PIN_SOURCES = [...QUOTES, WIND]

  it.each([
    ["N1 triple nesting", `Your plan to “‘«${FAB}»’” is clear.`, PIN_SOURCES],
    ["N2 a sourced shell in curly singles", `I won the ‘analyst of the year ‘${FAB}’ award’ too.`, [AWARD]],
    ["N3 a closer before an opener, empty envelope", `Your plan to ${FAB}” “is clear.`, PIN_SOURCES],
    ["N4 a sourced envelope outside the region", `Your aim” is “${FAB}.`, PIN_SOURCES],
    ["N5 glued on both sides, sourced envelope", `Your plan”to“${FAB}.`, PIN_SOURCES],
    ["N6 an elision opener and a possessive closer", `Your plan to 'Twas ${FAB}s' is clear.`, PIN_SOURCES],
    ["N7 a name mark as the opener", `Your plan to O’${FAB}s’ is clear.`, PIN_SOURCES],
    ["N8 an n-unit as the opener", `Your plan to 'n' ${FAB}' is clear.`, PIN_SOURCES],
    ["N9 Ps/Pe brackets in no list", `Your plan to ❮${FAB}❯ and ⟨more⟩ is clear.`, PIN_SOURCES],
    ["N10 a rare Pi/Pf pair", `Your plan to ⸌${FAB}⸍ is clear.`, PIN_SOURCES],
    ["N11 saltillo look-alikes", `Your plan to ꞌ${FAB}ꞌ is clear.`, PIN_SOURCES],
    ["N12 a sourced quotation, then an unclosed one", `Your plan to “halve operational emissions by 2030” “${FAB}.`, PIN_SOURCES],
    ["N13 in-word marks", `Your plan to Hawai'${FAB}'i is clear.`, PIN_SOURCES],
    ["N14 gershayim", `Your plan to ״${FAB}״ is clear.`, PIN_SOURCES],
    ["N15 chopped single-token quotations in mixed marks", "Your plan to “double”‘revenue’ is clear.", PIN_SOURCES],
  ])("%s fails closed", (_name, text, sources) => {
    expect(unsourcedQuotationIn(text, sources)).not.toBeNull()
  })

  it.each([
    ["L1 a sourced quotation holding a plural possessive", `I built “the teams' shared forecasting models”.`, [TEAMS]],
    ["L2 a contraction after a sourced quotation", `I won the “analyst of the year” award and I'm proud of it.`, [AWARD]],
    ["L3 a trailing possessive before a sourced quotation", `The teams' “analyst of the year” award went to me.`, [AWARD]],
    ["L4 an elision after a sourced quotation", `I won the “analyst of the year” award in the ’90s.`, [AWARD]],
    ["L5 a contraction before a sourced quotation", `My manager's “analyst of the year” nomination.`, [AWARD]],
    ["L6 an in-word mark in a name", "I built models in Hawaiʻi.", []],
    ["L7 ordinary brackets around a sourced quotation", `Built models (offshore) for “analyst of the year” award`, [AWARD]],
    ["L8 two sourced quotations whose stretch is one run", `Won the “analyst of the year” award for the “forecasting models”`, [AWARD]],
    ["N16 the fact's own words with the marks moved", `Won the analyst “of the year award for” the forecasting models`, [AWARD]],
    ["S4's name-mark exemption", `Together, O'Brien and I won the 'A' award.`, ["O'Brien and I won the 'A' award"]],
  ])("%s passes", (_name, text, sources) => {
    expect(unsourcedQuotationIn(text, sources)).toBeNull()
  })

  it.each([
    "Built the teams' shared forecasting models",
    AWARD,
    "Built models in Hawai'i and the teams' dashboards",
    "Led O'Brien's team in the '90s on the teams' models",
    "Won the 'A' and 'B' awards",
    "Called it “ world class ” in review",
    "Shipped ““v2”” to 3 clients",
    "Named ‘rock 'n' roll analyst’ by peers",
  ])("a cited fact's own wording passes whatever its marks: %s", (wording) => {
    expect(unsourcedQuotationIn(wording, [`${wording}. Analyst, Acme, 2020–2023`])).toBeNull()
  })

  it.each([
    ["C1 two separate quotations", "the 'A' and 'B' awards", ["the A award", "the B award"]],
    ["C2 an elision before a quotation", "In the '90s I won the “analyst of the year” award", [AWARD]],
    ["C3 a possessive after a quotation", "I won the “analyst of the year” award for the teams' models", [AWARD]],
    ["C4 a name mark before a trailing mark", "I worked with O'Brien on the teams' models", PIN_SOURCES],
    ["C5 padded marks", "I won the “ analyst of the year ” award.", [AWARD]],
    ["C6 a name mark before a quotation", "I worked with O'Brien on the “analyst of the year” award", [AWARD]],
  ])("%s fails closed (accepted cost)", (_name, text, sources) => {
    expect(unsourcedQuotationIn(text, sources)).not.toBeNull()
  })

  it("OBSERVATION (R23 residual i): a contraction mark never bounds a quotation", () => {
    expect(unsourcedQuotationIn("Your plan's double revenue within the decade's goal is clear.", PIN_SOURCES)).toBeNull()
  })

  it.each([
    ["asterisks", `Your plan to *${FAB}* is clear.`],
    ["pipes", `Your plan to |${FAB}| is clear.`],
    ["tildes", `Your plan to ~${FAB}~ is clear.`],
  ])("OBSERVATION (R23 residual ii): %s are not quote-like, so they make no quotation", (_name, text) => {
    expect(unsourcedQuotationIn(text, PIN_SOURCES)).toBeNull()
  })
})

/**
 * Revision 5, R23 step 1: a mark is recognised by Unicode category, not a fixed list. Ordinary brackets, in
 * every width, stay plain text whatever their width or presentation form.
 */
describe("EPIC-0012 Revision 5, R23: which characters can hold a quotation", () => {
  it.each([
    // QA5-B3: marks outside R22's closed list
    ["｢"], ["｣"], ["❝"], ["❞"], ["❛"], ["❜"], ["〈"], ["〉"], ["《"], ["》"], ["ˮ"], ["〃"], ["⹂"],
    // R22 paired marks
    ['"'], ["“"], ["”"], ["„"], ["‟"], ["«"], ["»"], ["‹"], ["›"], ["「"], ["」"], ["『"], ["』"],
    ["﹁"], ["﹂"], ["﹃"], ["﹄"], ["〝"], ["〞"], ["〟"], ["＂"], ["″"],
    // R22 single marks
    ["'"], ["‘"], ["’"], ["‚"], ["‛"], ["´"], ["′"], ["＇"], ["ʼ"], ["ʻ"], ["`"],
    // tick look-alikes outside the named marks
    ["˝"], ["‴"], ["‵"], ["‶"], ["‷"], ["⁗"], ["｀"], ["ʹ"], ["ʺ"], ["ʽ"], ["ʾ"], ["ʿ"], ["ˈ"], ["ˊ"], ["ˋ"],
    ["❟"], ["❠"], ["🙶"], ["🙷"], ["🙸"], ["׳"], ["״"], ["Ꞌ"], ["ꞌ"],
  ])("%s is quote-like", (char) => {
    expect(isQuoteLike(char)).toBe(true)
  })

  it.each([
    ["("], [")"], ["["], ["]"], ["{"], ["}"],
    ["（"], ["）"], ["［"], ["］"], ["｛"], ["｝"], ["﹙"], ["﹚"], ["⁽"], ["⁾"], ["₍"], ["₎"],
    ["-"], ["–"], ["—"], [","], ["."], [";"], [":"], ["!"], ["?"], ["%"], ["&"], ["/"], ["*"], ["|"], ["~"],
  ])("%s is not quote-like", (char) => {
    expect(isQuoteLike(char)).toBe(false)
  })
})

/** Revision 3, R20: a completion word is any form of the claim, matched by `stem()` plus "hitting". */
describe("EPIC-0012 Revision 3, R20: completion words by stem", () => {
  it.each([
    ["met"], ["meet"], ["meets"], ["achieved"], ["achieve"], ["achieves"], ["achieving"], ["reached"], ["reach"],
    ["reaches"], ["reaching"], ["delivered"], ["deliver"], ["delivers"], ["delivering"], ["hit"], ["hits"],
    ["hitting"], ["done"], ["completed"], ["completes"], ["accomplishing"], ["accomplished"], ["fulfilled"],
    ["fulfils"], ["fulfilling"], ["realised"], ["realized"], ["exceeded"], ["exceeding"], ["surpassed"],
    ["surpasses"], ["surpassing"],
  ])("'%s' is a completion word", (word) => {
    expect(completionWordIn(`My wind farm financial models ${word} it.`)).not.toBeNull()
    expect(completionWordIn(word.toUpperCase())).not.toBeNull()
  })

  // The design keeps nouns with the judge: no noun list, so "completion" and "delivery" are not hard fails.
  it.each([["achievement"], ["delivery"], ["completion"], ["advances"], ["contributed"], ["aiming"], ["support"], ["helped"]])(
    "'%s' is not a completion word",
    (word) => {
      expect(completionWordIn(`My wind farm financial models ${word} it.`)).toBeNull()
    }
  )
})
