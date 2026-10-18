import { describe, expect, it } from "vitest"

import { headingClaimsMissing, factClaimsMissing } from "./claim-check.js"

const BRIGHTWAVE = "Led a team of 4 frontend engineers at Brightwave Ltd, 2021-2024"
const HEADING_QUOTE = "Brightwave Ltd, Senior Frontend Engineer, 2021-2024"

// CR2-02 / SEC-203: backend code decides whether a fact says more than its quote.
describe("factClaimsMissing (Gherkin @r4 rows)", () => {
  it("keeps a rephrasing that adds no claim", () => {
    expect(factClaimsMissing("Led 4 frontend engineers at Brightwave Ltd from 2021 to 2024", BRIGHTWAVE)).toEqual([])
  })

  it.each([
    ["qualification", "Holds a PhD in Computer Science from MIT", "BSc Computer Science, University of Lagos, 2014", ["phd", "mit"]],
    ["number", "Led a team of 12 frontend engineers at Brightwave Ltd", BRIGHTWAVE, ["12"]],
    ["employer", "Led a team of 4 frontend engineers at Kora Payments, 2021-2024", BRIGHTWAVE, ["kora", "payments"]],
    ["dates", "Led a team of 4 frontend engineers at Brightwave Ltd, 2018-2024", BRIGHTWAVE, ["2018"]],
    ["title", "Engineering Manager for 4 frontend engineers at Brightwave Ltd", BRIGHTWAVE, ["manager"]],
  ])("drops an unsupported %s", (_label, fact, quote, missing) => {
    expect(factClaimsMissing(fact, quote)).toEqual(missing)
  })
})

describe("factClaimsMissing normalisation (false-drop guards)", () => {
  it.each([
    ["case and all-caps quotes", "Built the dashboard at Kora Payments", "BUILT THE DASHBOARD AT KORA PAYMENTS"],
    ["typographic dashes", "Brightwave Ltd, 2021–2024", "Brightwave Ltd, 2021-2024"],
    ["diacritics lost in extraction", "Analyst at Société Générale", "Analyst at Societe Generale"],
    ["thousands separators", "Served 1,000,000 users", "served 1000000 users"],
    ["magnitude words", "Managed a budget of USD 2 million", "managed a USD 2M budget"],
    ["percent", "Cut load time by 38%", "cut load time by 38 percent"],
    ["number words", "Led a team of 4 engineers", "led a team of four engineers"],
    ["compound number words", "Mentored 25 engineers", "mentored twenty-five engineers"],
    ["month name vs number", "Joined in January 2021", "joined 01/2021"],
    ["month abbreviation", "Joined in Sept 2021", "joined September 2021"],
    ["Present vs Current", "Staff Engineer, 2021–Present", "Staff Engineer, 2021 - current"],
    ["to date", "Staff Engineer, 2021 to present", "Staff Engineer since 2021 to date"],
    ["title abbreviations", "Senior Engineer at Brightwave Limited", "Sr. Engineer at Brightwave Ltd"],
    ["sentence-initial verbs may rephrase", "Shipped the merchant dashboard in React", "built the merchant dashboard in React"],
    ["tech names with punctuation", "Built APIs in Node.js and C#", "built APIs in Node.js and C#"],
  ])("keeps %s", (_label, fact, quote) => {
    expect(factClaimsMissing(fact, quote)).toEqual([])
  })

  it.each([
    ["a different magnitude", "Managed a budget of USD 2 billion", "managed a USD 2M budget", ["2000000000"]],
    ["an ongoing role the quote ends", "Engineer, 2021–Present", "Engineer, 2021-2024", ["present"]],
    ["a different month", "Joined in March 2021", "joined 01/2021", ["3"]],
    ["an acronym at the start", "AWS certified solutions architect", "certified solutions architect", ["aws"]],
    ["a word-boundary near miss", "Studied in Lagosville", "studied in Lagos", ["lagosville"]],
    ["a decimal", "Raised NPS by 4.5 points", "raised NPS by 4 points", ["4.5"]],
  ])("drops %s", (_label, fact, quote, missing) => {
    expect(factClaimsMissing(fact, quote)).toEqual(missing)
  })
})

describe("headingClaimsMissing", () => {
  it("keeps a heading whose title, employer and dates match its quote", () => {
    expect(headingClaimsMissing({ title: "Senior Frontend Engineer", organization: "Brightwave Ltd", period: "2021–2024" }, HEADING_QUOTE)).toEqual([])
  })

  it.each([
    ["title", { title: "Engineering Manager", organization: "Brightwave Ltd", period: "2021-2024" }, ["engineering", "manager"]],
    ["employer", { title: "Senior Frontend Engineer", organization: "Brightwave Inc", period: "2021-2024" }, ["incorporated"]],
    ["dates", { title: "Senior Frontend Engineer", organization: "Brightwave Ltd", period: "2019-2024" }, ["2019"]],
    ["a first title word (no sentence-start exemption in headings)", { title: "Lead Frontend Engineer", organization: null, period: null }, ["lead"]],
  ])("drops a heading with an unsupported %s", (_label, heading, missing) => {
    expect(headingClaimsMissing(heading, HEADING_QUOTE)).toEqual(missing)
  })

  it("does not require generic section labels to appear in the quote", () => {
    expect(headingClaimsMissing({ title: "Technical Skills", organization: null, period: null }, "Skills: React, TypeScript, Node.js")).toEqual([])
    expect(headingClaimsMissing({ title: "Professional Summary", organization: null, period: null }, "Frontend engineer with 7 years of experience")).toEqual([])
  })

  it("checks an education heading word by word", () => {
    expect(headingClaimsMissing({ title: "BSc Computer Science", organization: "University of Lagos", period: "2017" }, "University of Lagos, BSc Computer Science, 2017")).toEqual([])
    expect(headingClaimsMissing({ title: "MSc Computer Science", organization: "University of Lagos", period: "2017" }, "University of Lagos, BSc Computer Science, 2017")).toEqual(["msc"])
  })
})
