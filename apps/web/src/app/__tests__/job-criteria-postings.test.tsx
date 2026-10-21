import { screen, waitFor, within } from "@testing-library/react"
import { describe, expect, it } from "vitest"

import { rankedPosting, strongMatch } from "@/shared/testing"
import { criteriaSection, openWithCriteria } from "./job-criteria-helpers"

const NOT_CHECKED = "Technologies not checked"
const EMPTY_TITLE = "No postings meet your job criteria."
const TECH_LINE = "Skipped: doesn't mention your frameworks or technologies."

const withMatch = (covered: number, total: number, thresholdPercent: number, verdict: "strong" | "weak" = "weak") => ({
  ...strongMatch(),
  verdict,
  weakReason: verdict === "weak" ? ("coverage_below_threshold" as const) : null,
  coveredCount: covered,
  totalCount: total,
  thresholdPercent,
})

const skipped = (title: string, company: string, skipReason: "weak_core_match" | "technology_mismatch", covered = 6, total = 10, threshold = 70) =>
  rankedPosting({
    title,
    company,
    status: "skipped",
    rank: null,
    skipReason,
    match: withMatch(covered, total, threshold, skipReason === "technology_mismatch" ? "strong" : "weak"),
  })

async function table() {
  return screen.findByRole("region", { name: "Job Postings, scrolls horizontally" })
}

/** The desktop table row and the mobile card that name this posting. */
function rowsFor(name: string) {
  return screen.getAllByRole("link", { name }).map((link) => link.closest("tr, li") as HTMLElement)
}

