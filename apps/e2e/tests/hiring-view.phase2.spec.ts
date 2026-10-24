import { expect, test } from "@playwright/test"

import { COPY, PLACEHOLDER_PATTERN } from "../support/copy.ts"
import { expireSession, setJobCriteriaTerms, signIn } from "../support/db.ts"
import { HiringPage } from "../support/hiring-page.ts"
import { ADA } from "../support/stack.ts"

/**
 * EPIC-0007 Phase 2, hiring-view.feature r2 (@phase2 scenarios that the browser
 * can exercise). Ship state: Phase 2 alone (D3), so the Hiring view holds only
 * "Check this job" with C-HP-CHECK-HELP-SOLO.
 */
test.describe("Hiring view frame (Phase 2)", () => {
  test.beforeEach(async ({ context }) => {
    await signIn(context, ADA.email)
  })

  test("HV-01 the Stack posts page offers two views, \"Stack posts\" and \"Hiring\", Stack posts selected", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open(null)
    await expect(hiring.tablist()).toBeVisible()
    await expect(hiring.tablist().getByRole("tab")).toHaveText([COPY.viewStack, COPY.viewHiring])
    await expect(hiring.tab(COPY.viewStack)).toHaveAttribute("aria-selected", "true")
    await expect(hiring.tab(COPY.viewHiring)).toHaveAttribute("aria-selected", "false")
  })

  test("HV-02 choosing \"Hiring\" puts view=hiring in the URL and shows the Hiring view", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open(null)
    await hiring.tab(COPY.viewHiring).click()
    await expect(page).toHaveURL(/[?&]view=hiring(&|$)/)
    await expect(hiring.checkSection()).toBeVisible()
  })

  test("HV-03 opening ?view=hiring shows the Hiring view directly with the Hiring tab selected", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open("hiring")
    await expect(hiring.tab(COPY.viewHiring)).toHaveAttribute("aria-selected", "true")
    await expect(hiring.checkSection()).toBeVisible()
    await expect(page).toHaveTitle(new RegExp(`^${COPY.docTitleHiring}`))
  })

  test("HV-04 the view choice is not saved: the sidebar entry in a new tab opens Stack posts", async ({ page, context }) => {
    const hiring = new HiringPage(page)
    await hiring.open("hiring")
    await expect(hiring.checkSection()).toBeVisible()
    const second = await context.newPage()
    await second.goto("/dashboard")
    await second.getByRole("link", { name: COPY.viewStack, exact: true }).first().click()
    await expect(second).toHaveURL(/\/stack-posts$/)
    const other = new HiringPage(second)
    await expect(other.tab(COPY.viewStack)).toHaveAttribute("aria-selected", "true")
    await expect(other.checkSection()).toHaveCount(0)
  })

  test("HV-05 browser back returns from the Hiring view to the Stack posts view", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open(null)
    await hiring.tab(COPY.viewHiring).click()
    await expect(hiring.checkSection()).toBeVisible()
    await page.goBack()
    await expect(page).not.toHaveURL(/view=hiring/)
    await expect(hiring.tab(COPY.viewStack)).toHaveAttribute("aria-selected", "true")
    await expect(hiring.heading(COPY.stackLinksTitle)).toBeVisible()
  })

  test("HV-06 the sidebar keeps one \"Stack posts\" entry and has no \"Hiring\" entry", async ({ page }) => {
    await page.goto("/stack-posts")
    const nav = page.getByRole("navigation").first()
    await expect(page.getByRole("link", { name: COPY.viewStack, exact: true })).toHaveCount(1)
    await expect(nav.getByRole("link", { name: COPY.viewHiring, exact: true })).toHaveCount(0)
  })

  test("HV-07 the Stack posts view is unchanged: Search links, Alert feeds, Posts in order and no Hiring section", async ({ page }) => {
    await setJobCriteriaTerms(ADA.email, ["React"], ["TypeScript"])
    const hiring = new HiringPage(page)
    await hiring.open(null)
    const headings = page.getByRole("heading", { level: 2 })
    await expect(headings).toHaveText([COPY.stackLinksTitle, COPY.stackFeedsTitle, COPY.stackPostsTitle])
    await expect(page.getByRole("link", { name: /LinkedIn posts/ }).first()).toBeVisible()
    for (const title of [COPY.checkTitle, COPY.hiringLinksTitle, COPY.hiringFeedsTitle, COPY.hiringPostsTitle]) {
      await expect(hiring.heading(title)).toHaveCount(0)
    }
  })

  for (const value of ["", "stack", "jobs", "HIRING", "hiring ", "<script>x</script>"]) {
    test(`HV-08 view=${JSON.stringify(value)} shows the Stack posts view with no error`, async ({ page }) => {
      const hiring = new HiringPage(page)
      await hiring.open(value)
      await expect(hiring.heading(COPY.stackLinksTitle)).toBeVisible()
      await expect(hiring.tab(COPY.viewStack)).toHaveAttribute("aria-selected", "true")
      await expect(hiring.checkSection()).toHaveCount(0)
      await expect(page.getByRole("alert")).toHaveCount(0)
    })
  }

  test("HV-09 with Phase 2 alone the only section is \"Check this job\", with no placeholder", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open("hiring")
    await expect(hiring.checkSection()).toBeVisible()
    const panel = page.getByRole("tabpanel", { name: COPY.viewHiring })
    await expect(panel.getByRole("heading", { level: 2 })).toHaveText([COPY.checkTitle])
    for (const title of [COPY.hiringLinksTitle, COPY.hiringFeedsTitle, COPY.hiringPostsTitle]) {
      await expect(hiring.heading(title)).toHaveCount(0)
    }
    await expect(panel).not.toContainText(PLACEHOLDER_PATTERN)
  })

  test("HV-10 with Phase 2 alone the help text is C-HP-CHECK-HELP-SOLO and no C-HP-HINT note is shown", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open("hiring")
    await expect(hiring.checkSection().getByText(COPY.checkHelpSolo, { exact: true })).toBeVisible()
    await expect(page.getByText(COPY.checkHelp, { exact: true })).toHaveCount(0)
    await expect(page.getByText(COPY.hint, { exact: true })).toHaveCount(0)
  })

  test("HV-11 two tabs can show different views at the same time", async ({ page, context }) => {
    const a = new HiringPage(page)
    await a.open(null)
    const b = new HiringPage(await context.newPage())
    await b.open("hiring")
    await expect(b.checkSection()).toBeVisible()
    await expect(a.heading(COPY.stackLinksTitle)).toBeVisible()
    await expect(a.checkSection()).toHaveCount(0)
  })

  test("HV-12 a field validation error is linked to the field and announced", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open("hiring")
    await hiring.submitButton().click()
    const error = hiring.checkSection().getByRole("alert").filter({ hasText: COPY.linkEmpty })
    await expect(error).toBeVisible()
    await expect(hiring.urlField()).toHaveAccessibleDescription(new RegExp(COPY.linkEmpty.replace(".", "\\.")))
    await expect(hiring.urlField()).toHaveAttribute("aria-invalid", "true")
  })

  test("HV-13 the Check this job controls are keyboard operable and named", async ({ page }) => {
    const hiring = new HiringPage(page)
    await hiring.open("hiring")
    await hiring.urlField().focus()
    await expect(hiring.urlField()).toBeFocused()
    await page.keyboard.press("Tab")
    await expect(hiring.submitButton()).toBeFocused()
    await page.keyboard.press("Enter")
    await expect(hiring.checkSection().getByText(COPY.linkEmpty, { exact: true })).toBeVisible()
  })
})

test.describe("Hiring view permission (Phase 2)", () => {
  test("HV-P1 a visitor who is not signed in is sent to sign in from ?view=hiring", async ({ page }) => {
    await page.goto("/stack-posts?view=hiring")
    await expect(page).toHaveURL(/\/sign-in\?/)
    expect(new URL(page.url()).searchParams.get("next")).toBe("/stack-posts?view=hiring")
    await expect(page.getByRole("region", { name: COPY.checkTitle })).toHaveCount(0)
  })

  test("HV-P2 an expired session is sent to sign in again with view=hiring kept as the return path", async ({ page, context }) => {
    const session = await signIn(context, ADA.email)
    await expireSession(session)
    await page.goto("/stack-posts?view=hiring")
    await expect(page).toHaveURL(/\/sign-in\?/)
    const params = new URL(page.url()).searchParams
    expect(params.get("next")).toBe("/stack-posts?view=hiring")
    // No reason=expired check: hiring-view.feature:120 does not require it, and it races under concurrent 401s (QA-A-01, pre-existing).
  })
})
