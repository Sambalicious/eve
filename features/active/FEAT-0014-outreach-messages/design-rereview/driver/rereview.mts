import { mkdirSync, writeFileSync } from "node:fs"

import { ADA, OUT, WORK, measureSource, outreach, playwright, signIn, sql, stackState } from "./lib.mts"

mkdirSync(`${OUT}/data`, { recursive: true })
const only = process.argv[2]?.split(",")
const want = (name: string) => !only || only.includes(name)

type Page = import("playwright-core").Page
type Seeded = Awaited<ReturnType<typeof outreach.seedOutreach>>

const REAL_QUOTE = "I have led frontend teams of more than 20 engineers at several companies and reduced load times by half."
const WIDTHS = [
  { w: 320, h: 700, mobile: true },
  { w: 375, h: 812, mobile: true },
  { w: 1280, h: 900, mobile: false },
]

const browser = await playwright.chromium.launch()

async function open(app: { id: string }, vp: { w: number; h: number; mobile: boolean }, extra: Record<string, unknown> = {}) {
  const context = await browser.newContext({
    viewport: { width: vp.w, height: vp.h },
    hasTouch: vp.mobile,
    isMobile: vp.mobile,
    deviceScaleFactor: vp.mobile ? 2 : 1,
    baseURL: stackState().baseUrl,
    ...extra,
  })
  await context.grantPermissions(["clipboard-read", "clipboard-write"])
  await signIn(context, ADA.email)
  const page = await context.newPage()
  await page.goto(`/applications/${app.id}`)
  await page.getByRole("region", { name: "Outreach" }).getByRole("tablist").waitFor({ timeout: 20_000 })
  await page.evaluate(measureSource)
  return { context, page }
}

async function shoot(page: Page, file: string, opts: { maxHeight?: number; fullPage?: boolean } = {}) {
  await page.evaluate(() => {
    window.scrollTo(0, 0)
    document.querySelectorAll("header").forEach((h) => ((h as HTMLElement).style.position = "static"))
  })
  if (opts.fullPage) {
    await page.screenshot({ path: `${OUT}/${file}.png`, fullPage: true })
    return
  }
  const section = page.locator("section").filter({ has: page.getByRole("heading", { name: "Outreach", level: 2 }) }).first()
  const clip = await section.evaluate((el, maxHeight) => {
    const r = el.getBoundingClientRect()
    const x = Math.max(0, r.x + scrollX - 8)
    return { x, y: r.y + scrollY - 8, width: Math.min(r.width + 16, document.documentElement.scrollWidth - x), height: maxHeight ? Math.min(r.height + 16, maxHeight) : r.height + 16 }
  }, opts.maxHeight ?? 0)
  await page.screenshot({ path: `${OUT}/${file}.png`, fullPage: true, clip })
}

const setRows = (app: Seeded, kind: string, set: string, params: unknown[] = []) =>
  sql(`update outreach_message set ${set} where application_id = $1 and kind = $2`, [app.id, kind, ...params])
const running = "run_status = 'running', run_id = gen_random_uuid(), run_started_at = now()"
const pause = (on: boolean) => sql("update control_state set global_paused = $1", [on])
const costPause = (on: boolean) =>
  on
    ? sql("update control_state set cost_paused = true, cost_paused_at = now(), cost_paused_month = date_trunc('month', now())::date, cost_pause_cleared_at = null")
    : sql("update control_state set cost_paused = false, cost_paused_at = null, cost_paused_month = null")

const results: Record<string, unknown> = {}
const save = (name: string) => writeFileSync(`${OUT}/data/${name}.json`, JSON.stringify(results[name], null, 1))

