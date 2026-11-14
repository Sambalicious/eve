import { mkdirSync, writeFileSync } from "node:fs"

import { ADA, OUT, WORK, measure, measureSource, outreach, playwright, signIn, sql, stackState } from "./lib.mts"

mkdirSync(OUT, { recursive: true })
const log: Record<string, unknown> = {}
const browser = await playwright.chromium.launch()

async function open(app: { id: string }, opts: { w: number; h: number; mobile?: boolean; extra?: Record<string, unknown> } = { w: 1280, h: 900 }) {
  const context = await browser.newContext({
    viewport: { width: opts.w, height: opts.h },
    hasTouch: opts.mobile ?? false,
    isMobile: opts.mobile ?? false,
    baseURL: stackState().baseUrl,
    ...(opts.extra ?? {}),
  })
  await context.grantPermissions(["clipboard-read", "clipboard-write"])
  await signIn(context, ADA.email)
  const page = await context.newPage()
  await page.goto(`/applications/${app.id}`)
  await page.getByRole("region", { name: "Outreach" }).waitFor({ timeout: 15_000 })
  await page.evaluate(measureSource)
  return { context, page }
}

const active = (page: import("playwright-core").Page) =>
  page.evaluate(() => {
    const el = document.activeElement as HTMLElement | null
    if (!el) return null
    const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")
    return {
      tag: el.tagName.toLowerCase(),
      role: el.getAttribute("role"),
      name: (el.getAttribute("aria-label") || el.textContent || (el as HTMLInputElement).value || "").trim().replace(/\s+/g, " ").slice(0, 40),
      selected: el.getAttribute("aria-selected"),
      inSection: Boolean(sec && sec.contains(el)),
    }
  })

// A. Keyboard on tabs.
{
  const app = await outreach.seedOutreach(ADA.email)
  const { context, page } = await open(app)
  const region = page.getByRole("region", { name: "Outreach" })
  await region.getByRole("tab", { name: /^Referral/ }).focus()
  const steps: unknown[] = []
  for (const key of ["ArrowRight", "ArrowRight", "ArrowRight", "ArrowLeft", "End", "Home"]) {
    await page.keyboard.press(key)
    await page.waitForTimeout(120)
    const shown = await page.evaluate(() => {
      const p = [...document.querySelectorAll('[role="tabpanel"]')].find((x) => !x.hasAttribute("hidden") && getComputedStyle(x).display !== "none")
      return p?.getAttribute("aria-label")
    })
    steps.push({ key, focus: await active(page), panel: shown })
  }
  log.keyboardTabs = steps
  // Tab order through the Ready panel.
  await region.getByRole("tab", { name: /^Referral/ }).focus()
  const order: unknown[] = []
  for (let i = 0; i < 12; i++) {
    await page.keyboard.press("Tab")
    const a = await active(page)
    order.push(a)
    if (a && !(a as { inSection: boolean }).inSection) break
  }
  log.tabOrderReady = order
  await context.close()
}

// B. Tab order with a blocked quote + earlier text; quote is not a stop.
{
  const app = await outreach.seedOutreach(ADA.email)
  await sql("update outreach_message set last_failure = 'blocked', first_failed_sentence = $2 where application_id = $1 and kind = 'referral_request'", [app.id, "I have led frontend teams of more than 20 engineers."])
  const { context, page } = await open(app)
  const region = page.getByRole("region", { name: "Outreach" })
  await region.getByRole("tab", { name: /^Referral/ }).focus()
  const order: unknown[] = []
  for (let i = 0; i < 12; i++) {
    await page.keyboard.press("Tab")
    const a = await active(page)
    order.push(a)
    if (a && !(a as { inSection: boolean }).inSection) break
  }
  log.tabOrderBlockedEarlier = order
  // Reading order: accessibility tree of the notice (aria snapshot).
  log.ariaSnapshotBlockedEarlier = await region.getByRole("tabpanel", { name: /^Referral/ }).ariaSnapshot()
  await context.close()
}

