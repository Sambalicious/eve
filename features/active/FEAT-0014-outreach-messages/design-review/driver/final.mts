import { writeFileSync } from "node:fs"

import { ADA, OUT, WORK, measureSource, outreach, playwright, signIn, sql, stackState } from "./lib.mts"

const log: Record<string, unknown> = {}
const browser = await playwright.chromium.launch()
async function open(app: { id: string }, w: number, h = 900, extra: Record<string, unknown> = {}) {
  const context = await browser.newContext({ viewport: { width: w, height: h }, baseURL: stackState().baseUrl, ...extra })
  await signIn(context, ADA.email)
  const page = await context.newPage()
  await page.goto(`/applications/${app.id}`)
  await page.getByRole("region", { name: "Outreach" }).getByRole("tablist").waitFor({ timeout: 15_000 })
  await page.evaluate(measureSource)
  return { context, page }
}

const widths = async (page: import("playwright-core").Page) =>
  page.evaluate(() => {
    const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")!
    const panel = [...sec.querySelectorAll('[role="tabpanel"]')].find((p) => !p.hasAttribute("hidden") && getComputedStyle(p).display !== "none")!
    const w = (el: Element | null) => (el ? Math.round(el.getBoundingClientRect().width) : null)
    const ch = (() => {
      const c = document.createElement("span")
      const ta = (panel.querySelector("textarea") ?? panel.querySelector("p")) as HTMLElement
      c.style.cssText = `position:absolute;visibility:hidden;font:${getComputedStyle(ta).font};`
      c.textContent = "0".repeat(100)
      document.body.appendChild(c)
      const r = c.getBoundingClientRect().width / 100
      c.remove()
      return r
    })()
    return {
      viewport: innerWidth,
      scrollW: document.documentElement.scrollWidth,
      sectionW: w(sec),
      tablistW: w(sec.querySelector('[role="tablist"]')),
      nameRowW: w(panel.querySelector("form .flex-wrap")),
      textareaW: w(panel.querySelector("textarea")),
      alertW: w(panel.querySelector('[data-slot="alert"]')),
      quoteW: w(panel.querySelector("blockquote")),
      purposeW: w(panel.querySelector("p")),
      textareaCh: panel.querySelector("textarea") ? Math.round((w(panel.querySelector("textarea"))! / ch) * 10) / 10 : null,
      alertCh: panel.querySelector('[data-slot="alert"]') ? Math.round((w(panel.querySelector('[data-slot="alert"]'))! / ch) * 10) / 10 : null,
      cap72chPx: Math.round(ch * 72),
    }
  })

const ready = await outreach.seedOutreach(ADA.email)
const blocked = await outreach.seedOutreach(ADA.email, { blockedIntroduction: "I led frontend teams of more than 20 engineers at several companies and cut load times by half. ".repeat(4).trim() })
for (const w of [1100, 1279]) {
  const a = await open(ready, w)
  log[`ready@${w}`] = await widths(a.page)
  await a.page.evaluate(() => {
    window.scrollTo(0, 0)
    document.querySelectorAll("header").forEach((h) => ((h as HTMLElement).style.position = "static"))
  })
  const section = a.page.locator("section").filter({ has: a.page.getByRole("heading", { name: "Outreach", level: 2 }) }).first()
  const clip = await section.evaluate((el) => {
    const r = el.getBoundingClientRect()
    return { x: Math.max(0, r.x + scrollX - 8), y: r.y + scrollY - 8, width: r.width + 16, height: r.height + 16 }
  })
  if (w === 1100) await a.page.screenshot({ path: `${OUT}/ready-1100.png`, fullPage: true, clip })
  await a.context.close()
  const b = await open(blocked, w)
  await b.page.getByRole("tab", { name: /^Introduction/ }).click()
  await b.page.waitForTimeout(300)
  log[`blocked@${w}`] = await widths(b.page)
  if (w === 1100) {
    await b.page.evaluate(() => {
      window.scrollTo(0, 0)
      document.querySelectorAll("header").forEach((h) => ((h as HTMLElement).style.position = "static"))
    })
    const s2 = b.page.locator("section").filter({ has: b.page.getByRole("heading", { name: "Outreach", level: 2 }) }).first()
    const clip2 = await s2.evaluate((el) => {
      const r = el.getBoundingClientRect()
      return { x: Math.max(0, r.x + scrollX - 8), y: r.y + scrollY - 8, width: r.width + 16, height: r.height + 16 }
    })
    await b.page.screenshot({ path: `${OUT}/blocked-quote-1100.png`, fullPage: true, clip: clip2 })
  }
  await b.context.close()
}

