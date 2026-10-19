import { screen, within } from "@testing-library/react"
import { http } from "msw"
import { describe, expect, it } from "vitest"

import { apiErrorResponse, server } from "@/shared/testing"
import { EMPLOYER_LIST_APPROVE_PATH } from "@job-assistant/contracts"
import { confirmDialog, findDialog, findToast } from "./career-setup-helpers"
import { openDiscovery } from "./discovery-helpers"

function boardRow(name: string) {
  return screen.getByRole("listitem", { name })
}

describe("Job Sources: employer list (F1 step 7a)", () => {
  it("before approval: C-SRC-6, C-SRC-5, the companies with board URLs as text, the crypto flag, and the count", async () => {
    const { user, currentPath } = openDiscovery("/dashboard")

    await user.click(await screen.findByRole("link", { name: "Job Sources" }))
    expect(currentPath()).toBe("/sources")
    expect(await screen.findByRole("heading", { level: 1, name: "Job Sources" })).toBeVisible()
    const card = await screen.findByRole("region", { name: "Employer list" })
    expect(
      within(card).getByText("Not approved yet. The daily 08:00 WAT discovery stays off until you approve this list. Pasted links still work.")
    ).toBeVisible()
    expect(within(card).getByText(/^Companies on Greenhouse, Lever or Ashby that hire senior frontend/)).toBeVisible()
    expect(within(card).getByText("3 companies")).toBeVisible()
    const rows = within(card).getAllByRole("row").slice(1)
    expect(rows.map((r) => r.textContent)).toEqual([
      expect.stringContaining("RailwayAshbyhttps://api.ashbyhq.com/posting-api/job-board/railway"),
      expect.stringContaining("Phantom"),
      expect.stringContaining("GitLabGreenhouse"),
    ])
    expect(within(rows[1]).getByText("Crypto")).toBeVisible()
    expect(within(rows[1]).getByText("Crypto wallet. Decide at approval.")).toBeVisible()
    expect(within(card).queryByRole("link")).not.toBeInTheDocument()
  })

  it("approves after C-CONFIRM-20: toast C-SRC-9, status C-SRC-7, button gone", async () => {
    const { user, api } = openDiscovery("/sources")

    await user.click(await screen.findByRole("button", { name: "Approve employer list" }))
    const dialog = await findDialog("Approve this employer list?")
    expect(dialog).toHaveTextContent(
      "The assistant will check these 3 companies' job boards every day at 08:00 WAT and apply to eligible, strong-Match roles under your rules."
    )
    await expect.poll(() => document.activeElement).toBe(within(dialog).getByRole("button", { name: "Cancel" }))
    await confirmDialog(user, "Approve this employer list?", "Approve list")

    expect(await findToast("Employer list approved. Discovery starts at 08:00 WAT.")).toBeInTheDocument()
    expect(
      await screen.findByText("Approved on 19 Oct 2026. Discovery checks these 3 companies every day at 08:00 WAT.")
    ).toBeVisible()
    expect(screen.queryByRole("button", { name: "Approve employer list" })).not.toBeInTheDocument()
    expect(api.requests).toEqual([{ method: "POST", path: "/v1/job-sources/employer-list/approve", body: null }])
  })

  it("Cancel sends nothing", async () => {
    const { user, api } = openDiscovery("/sources")

    await user.click(await screen.findByRole("button", { name: "Approve employer list" }))
    await confirmDialog(user, "Approve this employer list?", "Cancel")

    expect(screen.getByRole("button", { name: "Approve employer list" })).toBeVisible()
    expect(api.requests).toEqual([])
  })

  it("a failed approval toasts C-ERR-2 and keeps the dialog open", async () => {
    const { user } = openDiscovery("/sources")
    server.use(http.post(EMPLOYER_LIST_APPROVE_PATH, () => apiErrorResponse("internal_error")))

    await user.click(await screen.findByRole("button", { name: "Approve employer list" }))
    await confirmDialog(user, "Approve this employer list?", "Approve list")

    expect(await findToast("Couldn't approve the employer list. Nothing changed. Try again.")).toBeInTheDocument()
    expect(await findDialog("Approve this employer list?")).toBeVisible()
  })
})

