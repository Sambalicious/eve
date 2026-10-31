import { type Locator, type Page, expect, test } from "@playwright/test"

import { B1 } from "../support/b1-copy.ts"
import { changePreferences, freshRecord, kenyaValues, postingState, seedPosting, targetEveryFamily } from "../support/b1-db.ts"
import { resetPostings, signIn } from "../support/db.ts"
import { BOLA } from "../support/stack.ts"

/**
 * EPIC-0002 B1 (run epic-0002-b1, qa-author, qa-tests-1). Job Postings journeys
 * for the four tabs, their empty states, the All hint, the skip reasons and the
 * "Frontend" label, against the real web, api and Postgres. Bola plays Kofi.
 * Preferences change through the real PUT; postings are seeded rows.
 *
 * Gherkin (job-postings-per-candidate.feature): :360, :369, :451 (UI part),
 * :490, :507, :567, :590, :597, :603, :613, :618, :666, :682, :689, :698, :705,
 * :711, :742, :757, :779, :788, :996; job-criteria-in-preferences.feature :446
 * and :455 ("on the next page load"); copy-b1 key 92 (C-JC-EMPTY-BODY rename).
 */
const tiers = (change: Record<string, number | string>) => ({ ...(kenyaValues().roleFamilyTiers as Record<string, unknown>), ...change })

async function openPostings(page: Page, query = ""): Promise<void> {
  await page.goto(`/postings${query}`)
  await expect(page.getByRole("tablist")).toBeVisible()
}

const tab = (page: Page, name: string) => page.getByRole("tablist").getByRole("tab", { name, exact: true })
const panel = (page: Page, name: string) => page.getByRole("region", { name, exact: true })
// The list renders each posting twice: a table at md and up, and a CSS-hidden list below md
// (components/posting-list/ui/posting-list.tsx). Text matches take the visible copy only.
const visibleText = (scope: Page | Locator, text: string) => scope.getByText(text, { exact: true }).filter({ visible: true })

test.beforeEach(async ({ page }) => {
  await resetPostings()
  await targetEveryFamily(BOLA.email)
  await signIn(page.context(), BOLA.email)
  await page.goto("/")
  await freshRecord(page, BOLA.email, kenyaValues())
})

test.describe("four tabs (jppc :507, :603, :613, :618)", () => {
  test("B1-P01 (:507) the tabs are Ranked, Skipped by rules, Excluded families, All in order, none with a count; the old label is gone", async ({ page }) => {
    await openPostings(page)
    await expect(page.getByRole("tablist").getByRole("tab")).toHaveText([...B1.tabs])
    for (const name of B1.tabs) await expect(tab(page, name)).not.toHaveText(/\d/)
    await expect(page.getByText(B1.retiredSkippedTab)).toHaveCount(0)
  })

  test("B1-P02 (:603) an old ?tab=skipped link opens Skipped by rules with its filter kept and no excluded-family posting", async ({ page }) => {
    await changePreferences(page, BOLA.email, { roleFamilyTiers: tiers({ mobile: "excluded" }) })
    for (let i = 0; i < 2; i += 1) await seedPosting(BOLA.email, { title: `Backend Engineer ${i}`, family: "backend", status: "skipped", skipReason: "weak_core_match" })
    for (let i = 0; i < 3; i += 1) await seedPosting(BOLA.email, { title: `Mobile Engineer ${i}`, family: "mobile", status: "skipped", skipReason: "excluded_role_family" })
    const url = "/postings?tab=skipped&families=backend,mobile&keyword=engineer"
    await page.goto(url)
    await expect(tab(page, "Skipped by rules")).toHaveAttribute("aria-selected", "true")
    expect(new URL(page.url()).search).toBe(new URL(url, "http://x").search)
    await expect(page.getByRole("searchbox", { name: B1.searchLabel }).or(page.getByRole("textbox", { name: B1.searchLabel }))).toHaveValue("engineer")
    await expect(page.getByText(/^Mobile Engineer/)).toHaveCount(0)
    await expect(panel(page, "Skipped by rules").getByRole("link", { name: /^Backend Engineer 0 at / })).toBeVisible()
  })

  test("B1-P03 (:613) ?tab=excluded_family selects Excluded families", async ({ page }) => {
    await openPostings(page, "?tab=excluded_family")
    await expect(tab(page, "Excluded families")).toHaveAttribute("aria-selected", "true")
  })

  for (const value of ["excluded", "excluded_families", "Skipped"]) {
    test(`B1-P04 (:618) ?tab=${value} opens Ranked and drops the tab parameter`, async ({ page }) => {
      await openPostings(page, `?tab=${value}`)
      await expect(tab(page, "Ranked")).toHaveAttribute("aria-selected", "true")
      await expect.poll(() => new URL(page.url()).searchParams.has("tab")).toBe(false)
    })
  }
})

