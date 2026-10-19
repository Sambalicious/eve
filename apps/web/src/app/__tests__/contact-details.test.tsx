import { screen, within } from "@testing-library/react"
import { http } from "msw"
import { describe, expect, it } from "vitest"

import { apiErrorResponse, server } from "@/shared/testing"
import { CANDIDATE_CONTACT_PATH } from "@job-assistant/contracts"
import { findToast } from "./career-setup-helpers"
import { openDocuments } from "./documents-helpers"

async function card() {
  return screen.findByRole("region", { name: "Contact details" })
}

describe("Settings: contact details (contract v1.5.0)", () => {
  it("shows the saved name and lines with the help text", async () => {
    openDocuments("/settings")

    const region = await card()
    expect(within(region).getByLabelText(/Full name/)).toHaveValue("Ada Okafor")
    expect(within(region).getByLabelText("Contact lines")).toHaveValue("Lagos, Nigeria\nada@example.com")
    expect(within(region).getByText(/never sent to Anthropic\.$/)).toBeVisible()
  })

  it("saves a trimmed name and non-blank lines", async () => {
    const { user, api } = openDocuments("/settings", { contact: { fullName: "", lines: [] } })

    const region = await card()
    expect(within(region).getByLabelText(/Full name/)).toHaveValue("")
    await user.type(within(region).getByLabelText(/Full name/), "  Ada Okafor ")
    await user.type(within(region).getByLabelText("Contact lines"), "Lagos, Nigeria{Enter}{Enter}ada@example.com")
    await user.click(within(region).getByRole("button", { name: "Save changes" }))

    expect(await findToast("Saved.")).toBeInTheDocument()
    expect(api.requests).toEqual([
      { method: "PUT", path: CANDIDATE_CONTACT_PATH, body: { fullName: "Ada Okafor", lines: ["Lagos, Nigeria", "ada@example.com"] } },
    ])
  })

  it("requires a name and sends nothing without one", async () => {
    const { user, api } = openDocuments("/settings", { contact: { fullName: "", lines: [] } })

    const region = await card()
    await user.click(within(region).getByRole("button", { name: "Save changes" }))

    expect(within(region).getByText("Enter your name.")).toBeVisible()
    expect(within(region).getByLabelText(/Full name/)).toHaveFocus()
    expect(within(region).getByLabelText(/Full name/)).toHaveAttribute("aria-invalid", "true")
    expect(api.requests).toEqual([])
  })

  it("refuses a fifth line", async () => {
    const { user, api } = openDocuments("/settings")

    const region = await card()
    await user.type(within(region).getByLabelText("Contact lines"), "{Enter}3{Enter}4{Enter}5")
    await user.click(within(region).getByRole("button", { name: "Save changes" }))

    expect(within(region).getByText("Use at most 4 lines.")).toBeVisible()
    expect(within(region).getByLabelText("Contact lines")).toHaveFocus()
    expect(api.requests).toEqual([])
  })

  it("a failed save toasts C-ERR-2 and keeps the entries", async () => {
    const { user } = openDocuments("/settings")
    server.use(http.put(CANDIDATE_CONTACT_PATH, () => apiErrorResponse("internal_error")))

    const region = await card()
    await user.clear(within(region).getByLabelText(/Full name/))
    await user.type(within(region).getByLabelText(/Full name/), "Ada O.")
    await user.click(within(region).getByRole("button", { name: "Save changes" }))

    expect(await findToast("Couldn't save your contact details. Nothing changed. Try again.")).toBeInTheDocument()
    expect(within(region).getByLabelText(/Full name/)).toHaveValue("Ada O.")
  })
})