// ---------------------------------------------------------------- F1
async function tabsMeasure(page: Page) {
  return page.evaluate(() => {
    const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")!
    const tl = sec.querySelector('[role="tablist"]') as HTMLElement
    const tlr = tl.getBoundingClientRect()
    const tabs = [...tl.querySelectorAll('[role="tab"]')].map((t) => {
      const el = t as HTMLElement
      const r = el.getBoundingClientRect()
      const label = el.querySelector(":scope > span:not(.sr-only)") as HTMLElement
      const range = document.createRange()
      range.selectNodeContents(label)
      const rects = [...range.getClientRects()]
      const tops = [...new Set(rects.map((x) => Math.round(x.top)))]
      const svgs = [...el.querySelectorAll("svg")]
      const cs = getComputedStyle(el)
      return {
        label: label.textContent,
        x: Math.round(r.x * 10) / 10,
        right: Math.round(r.right * 10) / 10,
        w: Math.round(r.width * 10) / 10,
        h: Math.round(r.height * 10) / 10,
        labelLines: tops.length,
        labelClipped: rects.some((x) => x.left < r.left - 0.5 || x.right > r.right + 0.5),
        tabScrollOverflow: el.scrollWidth > el.clientWidth + 1,
        overflow: cs.overflowX,
        textOverflow: cs.textOverflow,
        whiteSpace: cs.whiteSpace,
        svgInside: svgs.every((s) => { const q = s.getBoundingClientRect(); return q.left >= r.left - 0.5 && q.right <= r.right + 0.5 }),
        svgAriaHidden: svgs.map((s) => s.getAttribute("aria-hidden")),
        svgCount: svgs.length,
        srText: [...el.querySelectorAll(".sr-only")].map((s) => s.textContent),
        selected: el.getAttribute("aria-selected"),
        insideViewport: r.left >= 0 && r.right <= innerWidth + 0.5,
      }
    })
    const ws = tabs.map((t) => t.w)
    return {
      inner: innerWidth,
      visual: Math.round((window.visualViewport?.width ?? 0) * 10) / 10,
      docScrollW: document.documentElement.scrollWidth,
      horizontalScroll: document.documentElement.scrollWidth > innerWidth + 1,
      tablist: { x: Math.round(tlr.x * 10) / 10, right: Math.round(tlr.right * 10) / 10, w: Math.round(tlr.width * 10) / 10, scrollW: tl.scrollWidth, clientW: tl.clientWidth, overflowX: getComputedStyle(tl).overflowX, scrollLeft: tl.scrollLeft, display: getComputedStyle(tl).display, cols: getComputedStyle(tl).gridTemplateColumns },
      sectionScrollW: sec.scrollWidth,
      sectionClientW: sec.clientWidth,
      tabs,
      equalCells: Math.max(...ws) - Math.min(...ws) <= 1,
      widthSpread: Math.round((Math.max(...ws) - Math.min(...ws)) * 10) / 10,
      tabsInsideTablist: tabs.every((t) => t.x >= tlr.x - 0.5 && t.right <= tlr.right + 0.5),
    }
  })
}

if (want("f1")) {
  const cases: { name: string; icons: number; seed: () => Promise<Seeded>; after?: () => Promise<unknown> }[] = [
    { name: "zero", icons: 0, seed: () => outreach.seedOutreach(ADA.email) },
    {
      name: "two",
      icons: 2,
      seed: async () => {
        const app = await outreach.seedOutreach(ADA.email, { blockedIntroduction: REAL_QUOTE })
        await setRows(app, "referral_request", running)
        return app
      },
    },
    {
      name: "three-mixed",
      icons: 3,
      seed: async () => {
        const app = await outreach.seedOutreach(ADA.email, { blockedIntroduction: REAL_QUOTE })
        await setRows(app, "referral_request", running)
        await setRows(app, "application_note", "last_failure = 'provider_error'")
        return app
      },
    },
    {
      name: "three-paused",
      icons: 3,
      seed: async () => {
        await pause(true)
        return outreach.seedOutreach(ADA.email)
      },
      after: () => pause(false),
    },
  ]
  const out: Record<string, unknown> = {}
  for (const c of cases) {
    const app = await c.seed()
    for (const vp of WIDTHS) {
      const { context, page } = await open(app, vp)
      await page.waitForTimeout(500)
      const m = await tabsMeasure(page)
      const aria = await page.getByRole("tablist", { name: "Kind of text" }).ariaSnapshot()
      out[`${c.name}@${vp.w}`] = { ...m, aria }
      await shoot(page, `f1-${c.name}-${vp.w}`, { maxHeight: vp.mobile ? 420 : 380 })
      await context.close()
    }
    await c.after?.()
  }
  results.f1 = out
  save("f1")
}

