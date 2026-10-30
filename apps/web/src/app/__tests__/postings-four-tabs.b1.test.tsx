import { screen, waitFor, within } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { describe, expect, it } from "vitest"

import {
  createCareerSetupApi,
  createDiscoveryApi,
  createPreferencesApi,
  preferencesRecord,
  rankedPosting,
  server,
  signedInSession,
  type DiscoveryState,
} from "@/shared/testing"
import { DEFAULT_ROLE_FAMILY_TIERS, type PreferencesValues } from "@eve/contracts"
import { renderApp } from "./test-app"

/** EPIC-0002 B1: four tabs (F18a, B-POST-0), skip reasons (B-POST-1, B-POST-2), job-postings-per-candidate.feature. */
function open(path: string, discovery: Partial<DiscoveryState>, prefs: Partial<PreferencesValues> = {}) {
  const api = createDiscoveryApi(discovery)
  const preferences = createPreferencesApi({ record: preferencesRecord(2, prefs) })
  server.use(signedInSession, ...createCareerSetupApi().handlers, ...api.handlers, ...preferences.handlers)
  const user = userEvent.setup({ delay: null })
  return { ...renderApp(path), api, user }
}

const mobileExcluded = { roleFamilyTiers: { ...DEFAULT_ROLE_FAMILY_TIERS, mobile: "excluded" as const } }
const flutter = () => rankedPosting({ title: "Flutter Developer", company: "Beta Ltd", status: "skipped", rank: null, roleFamily: "mobile", skipReason: "excluded_role_family", match: null, eligibility: null })
const vue = () => rankedPosting({ title: "Platform Engineer", company: "Gamma", status: "skipped", rank: null, roleFamily: "platform_engineering", skipReason: "keyword_mismatch", match: null, eligibility: null })
const ranked = () => rankedPosting({ title: "Senior Frontend Engineer", company: "Acme", rank: 1 })

async function listRegion() {
  return screen.findByRole("region", { name: "Job Postings, scrolls horizontally" })
}

