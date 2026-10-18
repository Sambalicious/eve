import type { ApprovedAnswer } from "@job-assistant/contracts"
import { screen, waitFor, within } from "@testing-library/react"
import { http } from "msw"
import { describe, expect, it } from "vitest"

import { apiErrorResponse, server } from "@/shared/testing"
import { confirmDialog, findDialog, findToast, openSignedIn } from "./career-setup-helpers"

const UPDATED = "2026-10-17T09:00:00.000Z"
const answer = (patch: Partial<ApprovedAnswer> & Pick<ApprovedAnswer, "group">): ApprovedAnswer =>
  ({ id: "11111111-1111-4111-8111-111111111111", value: "4 weeks", updatedAt: UPDATED, ...patch }) as ApprovedAnswer

function section(name: string) {
  return screen.getByRole("region", { name })
}

async function openSheetFor(user: ReturnType<typeof import("@testing-library/user-event").default.setup>, group: string) {
  await user.click(await screen.findByRole("button", { name: `Add answer, ${group}` }))
  return screen.findByRole("dialog")
}

describe("Approved Answers (career-profile.feature, @ac-1.3)", () => {
  it("@empty-state A new installation has no Approved Answers", async () => {
    openSignedIn("/answers")

    expect(await screen.findByRole("heading", { name: "No Approved Answers yet" })).toBeVisible()
    expect(
      screen.getByText("A required question without an Approved Answer blocks the Application. Add the ones you know now.")
    ).toBeVisible()
    for (const name of ["Standard", "Salary", "Sensitive", "Custom questions"]) {
      expect(section(name)).toBeVisible()
    }
  })

  describe("@happy Creating a standard Approved Answer", () => {
    it.each([
      ["Notice period", "notice_period", "4 weeks"],
      ["Relocation willingness", "relocation_willingness", "Yes, with employer visa sponsorship"],
      ["Profile links", "profile_links", "https://github.com/ada-okafor"],
    ])("stores %s exactly as entered", async (label, topic, value) => {
      const { user, api } = openSignedIn("/answers")

      const sheet = await openSheetFor(user, "Standard")
      await user.selectOptions(within(sheet).getByRole("combobox", { name: "Topic" }), label)
      await user.type(within(sheet).getByRole("textbox", { name: /Answer/ }), value)
      await user.click(within(sheet).getByRole("button", { name: "Save answer" }))

      expect(await findToast("Saved.")).toBeVisible()
      expect(api.requestsTo("POST", "/v1/approved-answers")[0].body).toEqual({ group: "standard", topic, value })
      const row = within(section("Standard")).getByText(value).closest("li") as HTMLElement
      expect(row).toHaveTextContent(label)
      expect(row).toHaveTextContent("Last edited 18 Oct 2026")
    })

    it("stores a start date from the date field", async () => {
      const { user, api } = openSignedIn("/answers")

      const sheet = await openSheetFor(user, "Standard")
      await user.selectOptions(within(sheet).getByRole("combobox", { name: "Topic" }), "Start date")
      await user.type(within(sheet).getByLabelText(/Answer/), "2026-12-01")
      await user.click(within(sheet).getByRole("button", { name: "Save answer" }))

      await findToast("Saved.")
      expect(api.state.answers).toMatchObject([{ group: "standard", topic: "start_date", value: "2026-12-01" }])
    })

    it("stores skill years for a named skill", async () => {
      const { user, api } = openSignedIn("/answers")

      const sheet = await openSheetFor(user, "Standard")
      await user.selectOptions(within(sheet).getByRole("combobox", { name: "Topic" }), "Skill years")
      await user.type(within(sheet).getByRole("textbox", { name: /Skill/ }), "React")
      await user.type(within(sheet).getByRole("spinbutton", { name: /Answer/ }), "7")
      await user.click(within(sheet).getByRole("button", { name: "Save answer" }))

      expect(await within(section("Standard")).findByText("Skill years: React")).toBeVisible()
      expect(api.requestsTo("POST", "/v1/approved-answers")[0].body).toEqual({
        group: "standard",
        topic: "skill_years",
        skill: "React",
        value: "7",
      })
    })
  })

  describe("@happy Creating a sensitive-question Approved Answer", () => {
    it.each([
      ["Demographic", "demographic", "Black or African"],
      ["Disability", "disability", "I do not wish to answer"],
      ["Veteran status", "veteran_status", "I am not a veteran"],
    ])("stores %s exactly as entered", async (label, topic, value) => {
      const { user, api } = openSignedIn("/answers")

      const sheet = await openSheetFor(user, "Sensitive")
      expect(sheet).toHaveTextContent(
        "Used only where a form asks. If a sensitive question has no answer here, the Application is blocked. Nothing is inferred."
      )
      await user.selectOptions(within(sheet).getByRole("combobox", { name: "Topic" }), label)
      await user.type(within(sheet).getByRole("textbox", { name: /Answer/ }), value)
      await user.click(within(sheet).getByRole("button", { name: "Save answer" }))

      expect(await within(section("Sensitive")).findByText(value)).toBeVisible()
      expect(api.state.answers).toMatchObject([{ group: "sensitive", topic, value }])
    })
  })

  it("creates a custom question answer with the question as the form asks it", async () => {
    const { user, api } = openSignedIn("/answers")

    const sheet = await openSheetFor(user, "Custom questions")
    await user.type(within(sheet).getByRole("textbox", { name: /Question/ }), "Why do you want to work at Acme?")
    await user.type(within(sheet).getByRole("textbox", { name: /Answer/ }), "Payments infrastructure at scale")
    await user.click(within(sheet).getByRole("button", { name: "Save answer" }))

    expect(await within(section("Custom questions")).findByText("Why do you want to work at Acme?")).toBeVisible()
    expect(api.state.answers).toMatchObject([{ group: "custom", question: "Why do you want to work at Acme?" }])
  })

  describe("validation", () => {
    it("C-VAL-ANS-1 and C-VAL-ANS-2 inline, focus on the first invalid field, nothing sent", async () => {
      const { user, api } = openSignedIn("/answers")

      const sheet = await openSheetFor(user, "Custom questions")
      await user.click(within(sheet).getByRole("button", { name: "Save answer" }))

      expect(within(sheet).getByText("Enter the question as the form asks it.")).toBeVisible()
      expect(within(sheet).getByText("Enter an answer.")).toBeVisible()
      await waitFor(() => expect(within(sheet).getByRole("textbox", { name: /Question/ })).toHaveFocus())
      expect(within(sheet).getByRole("textbox", { name: /Question/ })).toHaveAccessibleDescription(
        "Enter the question as the form asks it."
      )
      expect(api.requests).toEqual([])
    })

    it("shows the backend's refusal of a duplicate question inline and keeps the sheet open", async () => {
      const { user } = openSignedIn("/answers", {
        answers: [answer({ group: "custom", question: "Why Acme?" } as ApprovedAnswer)],
      })

      const sheet = await openSheetFor(user, "Custom questions")
      await user.type(within(sheet).getByRole("textbox", { name: /Question/ }), "why  acme?")
      await user.type(within(sheet).getByRole("textbox", { name: /Answer/ }), "Because")
      await user.click(within(sheet).getByRole("button", { name: "Save answer" }))

      expect(
        await within(sheet).findByText("An Approved Answer for this question already exists. Edit it instead.")
      ).toBeVisible()
      expect(screen.getByRole("dialog")).toBeVisible()
    })

    it("a server failure shows C-ERR-2 and keeps the sheet open with its values", async () => {
      const { user } = openSignedIn("/answers")
      server.use(http.post("/v1/approved-answers", () => apiErrorResponse("internal_error")))

      const sheet = await openSheetFor(user, "Standard")
      await user.type(within(sheet).getByRole("textbox", { name: /Answer/ }), "4 weeks")
      await user.click(within(sheet).getByRole("button", { name: "Save answer" }))

      expect(await findToast("Couldn't save the answer. Nothing changed. Try again.")).toBeVisible()
      expect(within(screen.getByRole("dialog")).getByRole("textbox", { name: /Answer/ })).toHaveValue("4 weeks")
    })
  })

  it("@happy Editing an Approved Answer", async () => {
    const { user, api } = openSignedIn("/answers", {
      answers: [answer({ group: "standard", topic: "notice_period", skill: null, value: "4 weeks" } as ApprovedAnswer)],
    })

    await user.click(await screen.findByRole("button", { name: "Edit Notice period" }))
    const sheet = await screen.findByRole("dialog", { name: "Notice period" })
    expect(within(sheet).queryByRole("combobox", { name: "Topic" })).not.toBeInTheDocument()
    const value = within(sheet).getByRole("textbox", { name: /Answer/ })
    expect(value).toHaveValue("4 weeks")
    await user.clear(value)
    await user.type(value, "2 weeks")
    await user.click(within(sheet).getByRole("button", { name: "Save answer" }))

    expect(await within(section("Standard")).findByText("2 weeks")).toBeVisible()
    expect(api.requestsTo("PATCH", "/v1/approved-answers/11111111-1111-4111-8111-111111111111")[0].body).toEqual({
      value: "2 weeks",
    })
  })

  it("@happy Deleting an Approved Answer after C-CONFIRM-14", async () => {
    const { user, api } = openSignedIn("/answers", {
      answers: [answer({ group: "standard", topic: "start_date", skill: null, value: "2026-12-01" } as ApprovedAnswer)],
    })

    await user.click(await screen.findByRole("button", { name: "Delete Start date" }))
    const dialog = await findDialog("Delete this Approved Answer?")
    expect(dialog).toHaveTextContent("Forms that ask this question will be blocked until you add it again.")
    await confirmDialog(user, "Delete this Approved Answer?", "Delete answer")

    expect(await screen.findByRole("heading", { name: "No Approved Answers yet" })).toBeVisible()
    expect(api.state.answers).toEqual([])
  })

  it("cancelling the delete keeps the answer", async () => {
    const { user, api } = openSignedIn("/answers", {
      answers: [answer({ group: "standard", topic: "start_date", skill: null, value: "2026-12-01" } as ApprovedAnswer)],
    })

    await user.click(await screen.findByRole("button", { name: "Delete Start date" }))
    await confirmDialog(user, "Delete this Approved Answer?", "Cancel")

    await waitFor(() => expect(screen.queryByRole("alertdialog")).not.toBeInTheDocument())
    expect(within(section("Standard")).getByText("2026-12-01")).toBeVisible()
    expect(api.state.answers).toHaveLength(1)
  })

  it("hides Add answer for Sensitive once all three topics are answered", async () => {
    openSignedIn("/answers", {
      answers: (["demographic", "disability", "veteran_status"] as const).map((topic, i) =>
        answer({ id: `00000000-0000-4000-8000-00000000000${i}`, group: "sensitive", topic } as ApprovedAnswer)
      ),
    })

    await screen.findByRole("region", { name: "Sensitive" })
    expect(screen.queryByRole("button", { name: "Add answer, Sensitive" })).not.toBeInTheDocument()
  })
})