describe("Postings page under Job criteria (postings-page.feature)", () => {
  // r7 (decision D1, prd.r3 AC 6.1): slice 8's "Search job titles" field and "Role family" menu stay; no Job criteria control appears.
  it("@ac-6.1 @ac-7.3 keeps exactly the tabs Ranked, Skipped and excluded, All, with no Job criteria controls", async () => {
    const { user } = openWithCriteria("/postings", { criteria: { minCoreMatchPercent: 80, frameworks: ["React"] } })
    const tabs = await screen.findAllByRole("tab")
    expect(tabs.map((t) => t.textContent)).toEqual(["Ranked", "Skipped and excluded", "All"])
    for (const name of ["Ranked", "Skipped and excluded", "All"]) {
      await user.click(screen.getByRole("tab", { name }))
      expect(screen.queryByRole("slider")).not.toBeInTheDocument()
      expect(screen.queryByRole("spinbutton")).not.toBeInTheDocument()
      expect(screen.queryByLabelText(/minimum core match|threshold|frameworks|technologies/i)).not.toBeInTheDocument()
      expect(screen.getAllByRole("searchbox").map((box) => box.getAttribute("id"))).toEqual(["postings-title-search"])
      expect(screen.getByRole("button", { name: /^Role family/ })).toBeInTheDocument()
    }
  })

  it("@ac-6.2 each tab lists the postings with the matching status", async () => {
    const { user } = openWithCriteria("/postings", {
      discovery: {
        postings: [
          rankedPosting({ title: "Frontend Tech Lead", company: "Globex" }),
          skipped("Frontend Engineer", "Initech", "weak_core_match"),
          skipped("Backend Engineer", "Umbrella", "technology_mismatch", 8),
          rankedPosting({ title: "Mobile Engineer", company: "Hooli", status: "skipped", rank: null, skipReason: "uncovered_mandatory_prerequisite", skipDetail: "Kotlin" }),
          rankedPosting({ title: "Data Engineer", company: "Pied Piper", status: "excluded", rank: null, skipReason: "violated_rule", skipDetail: "location" }),
        ],
      },
    })
    const names = async () => within(await table()).getAllByRole("link", { name: / at / }).map((a) => a.textContent)
    await waitFor(async () => expect(await names()).toEqual(["Frontend Tech Lead at Globex"]))
    await user.click(screen.getByRole("tab", { name: "Skipped and excluded" }))
    await waitFor(async () =>
      expect(await names()).toEqual(["Frontend Engineer at Initech", "Backend Engineer at Umbrella", "Mobile Engineer at Hooli", "Data Engineer at Pied Piper"])
    )
    await user.click(screen.getByRole("tab", { name: "All" }))
    await waitFor(async () => expect(await names()).toHaveLength(5))
  })

  it.each([
    ["Frontend Engineer", "Initech", "weak_core_match", 6, 10, 70, "Skipped: core Match 60% is below your 70%."],
    ["Backend Engineer", "Umbrella", "technology_mismatch", 8, 10, 70, TECH_LINE],
    ["Frontend Tech Lead", "Globex", "weak_core_match", 8, 10, 90, "Skipped: core Match 80% is below your 90%."],
  ] as const)("@ac-6.2 @ac-2.6 @ac-5.2 %s at %s skipped as %s shows its reason line", async (title, company, reason, covered, total, threshold, line) => {
    openWithCriteria("/postings?tab=skipped", { discovery: { postings: [skipped(title, company, reason, covered, total, threshold)] } })
    const region = await table()
    const row = within(region).getByRole("link", { name: `${title} at ${company}` }).closest("tr")!
    expect(within(row).getByText(line)).toBeVisible()
    expect(within(row).getByText("Skipped")).toBeVisible()
  })

  it("@ac-6.2 lists both weak-Match skips with their reason lines while Ranked is empty", async () => {
    openWithCriteria("/postings?tab=skipped", {
      criteria: { minCoreMatchPercent: 100 },
      discovery: {
        criteriaEmptyState: true,
        postings: [skipped("Frontend Engineer", "Initech", "weak_core_match", 9, 10, 100), skipped("Platform Engineer", "Hooli", "weak_core_match", 7, 10, 100)],
      },
    })
    const region = await table()
    expect(within(region).getByText("Skipped: core Match 90% is below your 100%.")).toBeVisible()
    expect(within(region).getByText("Skipped: core Match 70% is below your 100%.")).toBeVisible()
    expect(screen.queryByText(EMPTY_TITLE)).not.toBeInTheDocument()
  })

  it("@ac-6.4 @ac-4.5 a ranked posting with no technology data shows Technologies not checked on its row (table and card)", async () => {
    openWithCriteria("/postings", {
      criteria: { frameworks: ["React"] },
      discovery: { postings: [rankedPosting({ title: "Frontend Tech Lead", company: "Globex", technologiesNotChecked: true, match: withMatch(8, 10, 70, "strong") })] },
    })
    await table()
    const rows = rowsFor("Frontend Tech Lead at Globex")
    expect(rows).toHaveLength(2)
    for (const row of rows) expect(within(row).getByText(NOT_CHECKED)).toBeInTheDocument()
  })

  it("@ac-3.6 the not-checked label is absent when the API says the criterion is off", async () => {
    openWithCriteria("/postings", {
      discovery: { postings: [rankedPosting({ title: "Frontend Tech Lead", company: "Globex", technologiesNotChecked: false, technologies: null })] },
    })
    await table()
    expect(screen.queryByText(NOT_CHECKED)).not.toBeInTheDocument()
  })

  it("shows the label on ranked rows only, not on skipped rows (design-spec decision on Open question 5)", async () => {
    openWithCriteria("/postings?tab=skipped", {
      discovery: { postings: [{ ...skipped("Frontend Engineer", "Initech", "weak_core_match"), technologiesNotChecked: true }] },
    })
    await table()
    expect(screen.queryByText(NOT_CHECKED)).not.toBeInTheDocument()
  })

  it("@ac-6.3 Ranked names the Job criteria when they caused the empty list, and the link opens the section", async () => {
    const { user, currentPath } = openWithCriteria("/postings", {
      criteria: { minCoreMatchPercent: 90 },
      discovery: { criteriaEmptyState: true, postings: [skipped("Frontend Engineer", "Initech", "weak_core_match", 6, 10, 90)] },
    })
    const title = await screen.findByRole("heading", { level: 2, name: EMPTY_TITLE })
    expect(title).toBeVisible()
    expect(screen.getByText("Skipped ones are on the Skipped and excluded tab, each with its reason. Nothing was deleted.")).toBeVisible()
    const link = screen.getByRole("link", { name: "Change job criteria" })
    expect(link).toHaveAttribute("href", "/settings#job-criteria")
    expect(screen.queryByText("Nothing eligible right now")).not.toBeInTheDocument()

    await user.click(link)
    expect(currentPath()).toBe("/settings#job-criteria")
    expect(await criteriaSection()).toHaveAttribute("id", "job-criteria")
    expect(document.title).toBe("Settings · Eve")
    // design-spec J5 step 5: focus lands on the section heading.
    await waitFor(() => expect(screen.getByRole("heading", { level: 2, name: "Job criteria" })).toHaveFocus())
  })

  it("@ac-6.3 otherwise Ranked keeps the EPIC-0001 empty state", async () => {
    openWithCriteria("/postings", {
      discovery: { criteriaEmptyState: false, postings: [skipped("Frontend Engineer", "Initech", "weak_core_match")] },
    })
    expect(await screen.findByText("Nothing eligible right now")).toBeVisible()
    expect(screen.queryByText(EMPTY_TITLE)).not.toBeInTheDocument()
  })

  it("@ac-6.3 a new installation with no postings keeps the first-run empty state", async () => {
    openWithCriteria("/postings")
    expect(await screen.findByText("No Job Postings yet")).toBeVisible()
    expect(screen.queryByText(EMPTY_TITLE)).not.toBeInTheDocument()
  })

  it("@ac-6.3 a ranked posting means no empty state, whatever the flag", async () => {
    openWithCriteria("/postings", {
      discovery: { criteriaEmptyState: false, postings: [rankedPosting({ title: "Frontend Tech Lead", company: "Globex" }), skipped("Frontend Engineer", "Initech", "weak_core_match")] },
    })
    expect(await screen.findAllByRole("link", { name: "Frontend Tech Lead at Globex" })).not.toHaveLength(0)
    expect(screen.queryByText(EMPTY_TITLE)).not.toBeInTheDocument()
  })

  it("the criteria empty state shows only on Ranked, not on the other tabs", async () => {
    openWithCriteria("/postings?tab=all", { discovery: { criteriaEmptyState: true, postings: [] } })
    expect(await screen.findByText("No Job Postings yet")).toBeVisible()
    expect(screen.queryByText(EMPTY_TITLE)).not.toBeInTheDocument()
  })
})