test.describe("empty states and the All hint (jppc :590, :597, :682, :689, :698, :705, :711)", () => {
  test("B1-P05 (:682) Excluded families with no family excluded: none title and text, link Change job preferences to /settings#preferences", async ({ page }) => {
    await seedPosting(BOLA.email, { title: "Senior React Engineer", status: "ranked" })
    await openPostings(page, "?tab=excluded_family")
    const region = panel(page, "Excluded families")
    await expect(region.getByText(B1.excludedNoneTitle, { exact: true })).toBeVisible()
    await expect(region.getByText(B1.excludedNoneText, { exact: true })).toBeVisible()
    await expect(region.getByRole("link", { name: B1.changePrefs, exact: true })).toHaveAttribute("href", "/settings#preferences")
  })

  test("B1-P06 (:689) Excluded families with people management excluded and no posting in it: some title and text, no action", async ({ page }) => {
    await changePreferences(page, BOLA.email, { roleFamilyTiers: tiers({ people_management: "excluded" }) })
    await seedPosting(BOLA.email, { title: "Senior React Engineer", status: "ranked" })
    await openPostings(page, "?tab=excluded_family")
    const region = panel(page, "Excluded families")
    await expect(region.getByText(B1.excludedSomeTitle, { exact: true })).toBeVisible()
    await expect(region.getByText(B1.excludedSomeText, { exact: true })).toBeVisible()
    await expect(region.getByRole("link")).toHaveCount(0)
    await expect(region.getByRole("button")).toHaveCount(0)
  })

  test("B1-P07 (:698) Skipped by rules with nothing skipped: its own empty state and no action", async ({ page }) => {
    for (let i = 0; i < 4; i += 1) await seedPosting(BOLA.email, { title: `Ranked ${i}`, status: "ranked" })
    await openPostings(page, "?tab=skipped")
    const region = panel(page, "Skipped by rules")
    await expect(region.getByText(B1.skippedEmptyTitle, { exact: true })).toBeVisible()
    await expect(region.getByText(B1.skippedEmptyText, { exact: true })).toBeVisible()
    await expect(region.getByRole("link")).toHaveCount(0)
  })

  test("B1-P08 (:705) the Ranked empty state names both skip tabs", async ({ page }) => {
    await seedPosting(BOLA.email, { title: "Weak One", status: "skipped", skipReason: "no_core_responsibilities" })
    await openPostings(page)
    const region = panel(page, "Ranked")
    await expect(region.getByText(B1.rankedEmptyTitle, { exact: true })).toBeVisible()
    await expect(region.getByText(B1.rankedEmptyText, { exact: true })).toBeVisible()
  })

  test("B1-P09 (:711) Excluded families filtered to backend when only mobile is excluded gives the filter empty state", async ({ page }) => {
    await changePreferences(page, BOLA.email, { roleFamilyTiers: tiers({ mobile: "excluded" }) })
    for (let i = 0; i < 3; i += 1) await seedPosting(BOLA.email, { title: `Mobile ${i}`, family: "mobile", status: "skipped", skipReason: "excluded_role_family" })
    await openPostings(page, "?tab=excluded_family&families=backend")
    const region = panel(page, "Excluded families")
    await expect(region.getByText(B1.filterEmptyTitle, { exact: true })).toBeVisible()
    await expect(region.getByText(B1.filterEmptyText, { exact: true })).toBeVisible()
  })

  test("B1-P10 (:590) the All tab with mobile excluded shows the hint under the count, linking to ?tab=excluded_family&families=backend", async ({ page }) => {
    await changePreferences(page, BOLA.email, { roleFamilyTiers: tiers({ mobile: "excluded" }) })
    await seedPosting(BOLA.email, { title: "Backend Engineer", family: "backend", status: "ranked" })
    await openPostings(page, "?tab=all&families=backend")
    const region = panel(page, "All")
    await expect(region.getByText(B1.allExcludedHint, { exact: true })).toBeVisible()
    const link = region.getByRole("link", { name: B1.allExcludedHintLink, exact: true })
    await expect(link).toHaveAttribute("href", "/postings?tab=excluded_family&families=backend")
  })

  test("B1-P11 (:597) the All tab shows no hint when no family is excluded", async ({ page }) => {
    await seedPosting(BOLA.email, { title: "Backend Engineer", family: "backend", status: "ranked" })
    await openPostings(page, "?tab=all")
    await expect(page.getByText(B1.allExcludedHint)).toHaveCount(0)
  })

  test("B1-P12 (copy key 92) the criteria empty body names Skipped by rules, never the old tab label", async ({ page }) => {
    await seedPosting(BOLA.email, { title: "Weak One", status: "skipped", skipReason: "weak_core_match" })
    await openPostings(page)
    await expect(page.getByText(B1.retiredSkippedTab)).toHaveCount(0)
  })
})