describe("Job Sources: remote-job boards (AC 1.7, 1.9)", () => {
  it("lists the boards in the fixed order with C-SRC-2 / C-SRC-4, and Remotive locked with its reason", async () => {
    openDiscovery("/sources")

    const region = await screen.findByRole("region", { name: "Remote-job boards" })
    expect(within(region).getAllByRole("listitem").map((li) => li.getAttribute("aria-label"))).toEqual([
      "Himalayas",
      "Remote OK",
      "Remotive",
      "We Work Remotely",
    ])
    expect(boardRow("Himalayas")).toHaveTextContent("Verified 19 Oct 2026: Terms clauses 30A and 113 allow API use with credit.")
    expect(boardRow("We Work Remotely")).toHaveTextContent("Not verified")
    expect(boardRow("Remotive")).toHaveTextContent("Remotive's terms (section 8) require written permission")
    expect(within(boardRow("Remotive")).queryByRole("switch")).not.toBeInTheDocument()
    expect(within(boardRow("Remotive")).queryByRole("button", { name: /Mark verified/ })).not.toBeInTheDocument()
  })

  it("enables a verified board", async () => {
    const { user, api } = openDiscovery("/sources")

    const toggle = within(await screen.findByRole("listitem", { name: "Himalayas" })).getByRole("switch")
    expect(toggle).not.toBeChecked()
    await user.click(toggle)

    await expect.poll(() => within(boardRow("Himalayas")).getByRole("switch")).toBeChecked()
    expect(api.state.sources.remoteBoards[0].enabled).toBe(true)
  })

  it("an unverified board stays disabled and shows C-SRC-3, sending nothing", async () => {
    const { user, api } = openDiscovery("/sources")

    const toggle = within(await screen.findByRole("listitem", { name: "We Work Remotely" })).getByRole("switch")
    expect(toggle).toHaveAttribute("aria-disabled", "true")
    await user.click(toggle)

    expect(within(boardRow("We Work Remotely")).getByRole("alert")).toHaveTextContent(
      "Verify this Job Source for permitted use before enabling it."
    )
    expect(within(boardRow("We Work Remotely")).getByRole("switch")).not.toBeChecked()
    expect(api.requests).toEqual([])
  })

  it("Mark verified requires both fields, then records the date and basis", async () => {
    const { user, api } = openDiscovery("/sources")

    await user.click(within(await screen.findByRole("listitem", { name: "We Work Remotely" })).getByRole("button", { name: /Mark verified/ }))
    const dialog = await screen.findByRole("dialog", { name: "Mark verified: We Work Remotely" })
    const date = within(dialog).getByLabelText(/Verification date/)
    await user.clear(date)
    await user.click(within(dialog).getByRole("button", { name: "Mark verified" }))
    expect(within(dialog).getByText("Enter the verification date.")).toBeVisible()
    expect(within(dialog).getByText("Enter the basis for permitted use.")).toBeVisible()
    expect(date).toHaveFocus()

    await user.type(date, "2026-10-17")
    await user.type(within(dialog).getByLabelText(/Basis for permitted use/), "Terms of service section 4 permits automated access")
    await user.click(within(dialog).getByRole("button", { name: "Mark verified" }))

    expect(
      await screen.findByText("Verified 17 Oct 2026: Terms of service section 4 permits automated access")
    ).toBeVisible()
    expect(api.requests).toEqual([
      {
        method: "PUT",
        path: "/v1/job-sources/remote-boards/weworkremotely/verification",
        body: { verifiedOn: "2026-10-17", basis: "Terms of service section 4 permits automated access" },
      },
    ])
  })

  it("the backend's job_source_not_verified refusal also shows C-SRC-3", async () => {
    const { user } = openDiscovery("/sources")
    server.use(http.put("/v1/job-sources/remote-boards/:key/enabled", () => apiErrorResponse("job_source_not_verified")))

    await user.click(within(await screen.findByRole("listitem", { name: "Remote OK" })).getByRole("switch"))

    expect(await within(boardRow("Remote OK")).findByRole("alert")).toHaveTextContent(
      "Verify this Job Source for permitted use before enabling it."
    )
  })
})