// 320 reflow with the worst-case quote.
{
  const app = await outreach.seedOutreach(ADA.email, { blockedIntroduction: ("I " + "z".repeat(200) + " led teams. ").repeat(2).slice(0, 400) })
  const { context, page } = await open(app, 320, 700, { hasTouch: true, isMobile: true })
  await page.getByRole("tab", { name: /^Introduction/ }).click()
  await page.waitForTimeout(300)
  log["reflow320"] = await page.evaluate(() => ({ scrollW: document.documentElement.scrollWidth, inner: innerWidth, bqOverflow: (() => { const b = document.querySelector("blockquote")!; return b.scrollWidth > b.clientWidth + 1 })(), tabs: [...document.querySelectorAll('[role="tab"]')].map((t) => Math.round(t.getBoundingClientRect().x) + "+" + Math.round(t.getBoundingClientRect().width)) }))
  await context.close()
}

// Rule contrast.
{
  const app = await outreach.seedOutreach(ADA.email, { blockedIntroduction: "I led teams." })
  for (const scheme of ["light", "dark"] as const) {
    const { context, page } = await open(app, 1280, 900, { colorScheme: scheme })
    await page.getByRole("tab", { name: /^Introduction/ }).click()
    log[`rule-${scheme}`] = await page.evaluate(() => {
      const m = (window as unknown as { __m: any }).__m
      const bq = document.querySelector("blockquote")!
      const rule = m.rgba(getComputedStyle(bq).borderLeftColor)
      const bg = m.effectiveBg(bq)
      const pageBg = m.effectiveBg(document.body)
      return { rule, bg, ratioVsNotice: Math.round(m.ratio(rule, bg) * 100) / 100, ratioVsPage: Math.round(m.ratio(rule, pageBg) * 100) / 100, borderColor: getComputedStyle(bq).borderLeftColor }
    })
    await context.close()
  }
}

// Existing blocked-claim quote rule for comparison is a class (border-primary/30); record the computed value from the Documents blocked alert is not reachable here.

// Deletion while inside the section: focus after 2.5 s.
{
  const app = await outreach.seedOutreach(ADA.email)
  const { context, page } = await open(app, 1280)
  const input = page.getByRole("textbox", { name: "Their name" }).first()
  await input.focus()
  await sql("delete from outreach_message where application_id = $1", [app.id])
  await sql("update application set details_deleted_at = now(), details_deleted_by = 'candidate', role_title = null, final_status = state where id = $1", [app.id])
  await page.getByRole("button", { name: /^Write again/ }).first().click()
  await page.getByRole("region", { name: "Outreach" }).waitFor({ state: "detached", timeout: 8000 })
  const samples: unknown[] = []
  for (let i = 0; i < 6; i++) {
    await page.waitForTimeout(500)
    samples.push(await page.evaluate(() => ({ tag: document.activeElement?.tagName, text: (document.activeElement?.textContent || "").trim().slice(0, 30), h1: document.querySelector("h1")?.textContent, h1Focused: document.activeElement === document.querySelector("h1") })))
  }
  log.deletionFocus = samples
  await context.close()
}

await browser.close()
writeFileSync(`${WORK}/final.json`, JSON.stringify(log, null, 1))
console.log(JSON.stringify(log, null, 1))
process.exit(0)
