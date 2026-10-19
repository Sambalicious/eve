import { screen, within } from "@testing-library/react"
import { describe, expect, it } from "vitest"

import { approvedState, version } from "@/shared/testing"
import { openSignedIn } from "./career-setup-helpers"

function checklistRows() {
  const card = screen.getByRole("region", { name: "Set up Job Assistant" })
  return within(card).getAllByRole("listitem")
}

describe("setup checklist on Home (F1)", () => {
  it("first run: approve Anthropic is next, and the profile item waits for it", async () => {
    openSignedIn("/dashboard")

    const card = await screen.findByRole("region", { name: "Set up Job Assistant" })
    expect(within(card).getByText("0 of 3 done")).toBeVisible()
    const [ai, profile, answers] = checklistRows()
    expect(ai).toHaveTextContent("Approve Anthropic as your AI provider")
    expect(within(ai).getByRole("link", { name: "Start: Approve Anthropic as your AI provider" })).toHaveAttribute(
      "href",
      "/privacy#ai-provider"
    )
    expect(profile).toHaveTextContent("Upload your resume and approve your Career Profile")
    expect(profile).toHaveTextContent("Required for automatic submission")
    expect(profile).toHaveTextContent("Needs Anthropic approved first")
    // Start is a link with the link role, not a button (CR2-08).
    expect(within(ai).queryByRole("button")).not.toBeInTheDocument()
    expect(within(profile).queryByRole("link")).not.toBeInTheDocument()
    expect(within(answers).getByRole("link", { name: /^Start: Add Approved Answers/ })).toHaveAttribute("href", "/answers")
  })

  it("marks done items and offers Continue for a draft", async () => {
    openSignedIn("/dashboard", { ...approvedState(), versions: [version(1, "draft")] })

    await screen.findByText("1 of 3 done")
    const [ai, profile] = checklistRows()
    expect(ai).toHaveTextContent("Done")
    expect(within(profile).getByRole("link", { name: /^Continue: Upload your resume/ })).toHaveAttribute("href", "/profile")
  })

  it("hides once Anthropic, the Career Profile and Approved Answers with a gross-salary policy are done", async () => {
    openSignedIn("/dashboard", {
      ...approvedState(),
      versions: [version(1, "approved")],
      answers: [
        {
          id: "11111111-1111-4111-8111-111111111111",
          group: "standard",
          topic: "notice_period",
          skill: null,
          value: "4 weeks",
          updatedAt: "2026-10-17T09:00:00.000Z",
        },
      ],
      salary: {
        grossSalaryPolicy: { amount: 48000, currency: "USD", period: "year", display: "USD 48,000 per year" },
        currentSalary: null,
        preferredNetPay: null,
      },
    })

    await screen.findByRole("heading", { name: "Home" })
    await screen.findByRole("link", { name: "Career Profile" })
    expect(screen.queryByRole("region", { name: "Set up Job Assistant" })).not.toBeInTheDocument()
    expect(screen.getByText("Setup is done. Nothing needs you right now.")).toBeVisible()
    expect(screen.queryByText(/Anthropic isn't approved yet/)).not.toBeInTheDocument()
  })
})

describe("navigation", () => {
  it("lists the slice 2 Setup screens and opens them", async () => {
    const { user, currentPath } = openSignedIn("/dashboard")

    await screen.findByRole("heading", { name: "Home" })
    for (const [name, path] of [
      ["Career Profile", "/profile"],
      ["Approved Answers", "/answers"],
      ["Settings", "/settings"],
      ["Data and privacy", "/privacy"],
    ]) {
      await user.click(screen.getByRole("link", { name }))
      expect(await screen.findByRole("heading", { level: 1, name })).toBeVisible()
      expect(currentPath()).toBe(path)
      expect(document.title).toBe(`${name} · Job Assistant`)
    }
  })
})