// C. Write press: focus survival, announcement, notice (real stack, no provider key).
{
  const app = await outreach.seedOutreach(ADA.email)
  const { context, page } = await open(app)
  const region = page.getByRole("region", { name: "Outreach" })
  const button = region.getByRole("button", { name: /^Write again/ })
  await button.focus()
  await page.evaluate(() => {
    const live = document.querySelector("[data-slot=outreach-live]")!
    ;(window as unknown as { __live: string[] }).__live = []
    new MutationObserver(() => (window as unknown as { __live: string[] }).__live.push(live.textContent ?? "")).observe(live, { childList: true, subtree: true, characterData: true, attributes: true })
  })
  await page.keyboard.press("Enter")
  const samples: unknown[] = []
  for (let i = 0; i < 24; i++) {
    await page.waitForTimeout(250)
    samples.push(
      await page.evaluate(() => {
        const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")!
        const a = document.activeElement as HTMLElement
        const w = [...sec.querySelectorAll("button")].find((b) => /^(Write|Writing)/.test(b.textContent || ""))
        return {
          t: Date.now() % 100000,
          focus: (a.textContent || a.tagName).trim().slice(0, 30),
          button: w?.textContent,
          ad: w?.getAttribute("aria-disabled"),
          status: [...sec.querySelectorAll("[role=status]")].map((s) => (s.textContent || "").trim().slice(0, 60)),
          notice: (sec.querySelector('[data-slot="alert"]')?.textContent || "").trim().slice(0, 140),
          live: sec.querySelector("[data-slot=outreach-live]")?.textContent,
          liveRole: sec.querySelector("[data-slot=outreach-live]")?.getAttribute("role"),
        }
      })
    )
  }
  // Collapse identical consecutive samples.
  const collapsed = samples.filter((s, i) => i === 0 || JSON.stringify({ ...(s as object), t: 0 }) !== JSON.stringify({ ...(samples[i - 1] as object), t: 0 }))
  log.writeFlow = collapsed
  log.writeLiveMutations = await page.evaluate(() => (window as unknown as { __live: string[] }).__live)
  await page.evaluate(() => {
    window.scrollTo(0, 0)
    document.querySelectorAll("header").forEach((h) => ((h as HTMLElement).style.position = "static"))
  })
  const section = page.locator("section").filter({ has: page.getByRole("heading", { name: "Outreach", level: 2 }) }).first()
  const clip = await section.evaluate((el) => {
    const r = el.getBoundingClientRect()
    return { x: Math.max(0, r.x + scrollX - 8), y: r.y + scrollY - 8, width: r.width + 16, height: r.height + 16 }
  })
  await page.screenshot({ path: `${OUT}/write-pressed-not-configured-1280.png`, fullPage: true, clip })
  await context.close()
}

// D. A blocked Run arrives while the page is open: what is announced, does focus or scroll move.
{
  const app = await outreach.seedOutreach(ADA.email, { introduction: null })
  await sql("update outreach_message set run_status = 'running', run_id = gen_random_uuid(), run_started_at = now() where application_id = $1 and kind = 'introduction'", [app.id])
  const { context, page } = await open(app)
  const region = page.getByRole("region", { name: "Outreach" })
  await region.getByRole("tab", { name: /^Introduction/ }).click()
  await region.getByRole("tab", { name: /^Referral/ }).click() // sit on another tab, as the spec describes
  await region.getByRole("tab", { name: /^Referral/ }).focus()
  await page.evaluate(() => {
    const live = document.querySelector("[data-slot=outreach-live]")!
    ;(window as unknown as { __live: string[] }).__live = []
    new MutationObserver(() => (window as unknown as { __live: string[] }).__live.push(live.textContent ?? "")).observe(live, { childList: true, subtree: true, characterData: true })
  })
  const before = { focus: await active(page), scrollY: await page.evaluate(() => scrollY) }
  const QUOTE = "I have led frontend teams of more than 20 engineers at several companies."
  await sql("update outreach_message set run_status = 'idle', run_id = null, run_started_at = null, last_failure = 'blocked', first_failed_sentence = $2 where application_id = $1 and kind = 'introduction'", [app.id, QUOTE])
  let arrived: number | null = null
  const t0 = Date.now()
  while (Date.now() - t0 < 25_000) {
    const n = await page.evaluate(() => document.querySelectorAll("blockquote").length)
    if (n > 0) {
      arrived = Date.now() - t0
      break
    }
    await page.waitForTimeout(250)
  }
  await page.waitForTimeout(800)
  log.blockedArrival = {
    arrivedAfterMs: arrived,
    liveMutations: await page.evaluate(() => (window as unknown as { __live: string[] }).__live),
    liveNow: await page.evaluate(() => ({ text: document.querySelector("[data-slot=outreach-live]")?.textContent, role: document.querySelector("[data-slot=outreach-live]")?.getAttribute("role") })),
    liveContainsQuote: await page.evaluate((q) => (document.querySelector("[data-slot=outreach-live]")?.textContent ?? "").includes(q.slice(0, 20)), QUOTE),
    before,
    after: { focus: await active(page), scrollY: await page.evaluate(() => scrollY) },
    tabs: await page.evaluate(() => [...document.querySelectorAll('[role="tab"]')].map((t) => (t.textContent || "").trim())),
  }
  await context.close()
}