describe("Salary (career-profile.feature, @ac-1.4)", () => {
  it("@happy Setting the gross-salary Approved Answer policy", async () => {
    const { user, api } = openSignedIn("/answers")

    const card = await screen.findByRole("region", { name: "Gross-salary policy" })
    expect(card).toHaveTextContent(
      "Entered when a form asks for expected gross salary. Questions this policy doesn't cover block the Application."
    )
    await user.click(within(card).getByRole("button", { name: "Add answer" }))
    await user.type(within(card).getByRole("textbox", { name: "Amount" }), "48,000")
    expect(within(card).getByRole("combobox", { name: "Currency" })).toHaveValue("USD")
    expect(within(card).getByRole("combobox", { name: "Period" })).toHaveValue("year")
    await user.click(within(card).getByRole("button", { name: "Save answer" }))

    expect(await within(card).findByText("USD 48,000 per year")).toBeVisible()
    expect(api.requestsTo("PUT", "/v1/salary/gross-salary-policy")[0].body).toEqual({
      amount: 48000,
      currency: "USD",
      period: "year",
    })
  })

  it("@happy The net pay preference is stored separately from the gross-salary policy", async () => {
    const { user, api } = openSignedIn("/answers", {
      salary: {
        grossSalaryPolicy: { amount: 48000, currency: "USD", period: "year", display: "USD 48,000 per year" },
        currentSalary: null,
        preferredNetPay: null,
      },
    })

    const net = await screen.findByRole("region", { name: "Preferred pay (net)" })
    expect(within(net).getByText("Never entered into a form")).toBeVisible()
    expect(net).toHaveTextContent("Your target take-home pay. Kept for reference and never entered into a gross-salary field.")
    await user.click(within(net).getByRole("button", { name: "Add answer" }))
    // The net card has no period choice: it is always per month net.
    expect(within(net).queryByRole("combobox", { name: "Period" })).not.toBeInTheDocument()
    expect(within(net).getByText("per month net")).toBeVisible()
    await user.type(within(net).getByRole("textbox", { name: "Amount" }), "5000")
    await user.click(within(net).getByRole("button", { name: "Save answer" }))

    expect(await within(net).findByText("USD 5,000 per month net")).toBeVisible()
    const gross = screen.getByRole("region", { name: "Gross-salary policy" })
    expect(within(gross).getByText("USD 48,000 per year")).toBeVisible()
    expect(within(gross).queryByText(/5,000/)).not.toBeInTheDocument()
    expect(api.requestsTo("PUT", "/v1/salary/preferred-net-pay")[0].body).toEqual({ amount: 5000, currency: "USD" })
    expect(api.requestsTo("PUT", "/v1/salary/gross-salary-policy")).toEqual([])
    expect(api.state.salary.grossSalaryPolicy?.display).toBe("USD 48,000 per year")
  })

  it("the current-salary card says forms will block while it's empty, and can be cleared", async () => {
    const { user, api } = openSignedIn("/answers", {
      salary: {
        grossSalaryPolicy: null,
        currentSalary: { amount: 3500, currency: "USD", period: "month", display: "USD 3,500 per month" },
        preferredNetPay: null,
      },
    })

    const card = await screen.findByRole("region", { name: "Current salary" })
    expect(card).toHaveTextContent("Leave empty to keep it private. Forms that require it will be blocked.")
    await user.click(within(card).getByRole("button", { name: "Delete" }))

    expect(await within(card).findByText("Not approved. Forms that require it will be blocked.")).toBeVisible()
    expect(api.state.salary.currentSalary).toBeNull()
  })

  it("refuses an amount the contract can't accept, before sending", async () => {
    const { user, api } = openSignedIn("/answers")

    const card = await screen.findByRole("region", { name: "Gross-salary policy" })
    await user.click(within(card).getByRole("button", { name: "Add answer" }))
    await user.type(within(card).getByRole("textbox", { name: "Amount" }), "48000.123")
    await user.click(within(card).getByRole("button", { name: "Save answer" }))

    expect(within(card).getByRole("alert")).toHaveTextContent("Enter an amount like 48000 or 4000.50.")
    expect(api.requests).toEqual([])
  })
})