// ---------------------------------------------------------------- F2
async function controlLook(page: Page, nameRe: string) {
  return page.evaluate((src) => {
    const re = new RegExp(src)
    const m = (window as unknown as { __m: any }).__m
    const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")!
    const panel = [...sec.querySelectorAll('[role="tabpanel"]')].find((p) => !p.hasAttribute("hidden") && getComputedStyle(p).display !== "none")!
    return [...panel.querySelectorAll("button, a")]
      .filter((c) => re.test((c.textContent || "").trim()))
      .map((c) => {
        const el = c as HTMLElement
        const cs = getComputedStyle(el)
        return {
          text: (el.textContent || "").trim(),
          tag: el.tagName.toLowerCase(),
          ariaDisabled: el.getAttribute("aria-disabled"),
          disabledAttr: (el as HTMLButtonElement).disabled === true,
          dataDisabled: el.getAttribute("data-disabled"),
          tabindex: el.getAttribute("tabindex"),
          describedby: el.getAttribute("aria-describedby"),
          href: el.getAttribute("href"),
          opacity: cs.opacity,
          cursor: cs.cursor,
          pointerEvents: cs.pointerEvents,
          color: cs.color,
          bg: cs.backgroundColor,
          borderColor: cs.borderTopColor,
          h: Math.round(el.getBoundingClientRect().height * 10) / 10,
          contrast: m.contrast(el),
        }
      })
  }, nameRe)
}

if (want("f2")) {
  const out: Record<string, unknown> = {}
  for (const vp of WIDTHS) {
    // A: name saved, not dirty: Save name at rest. Enabled Copy for comparison.
    const base = await outreach.seedOutreach(ADA.email)
    {
      const { context, page } = await open(base, vp)
      out[`rest@${vp.w}`] = { save: await controlLook(page, "^Save name"), copy: await controlLook(page, "^Copy"), mail: await controlLook(page, "^Open in email"), write: await controlLook(page, "^Write") }
      out[`rest-aria@${vp.w}`] = await page.getByRole("tabpanel", { name: /^Referral/ }).ariaSnapshot()
      await shoot(page, `f2-rest-${vp.w}`, { maxHeight: vp.mobile ? 640 : 700 })
      await context.close()
    }
    // B: name unsaved, Ready text present.
    {
      const { context, page } = await open(base, vp)
      const input = page.getByRole("textbox", { name: "Their name" }).first()
      await input.fill("Amar")
      await page.waitForTimeout(250)
      const rec: Record<string, unknown> = { save: await controlLook(page, "^Save name"), copy: await controlLook(page, "^Copy"), mail: await controlLook(page, "^Open in email") }
      rec.aria = await page.getByRole("tabpanel", { name: /^Referral/ }).ariaSnapshot()
      // Tab order from the input, and whether the inert Copy takes focus.
      await input.focus()
      const order: string[] = []
      for (let i = 0; i < 4; i++) {
        await page.keyboard.press("Tab")
        order.push(await page.evaluate(() => { const a = document.activeElement as HTMLElement; return a.tagName.toLowerCase() + ":" + (a.getAttribute("aria-label") || (a.textContent || "").trim()).slice(0, 40) + (a.getAttribute("aria-disabled") ? " [aria-disabled]" : "") }))
      }
      rec.tabOrder = order
      // Focused look of the inert Copy.
      const copy = page.getByRole("button", { name: /^Copy/ }).first()
      await copy.focus()
      rec.copyFocus = await page.evaluate(() => { const a = document.activeElement as HTMLElement; const cs = getComputedStyle(a); return { is: a.textContent?.trim(), outline: cs.outlineStyle + " " + cs.outlineWidth + " " + cs.outlineColor, boxShadow: cs.boxShadow.slice(0, 80), focusVisible: a.matches(":focus-visible") } })
      await page.keyboard.press("Tab") // move off, then take the focused shot on Copy again
      await page.keyboard.press("Shift+Tab")
      await shoot(page, `f2-unsaved-focus-${vp.w}`, { maxHeight: vp.mobile ? 640 : 700 })
      // Inert: pressing does nothing.
      const before = await page.evaluate(() => ({ copied: [...document.querySelectorAll("button")].some((b) => /Copied/.test(b.textContent || "")), alerts: document.querySelectorAll("[role=alert]").length }))
      await copy.click({ force: true })
      await page.keyboard.press("Enter")
      await page.waitForTimeout(300)
      const after = await page.evaluate(() => ({ copied: [...document.querySelectorAll("button")].some((b) => /Copied/.test(b.textContent || "")), alerts: document.querySelectorAll("[role=alert]").length }))
      rec.pressInert = { before, after }
      out[`unsaved@${vp.w}`] = rec
      await shoot(page, `f2-unsaved-${vp.w}`, { maxHeight: vp.mobile ? 640 : 700 })
      await context.close()
    }
    // C: pause on, Write again (Ready text) and Write (empty).
    {
      await pause(true)
      const empty = await outreach.seedOutreach(ADA.email, { referral: null, introduction: null, note: null })
      for (const [label, app] of [["paused-text", base], ["paused-empty", empty]] as const) {
        const { context, page } = await open(app, vp)
        const posts: string[] = []
        page.on("request", (r) => { if (r.method() !== "GET" && /outreach/.test(r.url())) posts.push(r.method() + " " + r.url()) })
        const rec: Record<string, unknown> = { write: await controlLook(page, "^Write"), copy: await controlLook(page, "^Copy") }
        rec.aria = await page.getByRole("tabpanel", { name: /^Referral/ }).ariaSnapshot()
        const w = page.getByRole("button", { name: /^Write/ }).first()
        await w.focus()
        rec.writeFocused = await page.evaluate(() => (document.activeElement as HTMLElement).textContent?.trim())
        await w.click({ force: true })
        await page.keyboard.press("Enter")
        await page.waitForTimeout(400)
        rec.requestsAfterPress = posts
        out[`${label}@${vp.w}`] = rec
        await shoot(page, `f2-${label}-${vp.w}`, { maxHeight: vp.mobile ? 900 : 760 })
        await context.close()
      }
      await pause(false)
    }
  }
  results.f2 = out
  save("f2")
}