describe("Job Postings four tabs (B1)", () => {
  it(":507 shows four tabs in order, named by their labels", async () => {
    open("/postings", { postings: [ranked()] })
    const tabs = await screen.findAllByRole("tab")
    expect(tabs.map((t) => t.textContent)).toEqual(["Ranked", "Skipped by rules", "Excluded families", "All"])
  })

  it(":360 :605 an excluded-family posting is on Excluded families only, with its row reason", async () => {
    const { user, currentPath } = open("/postings", { postings: [ranked(), flutter(), vue()] }, mobileExcluded)
    await user.click(await screen.findByRole("tab", { name: "Excluded families" }))
    expect(currentPath()).toBe("/postings?tab=excluded_family")
    const region = await listRegion()
    await waitFor(() => expect(within(region).getByText("Skipped: Mobile is an excluded role family.")).toBeVisible())
    expect(within(region).queryByText("Platform Engineer at Gamma")).toBeNull()

    await user.click(screen.getByRole("tab", { name: "Skipped by rules" }))
    await waitFor(() => expect(within(screen.getByRole("region", { name: "Job Postings, scrolls horizontally" })).getByText("Skipped: the title doesn't contain your saved keyword.")).toBeVisible())
    expect(screen.queryByText("Skipped: Mobile is an excluded role family.")).toBeNull()
  })

  it("DP-B1-04 rows skipped by family or keyword show no Eligibility summary", async () => {
    const { user } = open("/postings?tab=all", { postings: [ranked(), flutter(), vue()] }, { roleFamilyTiers: { ...DEFAULT_ROLE_FAMILY_TIERS, mobile: "excluded" } })
    const region = await listRegion()
    await waitFor(() => expect(within(region).getByText("Skipped: the title doesn't contain your saved keyword.")).toBeVisible())
    const keywordRow = within(region).getByText("Skipped: the title doesn't contain your saved keyword.").closest("[role=row], tr, li")!
    expect(within(keywordRow as HTMLElement).queryByText("All rules met")).toBeNull()
    await user.click(screen.getByRole("tab", { name: "Excluded families" }))
    const familyRow = (await within(await listRegion()).findByText("Skipped: Mobile is an excluded role family.")).closest("[role=row], tr, li")!
    expect(within(familyRow as HTMLElement).queryByText("All rules met")).toBeNull()
  })

  it(":590 All names Excluded families while a family is excluded, and the link keeps the filter", async () => {
    const { user, currentPath } = open("/postings?tab=all&families=mobile,backend", { postings: [ranked(), flutter(), rankedPosting({ title: "Backend Engineer", roleFamily: "backend", rank: 2 })] }, mobileExcluded)
    const hint = await screen.findByText(/Postings in excluded role families aren't listed here\./)
    const link = within(hint).getByRole("link", { name: "Excluded families" })
    expect(link).toHaveAttribute("href", "/postings?tab=excluded_family&families=backend,mobile")
    await user.click(link)
    expect(currentPath()).toBe("/postings?tab=excluded_family&families=backend,mobile")
  })

  it(":597 All shows no hint when no family is excluded", async () => {
    open("/postings?tab=all", { postings: [ranked()] })
    await listRegion()
    expect(screen.queryByText(/aren't listed here/)).toBeNull()
  })

  it(":603 an old link to tab=skipped opens Skipped by rules with its filter kept", async () => {
    const { currentPath } = open("/postings?tab=skipped&families=platform_engineering&keyword=engineer", { postings: [vue()] })
    expect(await screen.findByRole("tab", { name: "Skipped by rules" })).toHaveAttribute("aria-selected", "true")
    expect(currentPath()).toBe("/postings?tab=skipped&families=platform_engineering&keyword=engineer")
  })

  it(":618 an unknown tab value opens Ranked and drops the value", async () => {
    const { currentPath } = open("/postings?tab=excluded", { postings: [ranked()] })
    expect(await screen.findByRole("tab", { name: "Ranked" })).toHaveAttribute("aria-selected", "true")
    await waitFor(() => expect(currentPath()).toBe("/postings"))
  })

  it(":682 Excluded families with no family excluded says how to exclude one", async () => {
    open("/postings?tab=excluded_family", { postings: [ranked()] })
    expect(await screen.findByRole("heading", { level: 2, name: "No excluded role families" })).toBeVisible()
    expect(screen.getByText("Set a role family to Excluded in your job preferences and its postings move here. Eve never applies to them.")).toBeVisible()
    expect(screen.getByRole("link", { name: "Change job preferences" })).toHaveAttribute("href", "/settings#preferences")
  })

  it(":689 Excluded families with a family excluded but no posting in it shows no action", async () => {
    open("/postings?tab=excluded_family", { postings: [ranked()] }, mobileExcluded)
    expect(await screen.findByRole("heading", { level: 2, name: "No postings in your excluded families" })).toBeVisible()
    expect(screen.getByText("Postings in a role family you excluded show here. Eve never applies to them.")).toBeVisible()
    expect(screen.queryByRole("link", { name: "Change job preferences" })).toBeNull()
  })

  it(":698 Skipped by rules with nothing skipped shows its own empty state", async () => {
    open("/postings?tab=skipped", { postings: [ranked()] })
    expect(await screen.findByRole("heading", { level: 2, name: "Nothing skipped by a rule" })).toBeVisible()
    expect(screen.getByText("When Eve skips a job because of a rule, it shows here with the reason. Nothing is needed from you.")).toBeVisible()
  })

  it(":705 the Ranked empty state names both skip tabs", async () => {
    open("/postings", { postings: [vue()] })
    expect(await screen.findByRole("heading", { level: 2, name: "Nothing eligible right now" })).toBeVisible()
    expect(screen.getByText("No current Job Posting passes Eligibility with a strong core Match. Skipped ones are on the Skipped by rules and Excluded families tabs.")).toBeVisible()
  })

  it(":711 filtering Excluded families to a family that isn't excluded gives the filter empty state", async () => {
    open("/postings?tab=excluded_family&families=backend", { postings: [flutter()] }, mobileExcluded)
    expect(await screen.findByRole("heading", { level: 2, name: "No postings match these filters" })).toBeVisible()
  })

  it(":742 the senior_frontend family reads Frontend", async () => {
    open("/postings", { postings: [ranked()] })
    const region = await listRegion()
    expect(within(region).getAllByText("Frontend").length).toBeGreaterThan(0)
    expect(screen.queryByText("Senior frontend")).toBeNull()
  })

  it(":996 the saved keyword is not the default on-screen filter", async () => {
    const { currentPath } = open("/postings", { postings: [ranked()] }, { titleKeyword: "react" })
    await listRegion()
    expect(screen.getByRole("searchbox", { name: "Search job titles" })).toHaveValue("")
    expect(currentPath()).toBe("/postings")
  })
})

describe("Posting detail, skipped by preference (B-POST-2)", () => {
  it(":369 the excluded-family detail names the family and links to Job preferences", async () => {
    const posting = flutter()
    open(`/postings/${posting.id}`, { postings: [posting] }, mobileExcluded)
    expect(await screen.findByText("Skipped: Mobile is an excluded role family in your job preferences, so Eve won't apply to it.")).toBeVisible()
    expect(screen.getByRole("link", { name: "Change job preferences" })).toHaveAttribute("href", "/settings#preferences")
    // DP-B1-09: reading order is skip line, Change job preferences, Open employer page.
    const line = screen.getByText(/Skipped: Mobile is an excluded role family in your job preferences/)
    const change = screen.getByRole("link", { name: "Change job preferences" })
    const employer = screen.getByRole("link", { name: /Open employer page/ })
    expect(line.compareDocumentPosition(change) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy()
    expect(change.compareDocumentPosition(employer) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy()
  })

  it(":788 the keyword detail quotes the saved keyword", async () => {
    const posting = vue()
    open(`/postings/${posting.id}`, { postings: [posting] }, { titleKeyword: "react" })
    expect(await screen.findByText('Skipped: the title doesn\'t contain "react", your saved keyword, so Eve won\'t apply to it.')).toBeVisible()
    expect(screen.getByRole("link", { name: "Change job preferences" })).toBeVisible()
  })

  it("the keyword detail falls back when no keyword is saved", async () => {
    const posting = vue()
    open(`/postings/${posting.id}`, { postings: [posting] })
    expect(await screen.findByText("Skipped: the title doesn't contain your saved keyword, so Eve won't apply to it.")).toBeVisible()
  })
})
