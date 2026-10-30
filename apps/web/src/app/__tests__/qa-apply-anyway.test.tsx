import { screen } from "@testing-library/react"
import { http } from "msw"
import { describe, expect, it } from "vitest"

import { apiErrorResponse, rankedPosting, server } from "@/shared/testing"
import { findToast } from "./career-setup-helpers"
import { openDocuments } from "./documents-helpers"

/**
 * QA gate (apply anyway, PR #55, candidate c24d4f1). QA-authored, mocked
 * component checks with contract-derived MSW handlers (api-contract.md
 * v1.23.0). Not integration evidence. Covers the statuses and errors the PR's
 * own tests leave out.
 */
const ACCESSIBLE = (prefix: string) => `${prefix} for Senior Frontend Engineer at Acme Payments`

describe("QA: 'Prepare documents anyway' visibility per status", () => {
  it("a ranked posting keeps the plain 'Prepare documents' label and no 'anyway' button", async () => {
    const posting = rankedPosting()
    openDocuments(`/postings/${posting.id}`, {}, { discovery: { postings: [posting] } })
    const button = await screen.findByRole("button", { name: ACCESSIBLE("Prepare documents") })
    expect(button).toHaveTextContent(/^Prepare documents$/)
    expect(screen.queryByRole("button", { name: /Prepare documents anyway/ })).not.toBeInTheDocument()
  })

  it.each(["waiting_to_be_checked", "not_checked"] as const)("a %s posting offers no Prepare button", async (status) => {
    const posting = rankedPosting({ status, rank: null, eligibility: null, match: null })
    openDocuments(`/postings/${posting.id}`, {}, { discovery: { postings: [posting] } })
    await screen.findByRole("heading", { level: 1 })
    expect(screen.queryByRole("button", { name: /^Prepare documents/ })).not.toBeInTheDocument()
  })

  it.each([
    ["skipped", "off_target"],
    ["excluded", "older_than_60_days"],
    ["skipped", "undated"],
  ] as const)("a hidden %s posting (%s) offers no Prepare button", async (status, hiddenReason) => {
    const posting = rankedPosting({ status, rank: null, hiddenReason, skipReason: status === "skipped" ? "weak_core_match" : null })
    openDocuments(`/postings/${posting.id}`, {}, { discovery: { postings: [posting] } })
    await screen.findByRole("heading", { level: 1 })
    expect(screen.queryByRole("button", { name: /^Prepare documents/ })).not.toBeInTheDocument()
  })

  it("an excluded posting with no title/company keeps the visible 'anyway' label and no accessible-name override", async () => {
    const posting = rankedPosting({ status: "excluded", rank: null, title: null, company: null })
    openDocuments(`/postings/${posting.id}`, {}, { discovery: { postings: [posting] } })
    const button = await screen.findByRole("button", { name: "Prepare documents anyway" })
    expect(button).not.toHaveAttribute("aria-label")
  })
})

describe("QA: 'Prepare documents anyway' error handling", () => {
  it("a 409 application_not_eligible (posting moved to checking meanwhile) shows the v1.23.0 message", async () => {
    const posting = rankedPosting({ status: "skipped", rank: null, skipReason: "weak_core_match" })
    const { user } = openDocuments(`/postings/${posting.id}`, { rankedPostingIds: [] }, { discovery: { postings: [posting] } })
    await user.click(await screen.findByRole("button", { name: ACCESSIBLE("Prepare documents anyway") }))
    expect(await findToast("This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet.")).toBeInTheDocument()
  })

  it("a 409 posting_hidden (hidden after the page loaded) shows the generic C-ERR-2 toast and stays on the posting", async () => {
    const posting = rankedPosting({ status: "excluded", rank: null })
    const { user, currentPath } = openDocuments(`/postings/${posting.id}`, {}, { discovery: { postings: [posting] } })
    server.use(http.post("/v1/applications", () => apiErrorResponse("posting_hidden")))
    await user.click(await screen.findByRole("button", { name: ACCESSIBLE("Prepare documents anyway") }))
    expect(await findToast("Couldn't prepare the Application. Nothing changed. Try again.")).toBeInTheDocument()
    expect(currentPath()).toBe(`/postings/${posting.id}`)
  })

  it("a 500 shows C-ERR-2 and the button is enabled again", async () => {
    const posting = rankedPosting({ status: "skipped", rank: null, skipReason: "weak_core_match" })
    const { user } = openDocuments(`/postings/${posting.id}`, {}, { discovery: { postings: [posting] } })
    server.use(http.post("/v1/applications", () => apiErrorResponse("internal_error")))
    const button = await screen.findByRole("button", { name: ACCESSIBLE("Prepare documents anyway") })
    await user.click(button)
    expect(await findToast("Couldn't prepare the Application. Nothing changed. Try again.")).toBeInTheDocument()
    expect(await screen.findByRole("button", { name: ACCESSIBLE("Prepare documents anyway") })).toBeEnabled()
  })
})