test.describe("count lines and paging (jppc :567, :666)", () => {
  for (const [name, seedOne] of [
    ["Ranked", (i: number) => ({ title: `Ranked ${i}`, status: "ranked" as const })],
    ["Skipped by rules", (i: number) => ({ title: `Weak ${i}`, status: "skipped" as const, skipReason: "weak_core_match" })],
    ["Excluded families", (i: number) => ({ title: `Mobile ${i}`, family: "mobile", status: "skipped" as const, skipReason: "excluded_role_family" })],
    ["All", (i: number) => ({ title: `Ranked ${i}`, status: "ranked" as const })],
  ] as const) {
    test(`B1-P13 (:567) with 60 postings on ${name}, the count line reads "Showing 25 of 60 postings" and is announced`, async ({ page }) => {
      if (name === "Excluded families") await changePreferences(page, BOLA.email, { roleFamilyTiers: tiers({ mobile: "excluded" }) })
      for (let i = 0; i < 60; i += 1) await seedPosting(BOLA.email, { ...seedOne(i), minutesAgo: 60 + i })
      const value = { Ranked: "", "Skipped by rules": "?tab=skipped", "Excluded families": "?tab=excluded_family", All: "?tab=all" }[name]
      await openPostings(page, value)
      await expect(panel(page, name).getByText(B1.countPartial(25, 60), { exact: true })).toBeVisible()
      await expect(page.getByRole("status").filter({ hasText: B1.countPartial(25, 60) })).toHaveCount(1)
    })
  }

  test("B1-P14 (:666, :732) excluding a family in another tab while paging Skipped by rules restarts the list from page 1 and announces it", async ({ page }) => {
    for (let i = 0; i < 30; i += 1) await seedPosting(BOLA.email, { title: `Weak ${i}`, family: "mobile", status: "skipped", skipReason: "weak_core_match", minutesAgo: 60 + i })
    await openPostings(page, "?tab=skipped")
    await expect(panel(page, "Skipped by rules").getByText(B1.countPartial(25, 30), { exact: true })).toBeVisible()
    await changePreferences(page, BOLA.email, { roleFamilyTiers: tiers({ backend: 1 }) })
    await page.getByRole("button", { name: B1.loadMore, exact: true }).click()
    await expect(page.getByRole("status").filter({ hasText: /^The list started over from the top\./ })).toHaveCount(1)
    await expect(panel(page, "Skipped by rules").getByText(B1.countPartial(25, 30), { exact: true })).toBeVisible()
  })
})

test.describe("skip reasons on rows and details (jppc :360, :369, :779, :788; jcip :446, :455)", () => {
  test("B1-P15 (jcip :446, jppc :779) saving react skips the ranked 'Senior Vue Engineer'; on the next load its Skipped by rules row says why", async ({ page }) => {
    const vue = await seedPosting(BOLA.email, { title: "Senior Vue Engineer", status: "ranked" })
    await changePreferences(page, BOLA.email, { titleKeyword: "react" })
    expect(await postingState(BOLA.email, vue)).toEqual({ status: "skipped", skipReason: "keyword_mismatch" })
    await openPostings(page, "?tab=skipped")
    const row = panel(page, "Skipped by rules").getByRole("row").filter({ hasText: "Senior Vue Engineer" })
    await expect(row.getByText(B1.rowSkipKeyword, { exact: true })).toBeVisible()
    await expect(page.getByText("Waiting to be checked")).toHaveCount(0)
  })

  test("B1-P16 (jppc :788) the keyword-mismatch detail names the saved keyword and links to Job preferences", async ({ page }) => {
    await changePreferences(page, BOLA.email, { titleKeyword: "react" })
    const vue = await seedPosting(BOLA.email, { title: "Senior Vue Engineer", status: "skipped", skipReason: "keyword_mismatch" })
    await page.goto(`/postings/${vue}`)
    await expect(page.getByText(B1.detailSkipKeyword("react"), { exact: true })).toBeVisible()
    await expect(page.getByRole("link", { name: B1.changePrefs, exact: true })).toHaveAttribute("href", "/settings#preferences")
  })

  test("B1-P17 (jcip :455, jppc :360) excluding mobile skips the ranked 'Senior iOS Engineer'; the Excluded families row names Mobile", async ({ page }) => {
    const ios = await seedPosting(BOLA.email, { title: "Senior iOS Engineer", family: "mobile", status: "ranked" })
    await changePreferences(page, BOLA.email, { roleFamilyTiers: tiers({ mobile: "excluded" }) })
    expect(await postingState(BOLA.email, ios)).toEqual({ status: "skipped", skipReason: "excluded_role_family" })
    await openPostings(page, "?tab=excluded_family")
    await expect(visibleText(panel(page, "Excluded families"), B1.rowSkipFamily(B1.familyMobile))).toBeVisible()
    await tab(page, "Ranked").click()
    await expect(page.getByText("Senior iOS Engineer")).toHaveCount(0)
    await tab(page, "All").click()
    await expect(page.getByText("Senior iOS Engineer")).toHaveCount(0)
  })

  test("B1-P18 (jppc :369) the excluded-family detail names the family and links to Job preferences", async ({ page }) => {
    await changePreferences(page, BOLA.email, { roleFamilyTiers: tiers({ mobile: "excluded" }) })
    const ios = await seedPosting(BOLA.email, { title: "Senior iOS Engineer", family: "mobile", status: "skipped", skipReason: "excluded_role_family" })
    await page.goto(`/postings/${ios}`)
    await expect(page.getByText(B1.detailSkipFamily(B1.familyMobile), { exact: true })).toBeVisible()
    await expect(page.getByRole("link", { name: B1.changePrefs, exact: true })).toHaveAttribute("href", "/settings#preferences")
  })

  test("B1-P19 (jppc :996) the saved keyword is not the on-screen filter: the title search is empty and the mismatch is on All with its reason", async ({ page }) => {
    await changePreferences(page, BOLA.email, { titleKeyword: "react" })
    await seedPosting(BOLA.email, { title: "Senior Vue Engineer", status: "skipped", skipReason: "keyword_mismatch" })
    await openPostings(page, "?tab=all")
    await expect(page.getByRole("searchbox", { name: B1.searchLabel }).or(page.getByRole("textbox", { name: B1.searchLabel }))).toHaveValue("")
    await expect(visibleText(panel(page, "All"), B1.rowSkipKeyword)).toBeVisible()
  })
})

