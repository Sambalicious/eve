import { screen, within } from "@testing-library/react"
import { http } from "msw"
import { SUBMISSIONS_PATH } from "@eve/contracts"
import { describe, expect, it } from "vitest"

import { apiErrorResponse, blocked, inviteeMe, operatorMe, server, submission } from "@/shared/testing"
import { entryOf, openEve } from "./epic-0011-helpers"

// Repair wave 2: QA gate NAV:89, ADV:141 and owner decision 2 (no automation words with Advanced off).
describe("Repair wave 2 (test-plan.r1)", () => {
  it("NAV:89 the account menu has Data and privacy, linking to /privacy", async () => {
    const { user } = openEve("/dashboard", { me: inviteeMe() })
    await screen.findByRole("heading", { name: "Home" })
    await user.click(await screen.findByRole("button", { name: /Ada Okafor/ }))
    expect(await screen.findByRole("menuitem", { name: "Data and privacy" })).toHaveAttribute("href", "/privacy")
  })

  it("ADV:141 a non-Operator opening /blocked gets a plain note, not 'Couldn't load this page', and no retry", async () => {
    openEve("/blocked", { me: inviteeMe({ advancedEnabled: true }) })
    server.use(http.get(SUBMISSIONS_PATH, () => apiErrorResponse("feature_not_yet_available")))
    expect(await screen.findByText("Automatic applying isn't available on your account yet.")).toBeVisible()
    expect(screen.queryByText(/Couldn't load this page/)).not.toBeInTheDocument()
    expect(screen.queryByRole("button", { name: "Try again" })).not.toBeInTheDocument()
  })

  it("Decision 2: with Advanced off the detail badge says Needs you, not Blocked Application", async () => {
    const e = entryOf(blocked("captcha", "x"))
    openEve(`/applications/${e.app.id}`, { me: inviteeMe(), entries: [e] })
    await screen.findByRole("heading", { name: "Evidence" })
    expect(screen.getAllByText("Needs you").length).toBeGreaterThan(0)
    expect(screen.queryByText("Blocked Application")).not.toBeInTheDocument()
  })

  it("Decision 2: with Advanced on the old word stays", async () => {
    const e = entryOf(blocked("captcha", "x"))
    openEve(`/applications/${e.app.id}`, { me: operatorMe(), entries: [e] })
    await screen.findByRole("heading", { name: "Evidence" })
    expect(screen.getAllByText("Blocked Application").length).toBeGreaterThan(0)
  })

  it("Decision 2: with Advanced off a confirmed submission reads Applied", async () => {
    const e = entryOf(submission({ state: "confirmed", kind: "automatic" }))
    openEve(`/applications/${e.app.id}`, { me: inviteeMe(), entries: [e] })
    expect((await screen.findAllByText("Applied")).length).toBeGreaterThan(0)
    expect(screen.queryByText("Confirmed Submission")).not.toBeInTheDocument()
  })
})
