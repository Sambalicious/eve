import { describe, expect, it } from "vitest"

import { directionAllowance, sentencesOf, withoutDirectionQuote } from "./company-direction.js"

/**
 * EPIC-0012 rule 4 (design 2d, 2e): a letter sentence may carry one span copied exactly from a stored
 * forward statement, inside quotation marks, in a sentence that says "you" or "your" about the employer
 * and holds no first-person word. Only that span leaves the claim and number checks.
 */
const QUOTES = ["Our aim is to halve operational emissions by 2030", "We will cut water use by 40% across the group"]

/** Whitespace runs are noise in these checks; the words are what matter. */
const collapsed = (text: string | null) => text?.replace(/\s+/g, " ").trim() ?? null

describe("EPIC-0012 rule 4: the quoted direction span", () => {
  it("removes an exactly copied span of three or more words and spends the allowance", () => {
    const allowance = directionAllowance()
    const text = "Your aim to “halve operational emissions by 2030” sets a clear test."
    expect(collapsed(withoutDirectionQuote(text, QUOTES, allowance))).toBe("Your aim to sets a clear test.")
    expect(allowance.used).toBe(true)
  })

  it("accepts straight quotes as well as typographic ones", () => {
    expect(collapsed(withoutDirectionQuote('Your plan to "halve operational emissions by 2030" is clear.', QUOTES, directionAllowance()))).toBe(
      "Your plan to is clear."
    )
  })

  it("takes a span from the middle of a stored quote, copied word for word", () => {
    expect(collapsed(withoutDirectionQuote("You have set “cut water use by 40%” as a target.", QUOTES, directionAllowance()))).toBe(
      "You have set as a target."
    )
  })

  it("leaves an altered quote in place, so its number still fails", () => {
    expect(withoutDirectionQuote("Your aim to “halve operational emissions by 2035” sets a test.", QUOTES, directionAllowance())).toBeNull()
    // A span copied word for word still goes; the altered number outside it stays and fails.
    expect(collapsed(withoutDirectionQuote("Your aim to “halve operational emissions” sets a 2035 test.", QUOTES, directionAllowance()))).toBe(
      "Your aim to sets a 2035 test."
    )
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
    expect(withoutDirectionQuote("Your aim to “halve operational emissions by 2030” sets a test.", QUOTES, allowance)).not.toBeNull()
    expect(withoutDirectionQuote("Your aim to “cut water use by 40%” sets a second test.", QUOTES, allowance)).toBeNull()
  })

  it("strips nothing when the posting has no direction quotes", () => {
    expect(withoutDirectionQuote("Your aim to “halve operational emissions by 2030” sets a test.", [], directionAllowance())).toBeNull()
  })

  it("strips only the first sentence that meets the form", () => {
    const text = "Your aim to “halve operational emissions by 2030” sets a test. Your plan to “cut water use by 40%” is clear."
    const stripped = withoutDirectionQuote(text, QUOTES, directionAllowance())
    expect(collapsed(stripped)).toBe("Your aim to sets a test. Your plan to “cut water use by 40%” is clear.")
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