// E. Details deleted while open.
{
  const app = await outreach.seedOutreach(ADA.email)
  const { context, page } = await open(app)
  const region = page.getByRole("region", { name: "Outreach" })
  await region.getByRole("textbox", { name: "Their name" }).first().focus()
  await sql("delete from outreach_message where application_id = $1", [app.id])
  await sql("update application set details_deleted_at = now(), details_deleted_by = 'candidate', role_title = null, final_status = state where id = $1", [app.id])
  await page.evaluate(() => {
    window.dispatchEvent(new Event("focus"))
    document.dispatchEvent(new Event("visibilitychange"))
  })
  let gone = await page.getByRole("region", { name: "Outreach" }).waitFor({ state: "detached", timeout: 6000 }).then(() => true, () => false)
  let how = "focus event"
  if (!gone) {
    how = "write press"
    await page.getByRole("button", { name: /^Write/ }).first().click().catch(() => undefined)
    gone = await page.getByRole("region", { name: "Outreach" }).waitFor({ state: "detached", timeout: 8000 }).then(() => true, () => false)
  }
  await page.waitForTimeout(500)
  log.detailsDeletedWhileOpen = {
    how,
    sectionGone: gone,
    focus: await page.evaluate(() => ({ tag: document.activeElement?.tagName, text: (document.activeElement?.textContent || "").trim().slice(0, 60), tabindex: document.activeElement?.getAttribute("tabindex") })),
    outreachTextAnywhere: await page.evaluate(() => /Outreach|Referral request|Write again/.test(document.body.innerText)),
    h1: await page.evaluate(() => document.querySelector("h1")?.textContent),
  }
  await context.close()
}

// F. 768px: 72ch caps, no horizontal scroll.
for (const [name, seed] of [
  ["ready", () => outreach.seedOutreach(ADA.email)],
  ["blocked-quote-long", () => outreach.seedOutreach(ADA.email, { blockedIntroduction: "I ".repeat(150).trim() + " " + "y".repeat(90) })],
] as const) {
  const app = await seed()
  const { context, page } = await open(app, { w: 768, h: 1024 })
  const region = page.getByRole("region", { name: "Outreach" })
  if (name !== "ready") await region.getByRole("tab", { name: /^Introduction/ }).click()
  await page.waitForTimeout(300)
  const m = await page.evaluate(() => {
    const px = (el: Element | null) => (el ? Math.round(el.getBoundingClientRect().width) : null)
    const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")!
    const panel = [...sec.querySelectorAll('[role="tabpanel"]')].find((p) => getComputedStyle(p).display !== "none")!
    const ta = panel.querySelector("textarea")
    const alert = panel.querySelector('[data-slot="alert"]')
    const bq = panel.querySelector("blockquote")
    const ch = (el: Element | null) => {
      if (!el) return null
      const cs = getComputedStyle(el)
      const c = document.createElement("span")
      c.style.cssText = `position:absolute;visibility:hidden;font:${cs.font};`
      c.textContent = "0".repeat(100)
      document.body.appendChild(c)
      const w = c.getBoundingClientRect().width / 100
      c.remove()
      return Math.round((el.getBoundingClientRect().width / w) * 10) / 10
    }
    return {
      viewport: innerWidth,
      scrollW: document.documentElement.scrollWidth,
      sectionW: px(sec),
      tablistW: px(sec.querySelector('[role="tablist"]')),
      nameRowW: px(panel.querySelector("form .flex-wrap")),
      textareaW: px(ta),
      textareaCh: ch(ta),
      alertW: px(alert),
      alertCh: ch(alert),
      quoteW: px(bq),
      quoteH: bq ? Math.round(bq.getBoundingClientRect().height) : null,
      purposeW: px(panel.querySelector("p")),
      descriptionW: px(sec.querySelector("h2")?.parentElement?.querySelector("p") ?? null),
      copyRow: [...panel.querySelectorAll("button, a")].filter((b) => /^(Copy|Open in email)/.test(b.textContent || "")).map((b) => Math.round(b.getBoundingClientRect().y)),
    }
  })
  log[`w768-${name}`] = m
  await page.evaluate(() => {
    window.scrollTo(0, 0)
    document.querySelectorAll("header").forEach((h) => ((h as HTMLElement).style.position = "static"))
  })
  const section = page.locator("section").filter({ has: page.getByRole("heading", { name: "Outreach", level: 2 }) }).first()
  const clip = await section.evaluate((el) => {
    const r = el.getBoundingClientRect()
    return { x: Math.max(0, r.x + scrollX - 8), y: r.y + scrollY - 8, width: Math.min(r.width + 16, document.documentElement.clientWidth), height: r.height + 16 }
  })
  await page.screenshot({ path: `${OUT}/${name}-768.png`, fullPage: true, clip })
  await context.close()
}

