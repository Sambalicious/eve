import { mkdirSync, writeFileSync } from "node:fs"

import { ADA, OUT, WORK, measure, measureSource, outreach, playwright, signIn, sql, stackState } from "./lib.mts"

mkdirSync(OUT, { recursive: true })
const only = process.argv[2]?.split(",")

const REAL_QUOTE = "I have led frontend teams of more than 20 engineers at several companies and reduced load times by half."
const LONG_TOKEN = "x".repeat(120)
const LONG_QUOTE = (
  "I architected and shipped a company-wide design system used by 40 teams, " +
  `migrated ${LONG_TOKEN} to a new build tool, and mentored a group of engineers across three time zones while also running weekly reading groups and writing most of the internal documentation that new hires still use today, ` +
  "which made onboarding about twice as fast and removed a lot of repeated questions from the support channel and the main chat room for the whole department."
).slice(0, 400)
const TOKEN_QUOTE = "I led the {role_phrase} team at Brightwave Ltd."

type Seeded = Awaited<ReturnType<typeof outreach.seedOutreach>>
type Scenario = {
  name: string
  tab?: string
  fullPage?: boolean
  seed: () => Promise<Seeded>
  act?: (page: import("playwright-core").Page, app: Seeded) => Promise<void>
  after?: () => Promise<void>
}

const clearName = (app: Seeded) => sql("update outreach_message set reader_name = null where application_id = $1", [app.id])
const setRows = (app: Seeded, kind: string, set: string, params: unknown[] = []) =>
  sql(`update outreach_message set ${set} where application_id = $1 and kind = $2`, [app.id, kind, ...params])
const pause = (flag: "global_paused" | "cost_paused", on: boolean) => sql(`update control_state set ${flag} = $1`, [on])

const scenarios: Scenario[] = [
  {
    name: "empty",
    seed: async () => {
      const app = await outreach.seedOutreach(ADA.email, { referral: null, introduction: null, note: null })
      await clearName(app)
      return app
    },
  },
  {
    name: "writing-no-earlier",
    tab: "Introduction",
    seed: async () => {
      const app = await outreach.seedOutreach(ADA.email, { referral: null, introduction: null, note: null })
      await clearName(app)
      await setRows(app, "introduction", "run_status = 'running', run_id = gen_random_uuid(), run_started_at = now()")
      return app
    },
  },
  {
    name: "writing-earlier",
    seed: async () => {
      const app = await outreach.seedOutreach(ADA.email)
      await setRows(app, "referral_request", "run_status = 'running', run_id = gen_random_uuid(), run_started_at = now()")
      return app
    },
  },
  { name: "ready", fullPage: true, seed: () => outreach.seedOutreach(ADA.email) },
  {
    name: "copied",
    seed: () => outreach.seedOutreach(ADA.email),
    act: async (page) => {
      await page.bringToFront()
      await page.getByRole("button", { name: /^Copy/ }).click()
      await page.waitForTimeout(600)
      console.log("copy outcome:", await page.evaluate(() => ({
        button: [...document.querySelectorAll("button")].filter((b) => /Cop/.test(b.textContent || "")).map((b) => b.textContent),
        alerts: [...document.querySelectorAll("[role=alert]")].map((a) => a.textContent),
        live: document.querySelector("[data-slot=outreach-live]")?.textContent,
        clip: typeof navigator.clipboard,
        secure: window.isSecureContext,
      })))
    },
  },
  { name: "blocked-quote", tab: "Introduction", fullPage: true, seed: () => outreach.seedOutreach(ADA.email, { blockedIntroduction: REAL_QUOTE }) },
  {
    name: "blocked-quote-earlier",
    seed: async () => {
      const app = await outreach.seedOutreach(ADA.email)
      await setRows(app, "referral_request", "last_failure = 'blocked', first_failed_sentence = $3", [REAL_QUOTE])
      return app
    },
  },
  { name: "blocked-quote-long", tab: "Introduction", seed: () => outreach.seedOutreach(ADA.email, { blockedIntroduction: LONG_QUOTE }) },
  { name: "blocked-quote-hostile", tab: "Introduction", seed: () => outreach.seedOutreach(ADA.email, { blockedIntroduction: outreach.QUOTE }) },
  { name: "blocked-token", tab: "Introduction", fullPage: true, seed: () => outreach.seedOutreach(ADA.email, { blockedIntroduction: TOKEN_QUOTE }) },
  {
    name: "blocked-no-sentence",
    tab: "Introduction",
    seed: async () => {
      const app = await outreach.seedOutreach(ADA.email, { blockedIntroduction: "x" })
      await setRows(app, "introduction", "first_failed_sentence = null")
      return app
    },
  },
  {
    name: "paused",
    fullPage: true,
    seed: async () => {
      await pause("global_paused", true)
      return outreach.seedOutreach(ADA.email)
    },
    after: () => pause("global_paused", false),
  },
  {
    name: "paused-blocked-stored",
    tab: "Introduction",
    seed: async () => {
      await pause("global_paused", true)
      return outreach.seedOutreach(ADA.email, { blockedIntroduction: REAL_QUOTE })
    },
    after: () => pause("global_paused", false),
  },
  {
    name: "paused-cost",
    seed: async () => {
      await sql("update control_state set cost_paused = true, cost_paused_at = now(), cost_paused_month = date_trunc('month', now())::date, cost_pause_cleared_at = null")
      return outreach.seedOutreach(ADA.email)
    },
    after: () => sql("update control_state set cost_paused = false, cost_paused_at = null, cost_paused_month = null"),
  },
  {
    name: "name-unsaved",
    seed: () => outreach.seedOutreach(ADA.email),
    act: async (page) => {
      const input = page.getByRole("textbox", { name: "Their name" }).first()
      await input.fill("Amar")
      await input.blur()
    },
  },
  {
    name: "name-unsaved-empty",
    seed: async () => {
      const app = await outreach.seedOutreach(ADA.email, { referral: null, introduction: null, note: null })
      await clearName(app)
      return app
    },
    act: async (page) => {
      await page.getByRole("textbox", { name: "Their name" }).first().fill("Amara")
    },
  },
  {
    name: "name-refused",
    seed: () => outreach.seedOutreach(ADA.email),
    act: async (page) => {
      const input = page.getByRole("textbox", { name: "Their name" }).first()
      await input.fill("amara@example.com")
      await page.getByRole("button", { name: "Save name" }).first().click()
      await page.getByRole("alert").first().waitFor()
    },
  },
  {
    name: "failed-earlier",
    seed: async () => {
      const app = await outreach.seedOutreach(ADA.email)
      await setRows(app, "referral_request", "last_failure = 'provider_error'")
      return app
    },
  },
  {
    name: "stale",
    seed: async () => {
      const app = await outreach.seedOutreach(ADA.email)
      await sql("update career_profile_version set version = 2 where status = 'approved' and candidate_id = (select candidate_id from application where id = $1)", [app.id])
      return app
    },
    after: () => sql("update career_profile_version set version = 1 where status = 'approved'").then(() => undefined),
  },
]

