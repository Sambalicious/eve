import { describe, expect, it } from "vitest"

import { preFilter } from "./pre-filters.js"

const skipped = { pass: false, reason: "not_software_role" }
const passes = { pass: true }

describe("pre-filter for non-software engineer titles (pre-filter-titles.feature)", () => {
  it.each([
    "Sales Engineer", "Senior Sales Engineer, EMEA", "Sales Engineering Manager", "Pre-Sales Engineer", "Presales Engineer",
    "Support Engineer", "Technical Support Engineer", "Customer Support Engineer", "Customer Success Engineer", "Customer Engineer",
    "Solutions Engineer", "Solution Engineer", "Field Engineer", "Field Applications Engineer", "HR Business Partner, Engineering",
    "Head of HR", "HR",
  ])("PRE-01 (8S.4): %s is skipped", (title) => {
    expect(preFilter({ title })).toEqual(skipped)
  })

  it.each([
    "Software Engineer, HR Tech", "Software Engineer, Sales Platform", "Frontend Engineer, Customer Support Tools", "Salesforce Developer",
    "Forward Deployed Engineer", "Implementation Engineer", "Solutions Architect", "Senior Frontend Engineer",
  ])("PRE-01 (8S.4): %s passes", (title) => {
    expect(preFilter({ title })).toEqual(passes)
  })

  it.each([
    "Pre Sales Engineer", "Support Engineering Lead", "Solutions Engineering Manager", "Field Application Engineer", "SALES ENGINEER",
    "Sales Engineer (Remote, Lagos)", "Senior Support Engineer \u2013 APAC", "Ingénieur Sales Engineer", "Pre\u2010Sales Engineer",
    "Customer   Success   Engineer",
  ])("PRE-02 (8S.1): %s is skipped after folding", (title) => {
    expect(preFilter({ title })).toEqual(skipped)
  })

  it.each([
    ["Head of HR, Engineering", skipped],
    ["HR Engineering Partner", skipped],
    ["Engineering HR Lead", skipped],
    ["Human Resources Engineering Manager", skipped],
    ["HR Systems Developer", passes],
    ["Human Resources Software Engineer", passes],
    ["Senior Engineer (HR)", passes],
    ["HR, Web Platform", skipped],
    ["Chrome Web Architect", passes],
    ["Three.js Web Specialist", passes],
  ] as const)("PRE-03 (8S.2): %s", (title, result) => {
    expect(preFilter({ title })).toEqual(result)
  })

  it.each([
    ["Senior Product Designer", skipped],
    ["Account Executive", skipped],
    ["Technical Recruiter", skipped],
    ["Marketing Manager", skipped],
    ["Registered Nurse", skipped],
    ["Office Manager", skipped],
    ["Backend Developer", passes],
    ["DevOps Engineer", passes],
    ["Site Reliability Engineer", passes],
    ["Staff Software Architect", passes],
    [null, passes],
    ["", passes],
    ["   ", passes],
  ] as const)("PRE-04 (8S.3): %j is unchanged", (title, result) => {
    expect(preFilter({ title })).toEqual(result)
  })
})
