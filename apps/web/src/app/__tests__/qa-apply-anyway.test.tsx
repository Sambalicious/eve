import { screen, within } from "@testing-library/react"
import { http } from "msw"
import { describe, expect, it } from "vitest"

import { apiErrorResponse, rankedPosting, server } from "@/shared/testing"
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
    // r-AA (AA-1.1): only an Industry-only exclusion is overridable.
    const base = rankedPosting({ status: "excluded", rank: null, title: null, company: null, skipReason: "violated_rule", skipDetail: "industry" })
    const posting = { ...base, eligibility: { ...base.eligibility!, rules: [{ rule: "industry" as const, result: "violated" as const, quote: null }] } }
    openDocuments(`/postings/${posting.id}`, {}, { discovery: { postings: [posting] } })
    const button = await screen.findByRole("button", { name: "Prepare documents anyway" })
    expect(button).not.toHaveAttribute("aria-label")
  })
})

describe("QA: 'Prepare documents anyway' error handling", () => {
  // r-AA (AA-7.2, AA-4.2): every 409 shows its own panel on the posting, never the generic toast;
  // a 5xx stays in the dialog. Rewritten from the v1.23.0 toast assertions.
  const confirm = async (user: ReturnType<typeof openDocuments>["user"]) => {
    await user.click(await screen.findByRole("button", { name: ACCESSIBLE("Prepare documents anyway") }))
    await user.click(within(await screen.findByRole("alertdialog")).getByRole("button", { name: "Prepare anyway" }))
  }

  it("a 409 application_not_eligible (posting moved to checking meanwhile) shows its message on the posting", async () => {
    const posting = rankedPosting({ status: "skipped", rank: null, skipReason: "weak_core_match" })
    const { user } = openDocuments(`/postings/${posting.id}`, {}, { discovery: { postings: [posting] } })
    server.use(http.post("/v1/applications", () => apiErrorResponse("application_not_eligible")))
    await confirm(user)
    expect(await screen.findByText("This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet.")).toBeVisible()
    expect(screen.queryByText("Couldn't prepare the Application. Nothing changed. Try again.")).not.toBeInTheDocument()
  })

  it("a 409 posting_hidden (hidden after the page loaded) shows the hidden-posting message, not C-ERR-2, and stays on the posting", async () => {
    const posting = rankedPosting({ status: "skipped", rank: null, skipReason: "weak_core_match" })
    const { user, currentPath } = openDocuments(`/postings/${posting.id}`, {}, { discovery: { postings: [posting] } })
    server.use(http.post("/v1/applications", () => apiErrorResponse("posting_hidden")))
    await confirm(user)
    expect(await screen.findByText("This Job Posting is hidden from your board. Eve won't start a new Application or sample from it. Reload the page to see why.")).toBeVisible()
    expect(screen.queryByText("Couldn't prepare the Application. Nothing changed. Try again.")).not.toBeInTheDocument()
    expect(currentPath()).toBe(`/postings/${posting.id}`)
  })

  it("a 500 shows C-ERR-2 in the dialog and Confirm works again", async () => {
    const posting = rankedPosting({ status: "skipped", rank: null, skipReason: "weak_core_match" })
    const { user } = openDocuments(`/postings/${posting.id}`, {}, { discovery: { postings: [posting] } })
    server.use(http.post("/v1/applications", () => apiErrorResponse("internal_error")))
    await confirm(user)
    const dialog = screen.getByRole("alertdialog")
    expect(await within(dialog).findByText("Couldn't prepare the Application. Nothing changed. Try again.")).toBeVisible()
    expect(within(dialog).getByRole("button", { name: "Prepare anyway" })).not.toHaveAttribute("aria-disabled")
  })
})