// ---------------------------------------------------------------- F3
if (want("f3")) {
  const out: Record<string, unknown> = {}
  const variants = ["name-input-enter", "write-again-click", "referral-tab"] as const
  for (const vp of WIDTHS) {
    for (const variant of variants) {
      const app = await outreach.seedOutreach(ADA.email)
      const { context, page } = await open(app, vp)
      const loadFocus = await page.evaluate(() => (document.activeElement as HTMLElement).tagName)
      if (variant === "name-input-enter") {
        const input = page.getByRole("textbox", { name: "Their name" }).first()
        await input.fill("Zed")
        await sql("delete from outreach_message where application_id = $1", [app.id])
        await sql("update application set details_deleted_at = now(), details_deleted_by = 'candidate', role_title = null, final_status = state where id = $1", [app.id])
        await input.press("Enter")
      } else if (variant === "write-again-click") {
        await page.getByRole("textbox", { name: "Their name" }).first().focus()
        await sql("delete from outreach_message where application_id = $1", [app.id])
        await sql("update application set details_deleted_at = now(), details_deleted_by = 'candidate', role_title = null, final_status = state where id = $1", [app.id])
        await page.getByRole("button", { name: /^Write again/ }).first().click()
      } else {
        await page.getByRole("tab", { name: /^Referral/ }).focus()
        await sql("delete from outreach_message where application_id = $1", [app.id])
        await sql("update application set details_deleted_at = now(), details_deleted_by = 'candidate', role_title = null, final_status = state where id = $1", [app.id])
        await page.getByRole("button", { name: /^Write again/ }).first().click()
      }
      await page.getByRole("region", { name: "Outreach" }).waitFor({ state: "detached", timeout: 10_000 })
      const samples: unknown[] = []
      for (let i = 0; i < 4; i++) {
        await page.waitForTimeout(500)
        samples.push(
          await page.evaluate(() => {
            const a = document.activeElement as HTMLElement
            const h1 = document.querySelector("h1") as HTMLElement | null
            const cs = h1 ? getComputedStyle(h1) : null
            return {
              tag: a.tagName,
              text: (a.textContent || "").trim().slice(0, 40),
              h1: h1?.textContent?.trim() ?? null,
              h1Tabindex: h1?.getAttribute("tabindex") ?? null,
              h1Focused: Boolean(h1) && a === h1,
              focusVisible: Boolean(h1) && h1!.matches(":focus-visible"),
              outline: cs ? cs.outlineStyle + " " + cs.outlineWidth : null,
              outreachH2: [...document.querySelectorAll("h2")].some((h) => h.textContent?.trim() === "Outreach"),
              outreachRegion: document.querySelectorAll('[aria-labelledby]').length >= 0 && [...document.querySelectorAll("section")].some((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach"),
              tabs: document.querySelectorAll('[role="tab"]').length,
              liveText: [...document.querySelectorAll("[aria-live]")].map((e) => (e.textContent || "").trim()).filter(Boolean),
              scrollY: Math.round(scrollY),
            }
          })
        )
      }
      out[`${variant}@${vp.w}`] = { loadFocus, samples, scrollW: await page.evaluate(() => document.documentElement.scrollWidth) }
      if (variant === "name-input-enter") await shoot(page, `f3-details-deleted-${vp.w}`, { fullPage: true })
      await context.close()
    }
  }
  results.f3 = out
  save("f3")
}

// ---------------------------------------------------------------- F4
if (want("f4")) {
  const out: Record<string, unknown> = {}
  const expect = (kind: string) =>
    `The ${kind} wasn't kept: it failed Eve's checks, so nothing was copied or sent. If a claim is true of you, add that fact to your Career Profile. A new run can differ.`
  const cases: { name: string; kind: string; tab: RegExp; seed: () => Promise<Seeded> }[] = [
    { name: "introduction-quote", kind: "introduction", tab: /^Introduction/, seed: () => outreach.seedOutreach(ADA.email, { blockedIntroduction: REAL_QUOTE }) },
    {
      name: "referral-earlier-text",
      kind: "referral request",
      tab: /^Referral/,
      seed: async () => {
        const app = await outreach.seedOutreach(ADA.email)
        await setRows(app, "referral_request", "last_failure = 'blocked', first_failed_sentence = $3", [REAL_QUOTE])
        return app
      },
    },
    {
      name: "note-no-sentence",
      kind: "application note",
      tab: /^Application note/,
      seed: async () => {
        const app = await outreach.seedOutreach(ADA.email)
        await setRows(app, "application_note", "body = null, sentences = null, profile_version = null, written_at = null, last_failure = 'blocked', first_failed_sentence = null")
        return app
      },
    },
  ]
  for (const c of cases) {
    const app = await c.seed()
    for (const vp of WIDTHS) {
      const { context, page } = await open(app, vp)
      await page.getByRole("tab", { name: c.tab }).click()
      await page.waitForTimeout(300)
      const rec = await page.evaluate(() => {
        const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")!
        const panel = [...sec.querySelectorAll('[role="tabpanel"]')].find((p) => !p.hasAttribute("hidden") && getComputedStyle(p).display !== "none")!
        const alert = panel.querySelector('[data-slot="alert"]') as HTMLElement
        const title = alert?.querySelector('[data-slot="alert-title"]') as HTMLElement | null
        const words = (title?.textContent || "").trim().split(/\s+/).filter(Boolean)
        return { causeText: title?.textContent?.trim() ?? null, words: words.length, hasQuote: Boolean(panel.querySelector("blockquote")), scrollW: document.documentElement.scrollWidth, inner: innerWidth, alertText: (alert?.textContent || "").trim().replace(/\s+/g, " ") }
      })
      out[`${c.name}@${vp.w}`] = { ...rec, expected: expect(c.kind), equals: rec.causeText === expect(c.kind), endsWith: rec.causeText?.endsWith("A new run can differ.") ?? false }
      await shoot(page, `f4-${c.name}-${vp.w}`, { maxHeight: vp.mobile ? 1000 : 900 })
      await context.close()
    }
  }
  results.f4 = out
  save("f4")
}

// ---------------------------------------------------------------- G1
if (want("g1")) {
  const out: Record<string, unknown> = {}
  const unsavedText = "Name not saved. Save it before you copy or email a text."
  const cases: { name: string; seed: () => Promise<Seeded>; tab?: RegExp; dirty: boolean }[] = [
    { name: "text-dirty", seed: () => outreach.seedOutreach(ADA.email), dirty: true },
    { name: "text-clean", seed: () => outreach.seedOutreach(ADA.email), dirty: false },
    { name: "empty-dirty", seed: () => outreach.seedOutreach(ADA.email, { referral: null, introduction: null, note: null, readerName: null }), dirty: true },
    { name: "blocked-no-text-dirty", seed: () => outreach.seedOutreach(ADA.email, { blockedIntroduction: REAL_QUOTE }), tab: /^Introduction/, dirty: true },
  ]
  for (const c of cases) {
    const app = await c.seed()
    if (c.name === "empty-dirty") await sql("update outreach_message set reader_name = null where application_id = $1", [app.id])
    for (const vp of WIDTHS) {
      const { context, page } = await open(app, vp)
      if (c.tab) await page.getByRole("tab", { name: c.tab }).click()
      if (c.dirty) await page.getByRole("textbox", { name: "Their name" }).first().fill("Amar")
      await page.waitForTimeout(300)
      const rec = await page.evaluate((txt) => {
        const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")!
        const panel = [...sec.querySelectorAll('[role="tabpanel"]')].find((p) => !p.hasAttribute("hidden") && getComputedStyle(p).display !== "none")!
        const input = panel.querySelector("input") as HTMLInputElement
        const described = (input.getAttribute("aria-describedby") || "").split(" ").filter(Boolean).map((id) => document.getElementById(id)?.textContent?.trim() ?? null)
        return {
          hintShown: (panel.textContent || "").includes(txt),
          describedByTexts: described,
          hasText: Boolean(panel.querySelector("textarea")),
          copyButton: Boolean([...panel.querySelectorAll("button")].find((b) => /^Copy/.test((b.textContent || "").trim()))),
        }
      }, unsavedText)
      out[`${c.name}@${vp.w}`] = rec
      await shoot(page, `g1-${c.name}-${vp.w}`, { maxHeight: vp.mobile ? 560 : 560 })
      await context.close()
    }
  }
  results.g1 = out
  save("g1")
}

// ---------------------------------------------------------------- G4
if (want("g4")) {
  const out: Record<string, unknown> = {}
  const linkInfo = (page: Page) =>
    page.evaluate(() => {
      const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")!
      const panel = [...sec.querySelectorAll('[role="tabpanel"]')].find((p) => !p.hasAttribute("hidden") && getComputedStyle(p).display !== "none")!
      return [...panel.querySelectorAll('[data-slot="alert"] a')].map((a) => {
        const r = a.getBoundingClientRect()
        const cs = getComputedStyle(a)
        const prev = a.previousElementSibling?.getBoundingClientRect()
        return { text: a.textContent?.trim(), href: a.getAttribute("href"), w: Math.round(r.width * 10) / 10, h: Math.round(r.height * 10) / 10, minHeight: cs.minHeight, display: cs.display, pointerCoarse: matchMedia("(pointer: coarse)").matches, gapAbove: prev ? Math.round((r.top - prev.bottom) * 10) / 10 : null }
      })
    })
  const cases: { name: string; seed: () => Promise<Seeded>; after?: () => Promise<unknown>; tab?: RegExp }[] = [
    {
      name: "review-and-approve",
      seed: async () => {
        const app = await outreach.seedOutreach(ADA.email, { referral: null, introduction: null, note: null })
        await setRows(app, "referral_request", "last_failure = 'not_approved'")
        return app
      },
    },
    {
      name: "career-profile",
      seed: async () => {
        const app = await outreach.seedOutreach(ADA.email, { referral: null, introduction: null, note: null })
        await setRows(app, "referral_request", "last_failure = 'no_career_profile'")
        return app
      },
    },
    {
      name: "cost-ceiling",
      seed: async () => {
        await costPause(true)
        return outreach.seedOutreach(ADA.email)
      },
      after: () => costPause(false),
    },
  ]
  for (const c of cases) {
    const app = await c.seed()
    for (const vp of WIDTHS) {
      const { context, page } = await open(app, vp)
      await page.waitForTimeout(300)
      out[`${c.name}@${vp.w}`] = await linkInfo(page)
      await shoot(page, `g4-${c.name}-${vp.w}`, { maxHeight: vp.mobile ? 760 : 700 })
      await context.close()
    }
    await c.after?.()
  }
  results.g4 = out
  save("g4")
}

// ---------------------------------------------------------------- G5
if (want("g5")) {
  const out: Record<string, unknown> = {}
  const app = await outreach.seedOutreach(ADA.email)
  for (const vp of [...WIDTHS, { w: 360, h: 800, mobile: true }, { w: 414, h: 800, mobile: true }, { w: 1100, h: 900, mobile: false }]) {
    const { context, page } = await open(app, vp)
    const rec = await page.evaluate(() => {
      const sec = [...document.querySelectorAll("section")].find((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")!
      const panel = [...sec.querySelectorAll('[role="tabpanel"]')].find((p) => !p.hasAttribute("hidden") && getComputedStyle(p).display !== "none")!
      const meta = [...panel.querySelectorAll("p")].find((p) => /characters/.test(p.textContent || "")) as HTMLElement
      const wraps = [...meta.children] as HTMLElement[]
      const items = wraps.map((w) => {
        const sep = w.querySelector(':scope > span[aria-hidden="true"]') as HTMLElement | null
        const r = w.getBoundingClientRect()
        const sr = sep?.getBoundingClientRect()
        return { text: (w.textContent || "").trim(), top: Math.round(r.top), left: Math.round(r.left), right: Math.round(r.right), hasSep: Boolean(sep), sepTop: sr ? Math.round(sr.top) : null, sepAndTextSameLine: sr ? Math.abs(sr.top - r.top) < 4 && r.height < 24 : null }
      })
      const lineTops = [...new Set(items.map((i) => i.top))]
      const lines = lineTops.map((t) => items.filter((i) => i.top === t).map((i) => i.text))
      const first = (l: string[]) => l[0]?.startsWith("·")
      const lastEndsSep = (l: string[]) => l[l.length - 1]?.endsWith("·")
      return {
        text: (meta.textContent || "").trim(),
        lines,
        lineCount: lines.length,
        anyLineEndsWithSeparator: lines.some(lastEndsSep),
        anyLineStartsWithSeparator: lines.some(first),
        items,
        metaW: Math.round(meta.getBoundingClientRect().width),
        scrollW: document.documentElement.scrollWidth,
        inner: innerWidth,
      }
    })
    out[`meta@${vp.w}`] = rec
    await shoot(page, `g5-ready-${vp.w}`, { maxHeight: vp.mobile ? 760 : 700 })
    if (vp.w === 375 || vp.w === 1280) {
      // Accessible names via CDP.
      const cdp = await context.newCDPSession(page)
      const tree = (await cdp.send("Accessibility.getFullAXTree")) as { nodes: { role?: { value: string }; name?: { value: string } }[] }
      out[`names@${vp.w}`] = tree.nodes.filter((n) => n.role?.value === "button" || n.role?.value === "link" || n.role?.value === "tab").map((n) => `${n.role!.value}: ${JSON.stringify(n.name?.value ?? "")}`)
    }
    await context.close()
  }
  results.g5 = out
  save("g5")
}

// ---------------------------------------------------------------- G6
if (want("g6")) {
  const out: Record<string, unknown> = {}
  const app = await outreach.seedOutreach(ADA.email, { blockedIntroduction: REAL_QUOTE })
  for (const scheme of ["light", "dark"] as const) {
    for (const vp of [WIDTHS[1]!, WIDTHS[2]!]) {
      const { context, page } = await open(app, vp, { colorScheme: scheme })
      await page.getByRole("tab", { name: /^Introduction/ }).click()
      await page.waitForTimeout(300)
      out[`${scheme}@${vp.w}`] = await page.evaluate(() => {
        const m = (window as unknown as { __m: any }).__m
        const bq = document.querySelector("blockquote")!
        const alert = bq.closest('[data-slot="alert"]')!
        const cs = getComputedStyle(bq)
        const rule = m.rgba(cs.borderLeftColor)
        const bg = m.effectiveBg(alert)
        const pageBg = m.effectiveBg(document.body)
        const label = document.getElementById(bq.getAttribute("aria-labelledby")!)!
        return {
          borderLeft: cs.borderLeftWidth + " " + cs.borderLeftStyle + " " + cs.borderLeftColor,
          rule,
          noticeBg: bg.map(Math.round),
          ratioVsNotice: Math.round(m.ratio(rule, bg) * 100) / 100,
          ratioVsPage: Math.round(m.ratio(rule, pageBg) * 100) / 100,
          quoteText: m.contrast(bq),
          label: m.contrast(label),
          primary: getComputedStyle(document.documentElement).getPropertyValue("--primary").trim(),
          mutedFg: getComputedStyle(document.documentElement).getPropertyValue("--muted-foreground").trim(),
        }
      })
      await shoot(page, `g6-quote-${scheme}-${vp.w}`, { maxHeight: vp.mobile ? 900 : 760 })
      await context.close()
    }
  }
  // Forced colours.
  {
    const { context, page } = await open(app, WIDTHS[1]!, { forcedColors: "active" })
    await page.getByRole("tab", { name: /^Introduction/ }).click()
    out.forcedColors = await page.evaluate(() => { const bq = document.querySelector("blockquote")!; const cs = getComputedStyle(bq); return { borderLeft: cs.borderLeftWidth + " " + cs.borderLeftStyle + " " + cs.borderLeftColor } })
    await shoot(page, "g6-quote-forced-375", { maxHeight: 900 })
    await context.close()
  }
  results.g6 = out
  save("g6")
}

// ---------------------------------------------------------------- keyboard regression on the tabs (grid change)
if (want("kbd")) {
  const out: Record<string, unknown> = {}
  const app = await outreach.seedOutreach(ADA.email, { blockedIntroduction: REAL_QUOTE })
  const { context, page } = await open(app, WIDTHS[2]!)
  const state = () =>
    page.evaluate(() => ({
      selected: [...document.querySelectorAll('[role="tablist"][aria-label="Kind of text"] [role="tab"]')].map((t) => t.getAttribute("aria-selected") === "true" ? (t.textContent || "").trim().slice(0, 20) : null).filter(Boolean),
      focus: (document.activeElement?.textContent || "").trim().slice(0, 20),
      tabindex: [...document.querySelectorAll('[role="tablist"][aria-label="Kind of text"] [role="tab"]')].map((t) => t.getAttribute("tabindex")),
    }))
  await page.getByRole("tab", { name: /^Referral/ }).focus()
  const seq: unknown[] = []
  for (const key of ["ArrowRight", "ArrowRight", "ArrowRight", "ArrowLeft", "End", "Home"]) {
    await page.keyboard.press(key)
    seq.push({ key, ...(await state()) })
  }
  out.seq = seq
  results.kbd = out
  save("kbd")
  await context.close()
}

// ---------------------------------------------------------------- sweep
if (want("sweep")) {
  const out: Record<string, unknown> = {}
  const quote = await outreach.seedOutreach(ADA.email, { blockedIntroduction: ("I " + "z".repeat(200) + " led teams. ").repeat(2).slice(0, 400) })
  for (const vp of WIDTHS) {
    const { context, page } = await open(quote, vp)
    await page.getByRole("tab", { name: /^Introduction/ }).click()
    await page.waitForTimeout(300)
    out[`long-quote@${vp.w}`] = await page.evaluate(() => ({ docScrollW: document.documentElement.scrollWidth, inner: innerWidth, bqOverflow: (() => { const b = document.querySelector("blockquote")!; return b.scrollWidth > b.clientWidth + 1 })() }))
    await shoot(page, `sweep-long-quote-${vp.w}`, { maxHeight: 1100 })
    await context.close()
  }
  results.sweep = out
  save("sweep")
}

await browser.close()
writeFileSync(`${WORK}/results${only ? "-" + only.join("_") : ""}.json`, JSON.stringify(results))
console.log("done", Object.keys(results).join(","))
process.exit(0)