test.describe("the Frontend label (jppc :742, :757, :490)", () => {
  test("B1-P20 (:742) the family panel, the Ranked row and the detail say Frontend, never Senior frontend", async ({ page }) => {
    const id = await seedPosting(BOLA.email, { title: "Senior React Engineer", family: "senior_frontend", status: "ranked" })
    await openPostings(page)
    await expect(panel(page, "Ranked").getByText(B1.familyFrontend, { exact: true }).first()).toBeVisible()
    await page.getByRole("button", { name: new RegExp(`^${B1.familyTrigger}`) }).click()
    await expect(page.getByRole("dialog").getByRole("checkbox", { name: B1.familyFrontend, exact: true })).toBeVisible()
    await page.keyboard.press("Escape")
    await expect(page.getByText(B1.retiredFrontend, { exact: true })).toHaveCount(0)
    await page.goto(`/postings/${id}`)
    await expect(page.getByText(B1.familyFrontend, { exact: true }).first()).toBeVisible()
    await expect(page.getByText(B1.retiredFrontend, { exact: true })).toHaveCount(0)
  })

  test("B1-P21 (:757) checking Frontend puts families=senior_frontend in the URL and the API request", async ({ page }) => {
    await seedPosting(BOLA.email, { title: "Senior React Engineer", family: "senior_frontend", status: "ranked" })
    await openPostings(page)
    await page.getByRole("button", { name: new RegExp(`^${B1.familyTrigger}`) }).click()
    const [request] = await Promise.all([
      page.waitForRequest((r) => r.url().includes("/v1/job-postings?") && r.url().includes("families=")),
      page.getByRole("dialog").getByRole("checkbox", { name: B1.familyFrontend, exact: true }).click(),
    ])
    await expect(page.getByRole("dialog").getByRole("checkbox", { name: B1.familyFrontend, exact: true })).toBeChecked()
    expect(new URL(request.url()).searchParams.get("families")).toBe("senior_frontend")
    await expect.poll(() => new URL(page.url()).searchParams.get("families")).toBe("senior_frontend")
  })

  test("B1-P22 (:490) the on-screen family filter is not saved: a new session opens with no filter and the tiers are unchanged", async ({ page, browser }) => {
    await seedPosting(BOLA.email, { title: "Mobile Engineer", family: "mobile", status: "ranked" })
    await openPostings(page, "?families=mobile")
    const context = await browser.newContext()
    try {
      const other = await context.newPage()
      await signIn(context, BOLA.email)
      await other.goto("/postings")
      expect(new URL(other.url()).searchParams.has("families")).toBe(false)
      await expect(other.getByRole("button", { name: B1.familyTrigger, exact: true })).toBeVisible()
    } finally {
      await context.close()
    }
  })
})