// G. Themes and media features: contrast of the blocked notice, meta and tabs.
{
  const app = await outreach.seedOutreach(ADA.email)
  await sql("update outreach_message set last_failure = 'blocked', first_failed_sentence = $2 where application_id = $1 and kind = 'referral_request'", [app.id, "I have led frontend teams of more than 20 engineers."])
  for (const [label, extra, setup] of [
    ["dark", { colorScheme: "dark" as const }, undefined],
    ["contrast-more", { contrast: "more" as const }, undefined],
    ["forced-colors", { forcedColors: "active" as const }, undefined],
    ["reduced-motion", { reducedMotion: "reduce" as const }, undefined],
  ] as const) {
    const { context, page } = await open(app, { w: 375, h: 812, mobile: true, extra: { ...extra } })
    void setup
    const htmlClass = await page.evaluate(() => document.documentElement.className + "|" + getComputedStyle(document.documentElement).colorScheme)
    const result = await page.evaluate(() => {
      const m = (window as unknown as { __m: any }).__m
      const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")!
      const get = (sel: string) => sec.querySelector(sel) as HTMLElement | null
      const pick = (name: string, el: HTMLElement | null) => (el ? { name, ...m.contrast(el) } : { name, missing: true })
      const ta = get("textarea")
      return {
        h2: pick("h2", get("h2")),
        purpose: pick("purpose", get('[role="tabpanel"]:not([hidden]) p')),
        tabSelected: pick("tab selected", get('[role="tab"][aria-selected="true"]')),
        tabInactive: pick("tab inactive", get('[role="tab"][aria-selected="false"]')),
        textarea: pick("textarea", ta),
        textareaBorder: ta ? getComputedStyle(ta).borderTopWidth + " " + getComputedStyle(ta).borderTopStyle + " " + getComputedStyle(ta).borderTopColor : null,
        meta: pick("meta", [...sec.querySelectorAll("p")].find((p) => /characters/.test(p.textContent || "")) as HTMLElement),
        cause: pick("cause", get('[data-slot="alert-title"]')),
        quote: pick("quote", get("blockquote")),
        quoteRule: get("blockquote") ? getComputedStyle(get("blockquote")!).borderLeftWidth + " " + getComputedStyle(get("blockquote")!).borderLeftStyle + " " + getComputedStyle(get("blockquote")!).borderLeftColor : null,
        label: pick("label", get("blockquote")?.previousElementSibling as HTMLElement),
        earlierKept: pick("earlierKept", get('[data-slot="alert-description"] > p:last-child')),
        warningIcon: (() => { const i = get('[data-slot="alert"] svg'); return i ? getComputedStyle(i).color : null })(),
        spinnerAnim: get("svg.animate-spin") ? getComputedStyle(get("svg.animate-spin")!).animationName : "no spinner in this state",
        alertBg: getComputedStyle(get('[data-slot="alert"]')!).backgroundColor,
      }
    })
    log[`media-${label}`] = { htmlClass, ...result }
    await page.evaluate(() => {
      window.scrollTo(0, 0)
      document.querySelectorAll("header").forEach((h) => ((h as HTMLElement).style.position = "static"))
    })
    const section = page.locator("section").filter({ has: page.getByRole("heading", { name: "Outreach", level: 2 }) }).first()
    const clip = await section.evaluate((el) => {
      const r = el.getBoundingClientRect()
      return { x: 0, y: r.y + scrollY - 8, width: document.documentElement.clientWidth, height: r.height + 16 }
    })
    await page.screenshot({ path: `${OUT}/blocked-quote-earlier-375-${label}.png`, fullPage: true, clip })
    await context.close()
  }
  // Reduced motion with a Run in flight.
  const running = await outreach.seedOutreach(ADA.email)
  await sql("update outreach_message set run_status = 'running', run_id = gen_random_uuid(), run_started_at = now() where application_id = $1 and kind = 'referral_request'", [running.id])
  for (const reduced of [true, false]) {
    const { context, page } = await open(running, { w: 1280, h: 900, extra: { reducedMotion: reduced ? "reduce" : "no-preference" } })
    log[`spinner-${reduced ? "reduced" : "normal"}`] = await page.evaluate(() => [...document.querySelectorAll("svg.animate-spin, svg[class*=animate-spin]")].map((s) => getComputedStyle(s).animationName))
    await context.close()
  }
}