describe("Work authorization (career-profile.feature, @ac-1.5)", () => {
  it("@happy Work authorization defaults to none outside Nigeria", async () => {
    openSignedIn("/settings")

    expect(await screen.findByRole("textbox", { name: "Work authorization" })).toHaveValue("none outside Nigeria")
    expect(
      screen.getByText(
        "Location and work authorization questions are answered truthfully from these settings. Sponsorship need is always answered Yes."
      )
    ).toBeVisible()
    expect(screen.getByText("Sponsorship need: always answered Yes")).toBeVisible()
  })

  it("@happy The Candidate changes the work authorization setting", async () => {
    const { user, api } = openSignedIn("/settings")

    const field = await screen.findByRole("textbox", { name: "Work authorization" })
    await user.clear(field)
    await user.type(field, "Nigeria and Canada")
    await user.click(screen.getByRole("button", { name: "Save changes" }))

    expect(await findToast("Saved.")).toBeVisible()
    expect(api.state.workAuthorization).toBe("Nigeria and Canada")
    expect(api.requestsTo("PUT", "/v1/candidate-settings/work-authorization")[0].body).toEqual({
      workAuthorization: "Nigeria and Canada",
    })
  })

  it("refuses an empty value before sending", async () => {
    const { user, api } = openSignedIn("/settings")

    const field = await screen.findByRole("textbox", { name: "Work authorization" })
    await user.clear(field)
    await user.click(screen.getByRole("button", { name: "Save changes" }))

    expect(screen.getByRole("alert")).toHaveTextContent("Enter your work authorization.")
    expect(api.requests).toEqual([])
  })
})