describe("Posting detail: Technologies mentioned (technology-extraction.feature, criteria-decision.feature)", () => {
  const technologies = [
    { name: "React", quote: "You will build features in React and TypeScript", inCriteria: true },
    { name: "TypeScript", quote: "You will build features in React and TypeScript", inCriteria: false },
    { name: "AWS", quote: "deployed on AWS with Terraform", inCriteria: false },
  ]

  async function region() {
    return screen.findByRole("region", { name: "Technologies mentioned" })
  }

  it("@ac-4.4 lists each verified technology with its quote, after the Match panel", async () => {
    const posting = rankedPosting({ match: strongMatch(), technologies: technologies.map((t) => ({ ...t, inCriteria: false })) })
    openWithCriteria(`/postings/${posting.id}`, { discovery: { postings: [posting] } })
    const section = await region()
    const rows = within(section).getAllByRole("listitem")
    expect(rows.map((r) => r.querySelector("span")?.textContent)).toEqual(["React", "TypeScript", "AWS"])
    expect(within(rows[2]).getByText("deployed on AWS with Terraform").tagName).toBe("BLOCKQUOTE")
    expect(within(rows[2]).getByText("From the posting:")).toHaveClass("sr-only")
    const match = screen.getByRole("region", { name: "Match" })
    expect(match.compareDocumentPosition(section) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy()
  })

  it("@ac-4.4 marks a technology in the criteria, sorts it first and counts the matches", async () => {
    const posting = rankedPosting({ match: strongMatch(), technologies: [technologies[2], technologies[0]] })
    openWithCriteria(`/postings/${posting.id}`, { criteria: { frameworks: ["React.js"] }, discovery: { postings: [posting] } })
    const section = await region()
    const react = within(section).getByRole("listitem", { name: "React, in your criteria" })
    expect(within(react).getByText("In your criteria")).toBeVisible()
    const rows = within(section).getAllByRole("listitem")
    expect(rows[0]).toBe(react)
    expect(within(rows[1]).queryByText("In your criteria")).not.toBeInTheDocument()
    expect(await within(section).findByText("1 of 2 is in your criteria.")).toBeVisible()
    expect(within(section).getByRole("link", { name: "Change job criteria" })).toHaveAttribute("href", "/settings#job-criteria")
  })

  it("says none of these is in your criteria when the criterion is on and nothing matches", async () => {
    const posting = rankedPosting({ status: "skipped", rank: null, skipReason: "technology_mismatch", match: strongMatch(), technologies: [technologies[2]] })
    openWithCriteria(`/postings/${posting.id}`, { criteria: { frameworks: ["React"] }, discovery: { postings: [posting] } })
    const section = await region()
    expect(await within(section).findByText("None of these is in your criteria.")).toBeVisible()
    expect(screen.getByText(TECH_LINE)).toBeVisible()
  })

  it("@ac-3.6 @ac-4.4 with both lists empty, still lists technologies with no criteria marks or summary", async () => {
    const posting = rankedPosting({
      match: strongMatch(),
      technologies: [
        { name: "React", quote: "Build UIs in React", inCriteria: false },
        { name: "AWS", quote: "hosted on AWS", inCriteria: false },
      ],
    })
    openWithCriteria(`/postings/${posting.id}`, { discovery: { postings: [posting] } })
    const section = await region()
    expect(within(section).getByText("Build UIs in React")).toBeVisible()
    expect(within(section).getByText("hosted on AWS")).toBeVisible()
    expect(screen.queryByText("In your criteria")).not.toBeInTheDocument()
    expect(within(section).queryByText(/in your criteria\.$/)).not.toBeInTheDocument()
  })

  it("@ac-4.5 an empty list is technology data: None found in the posting, and no not-checked label", async () => {
    const posting = rankedPosting({ match: strongMatch(), technologies: [] })
    openWithCriteria(`/postings/${posting.id}`, { criteria: { frameworks: ["React"] }, discovery: { postings: [posting] } })
    const section = await region()
    expect(within(section).getAllByText("None found in the posting.")).toHaveLength(1)
    expect(screen.queryByText(NOT_CHECKED)).not.toBeInTheDocument()
  })

  it("@ac-4.5 a posting evaluated before this epic shows Technologies not checked with its note", async () => {
    const posting = rankedPosting({ match: strongMatch(), technologies: null, technologiesNotChecked: true })
    openWithCriteria(`/postings/${posting.id}`, { criteria: { frameworks: ["React"] }, discovery: { postings: [posting] } })
    const section = await region()
    expect(within(section).getByText(NOT_CHECKED)).toBeVisible()
    expect(
      within(section).getByText("Eve checked this posting before it read technologies, so the technology rule wasn't applied. It gets them on its next check.")
    ).toBeVisible()
  })

  it("@ac-3.6 no technology data with the criterion off: the section and label are absent", async () => {
    const posting = rankedPosting({ match: strongMatch(), technologies: null, technologiesNotChecked: false })
    openWithCriteria(`/postings/${posting.id}`, { discovery: { postings: [posting] } })
    await screen.findByRole("region", { name: "Match" })
    expect(screen.queryByRole("region", { name: "Technologies mentioned" })).not.toBeInTheDocument()
    expect(screen.queryByText(NOT_CHECKED)).not.toBeInTheDocument()
  })

  it("shows 12 rows and Show all {n} over 12, matched rows always within the first 12", async () => {
    const many = Array.from({ length: 15 }, (_, i) => ({ name: `Tool ${i + 1}`, quote: `uses Tool ${i + 1}`, inCriteria: i === 14 }))
    const posting = rankedPosting({ match: strongMatch(), technologies: many })
    const { user } = openWithCriteria(`/postings/${posting.id}`, { criteria: { technologies: ["Tool 15"] }, discovery: { postings: [posting] } })
    const section = await region()
    expect(within(section).getAllByRole("listitem")).toHaveLength(12)
    expect(within(section).getByRole("listitem", { name: "Tool 15, in your criteria" })).toBeVisible()
    const toggle = within(section).getByRole("button", { name: "Show all 15" })
    expect(toggle).toHaveAttribute("aria-expanded", "false")
    await user.click(toggle)
    expect(within(section).getAllByRole("listitem")).toHaveLength(15)
    expect(within(section).getByRole("button", { name: "Show less" })).toHaveAttribute("aria-expanded", "true")
  })

  it("the detail reason alert shows the numbered weak-Match line", async () => {
    const posting = rankedPosting({ status: "skipped", rank: null, skipReason: "weak_core_match", match: withMatch(7, 10, 80), technologies: [] })
    openWithCriteria(`/postings/${posting.id}`, { criteria: { minCoreMatchPercent: 80 }, discovery: { postings: [posting] } })
    expect(await screen.findByText("Skipped: core Match 70% is below your 80%.")).toBeVisible()
  })
})