// H. Name save: announcement, greeting changes, no spinner beyond the button.
{
  const app = await outreach.seedOutreach(ADA.email)
  const { context, page } = await open(app)
  const region = page.getByRole("region", { name: "Outreach" })
  const input = region.getByRole("textbox", { name: "Their name" }).first()
  await input.fill("Amar")
  await page.keyboard.press("Enter")
  await page.waitForTimeout(900)
  log.nameSave = {
    live: await page.evaluate(() => document.querySelector("[data-slot=outreach-live]")?.textContent),
    textStart: await region.getByRole("textbox", { name: /^Text of the referral request/ }).inputValue().then((v) => v.slice(0, 20)),
    saveAriaDisabled: await region.getByRole("button", { name: "Save name" }).first().getAttribute("aria-disabled"),
    unsavedHintPresent: await page.getByText("Name not saved.").count(),
    focus: await active(page),
  }
  await input.fill("")
  await page.keyboard.press("Enter")
  await page.waitForTimeout(900)
  log.nameClear = {
    live: await page.evaluate(() => document.querySelector("[data-slot=outreach-live]")?.textContent),
    textStart: await region.getByRole("textbox", { name: /^Text of the referral request/ }).inputValue().then((v) => v.slice(0, 20)),
  }
  await context.close()
}

// I. Copy refused path.
{
  const app = await outreach.seedOutreach(ADA.email)
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 }, baseURL: stackState().baseUrl })
  await signIn(context, ADA.email)
  const page = await context.newPage()
  await page.addInitScript(() => Object.defineProperty(navigator, "clipboard", { value: { writeText: () => Promise.reject(new Error("denied")) } }))
  await page.goto(`/applications/${app.id}`)
  const region = page.getByRole("region", { name: "Outreach" })
  await region.waitFor()
  await region.getByRole("button", { name: /^Copy/ }).click()
  await page.waitForTimeout(500)
  log.copyRefused = await page.evaluate(() => {
    const a = document.activeElement as HTMLTextAreaElement
    return {
      alert: [...document.querySelectorAll("[role=alert]")].map((x) => x.textContent),
      focusTag: a.tagName,
      focusName: a.getAttribute("aria-label"),
      selected: a.tagName === "TEXTAREA" ? a.selectionEnd - a.selectionStart === a.value.length : null,
      copiedShown: /Copied/.test(document.body.innerText),
    }
  })
  await page.evaluate(() => {
    window.scrollTo(0, 0)
    document.querySelectorAll("header").forEach((h) => ((h as HTMLElement).style.position = "static"))
  })
  const section = page.locator("section").filter({ has: page.getByRole("heading", { name: "Outreach", level: 2 }) }).first()
  const clip = await section.evaluate((el) => {
    const r = el.getBoundingClientRect()
    return { x: Math.max(0, r.x + scrollX - 8), y: r.y + scrollY - 8, width: r.width + 16, height: r.height + 16 }
  })
  await page.screenshot({ path: `${OUT}/copy-refused-1280.png`, fullPage: true, clip })
  await context.close()
}

await browser.close()
writeFileSync(`${WORK}/interact.json`, JSON.stringify(log, null, 1))
console.log("wrote interact.json")
process.exit(0)