scenarios.push({
  name: "details-deleted",
  fullPage: true,
  seed: async () => {
    const app = await outreach.seedOutreach(ADA.email)
    await sql("delete from outreach_message where application_id = $1", [app.id])
    await sql("update application set details_deleted_at = now(), details_deleted_by = 'candidate', role_title = null, final_status = state where id = $1", [app.id])
    return app
  },
})

const viewports = [
  { name: "375", viewport: { width: 375, height: 812 }, mobile: true },
  { name: "1280", viewport: { width: 1280, height: 900 }, mobile: false },
]

const browser = await playwright.chromium.launch()
const results: Record<string, unknown> = {}

for (const scenario of scenarios) {
  if (only && !only.includes(scenario.name)) continue
  const app = await scenario.seed()
  for (const vp of viewports) {
    const context = await browser.newContext({
      viewport: vp.viewport,
      hasTouch: vp.mobile,
      isMobile: vp.mobile,
      deviceScaleFactor: vp.mobile ? 2 : 1,
      baseURL: stackState().baseUrl,
    })
    await context.grantPermissions(["clipboard-read", "clipboard-write"])
    await signIn(context, ADA.email)
    const page = await context.newPage()
    await page.goto(`/applications/${app.id}`)
    const region = page.getByRole("region", { name: "Outreach" })
    const present = await region.waitFor({ timeout: 15_000 }).then(() => true, () => false)
    if (present) {
      if (scenario.tab) await region.getByRole("tab", { name: new RegExp(`^${scenario.tab}`) }).click()
      await scenario.act?.(page, app)
      await page.waitForTimeout(400)
    } else {
      await page.waitForTimeout(1500)
    }
    await page.evaluate(measureSource)
    const data = await measure(page)
    const key = `${scenario.name}@${vp.name}`
    results[key] = data
    const section = page.locator("section").filter({ has: page.getByRole("heading", { name: "Outreach", level: 2 }) }).first()
    if (present) {
      await page.evaluate(() => {
        window.scrollTo(0, 0)
        document.querySelectorAll("header").forEach((h) => ((h as HTMLElement).style.position = "static"))
      })
      const clip = await section.evaluate((el) => {
        const r = el.getBoundingClientRect()
        return { x: Math.max(0, r.x + scrollX - 8), y: r.y + scrollY - 8, width: Math.min(r.width + 16, document.documentElement.clientWidth), height: r.height + 16 }
      })
      await page.screenshot({ path: `${OUT}/${scenario.name}-${vp.name}.png`, fullPage: true, clip })
    }
    if (scenario.fullPage || !present) await page.screenshot({ path: `${OUT}/${scenario.name}-${vp.name}-page.png`, fullPage: true })
    await context.close()
  }
  await scenario.after?.()
}

await browser.close()
const file = `${WORK}/measure${only ? "-" + only.join("_") : ""}.json`
writeFileSync(file, JSON.stringify(results, null, 1))
console.log("wrote", file)
process.exit(0)
