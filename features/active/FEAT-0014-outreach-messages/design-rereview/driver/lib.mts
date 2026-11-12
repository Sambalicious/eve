import { createRequire } from "node:module"

const WT = "/Users/sambalicious/Desktop/codes/job-assistant-worktrees/epic-0014-backend/epic-0014-design-rereview"
export const OUT = `${WT}/epics/active/EPIC-0014-outreach-messages/design-rereview`
export const WORK = "/private/var/folders/85/_62w7s6936v3_66s0tjcs_kr0000gn/T/opencode/rereview14"

const require = createRequire(`${WT}/apps/e2e/package.json`)
export const pg = require("pg") as typeof import("pg")
const webRequire = createRequire(`${WT}/apps/web/package.json`)
export const playwright = webRequire("playwright-core") as typeof import("playwright-core")

export const { signIn, stackState } = await import(`${WT}/apps/e2e/support/db.ts`)
export const outreach = await import(`${WT}/apps/e2e/support/outreach-db.ts`)
export const { ADA } = await import(`${WT}/apps/e2e/support/stack.ts`)

export async function sql<T = unknown>(text: string, params: unknown[] = []): Promise<T[]> {
  const client = new pg.Client({ connectionString: stackState().adminUrl })
  await client.connect()
  try {
    return (await client.query(text, params)).rows as T[]
  } finally {
    await client.end()
  }
}

/** In-page measurement helpers, serialised into the page. */
export const measureSource = `(() => {
  const canvas = document.createElement("canvas"); canvas.width = canvas.height = 1
  const ctx = canvas.getContext("2d", { willReadFrequently: true })
  function rgba(color) {
    ctx.clearRect(0, 0, 1, 1); ctx.fillStyle = "rgba(0,0,0,0)"; ctx.fillStyle = color; ctx.fillRect(0, 0, 1, 1)
    const d = ctx.getImageData(0, 0, 1, 1).data
    return [d[0], d[1], d[2], d[3] / 255]
  }
  function over(top, bottom) {
    const a = top[3] + bottom[3] * (1 - top[3])
    if (a === 0) return [255, 255, 255, 1]
    return [0, 1, 2].map((i) => (top[i] * top[3] + bottom[i] * bottom[3] * (1 - top[3])) / a).concat([a])
  }
  function effectiveBg(el) {
    const chain = []
    for (let n = el; n; n = n.parentElement) chain.push(n)
    let bg = [255, 255, 255, 1]
    for (const n of chain.reverse()) {
      const c = rgba(getComputedStyle(n).backgroundColor)
      if (c[3] > 0) bg = over(c, bg.length ? [bg[0], bg[1], bg[2], 1] : [255, 255, 255, 1])
    }
    return bg
  }
  function lum([r, g, b]) {
    const f = (v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4) }
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)
  }
  function ratio(fg, bg) {
    const a = over(fg, bg)
    const l1 = lum(a), l2 = lum(bg)
    return (Math.max(l1, l2) + 0.05) / (Math.min(l1, l2) + 0.05)
  }
  function contrast(el) {
    const cs = getComputedStyle(el)
    const bg = effectiveBg(el)
    const fg = rgba(cs.color)
    return { fg: cs.color, bg: "rgb(" + bg.slice(0, 3).map(Math.round).join(",") + ")", ratio: Math.round(ratio(fg, bg) * 100) / 100, size: cs.fontSize, weight: cs.fontWeight }
  }
  function box(el) {
    const r = el.getBoundingClientRect()
    return { x: Math.round(r.x), y: Math.round(r.y + scrollY), w: Math.round(r.width), h: Math.round(r.height * 10) / 10 }
  }
  function label(el) {
    return el.getAttribute("aria-label") || (el.textContent || "").trim().replace(/\\s+/g, " ").slice(0, 60)
  }
  window.__m = { rgba, effectiveBg, contrast, box, label, ratio }
})()`

export const measure = (page: import("playwright-core").Page) =>
  page.evaluate(() => {
    const m = (window as unknown as { __m: any }).__m
    const section = document.querySelector('section[aria-labelledby], [role="region"]') as HTMLElement | null
    const regions = [...document.querySelectorAll("section")].filter((s) => s.querySelector("h2")?.textContent?.trim() === "Outreach")
    const sec = regions[0] as HTMLElement | undefined
    const out: Record<string, unknown> = {}
    out.viewport = { w: innerWidth, h: innerHeight, scrollW: document.documentElement.scrollWidth, scrollH: document.documentElement.scrollHeight }
    out.horizontalScroll = document.documentElement.scrollWidth > innerWidth + 1
    out.hasSection = Boolean(sec)
    // Section order: every h2 on the page with its box.
    out.h2s = [...document.querySelectorAll("main h2, h2")].map((h) => ({ text: (h.textContent || "").trim(), ...m.box(h) }))
    if (!sec) return out
    out.section = { ...m.box(sec), tag: sec.tagName, role: sec.getAttribute("role"), labelledby: sec.getAttribute("aria-labelledby"), ariaLabel: sec.getAttribute("aria-label") }
    const h2 = sec.querySelector("h2") as HTMLElement
    out.h2 = { text: h2.textContent, ...m.box(h2), contrast: m.contrast(h2), font: getComputedStyle(h2).font }
    out.sectionOverflow = { scrollW: sec.scrollWidth, clientW: sec.clientWidth }
    // Description.
    const desc = h2.parentElement?.querySelector("p")
    if (desc) out.description = { text: desc.textContent, ...m.box(desc), contrast: m.contrast(desc) }
    // Tabs.
    const tablist = sec.querySelector('[role="tablist"]') as HTMLElement | null
    if (tablist) {
      out.tablist = { ...m.box(tablist), name: tablist.getAttribute("aria-label"), labelledby: tablist.getAttribute("aria-labelledby"), orientation: tablist.getAttribute("aria-orientation"), scrollW: tablist.scrollWidth, clientW: tablist.clientWidth, overflowX: getComputedStyle(tablist).overflowX, scrollLeft: tablist.scrollLeft }
      out.tabs = [...tablist.querySelectorAll('[role="tab"]')].map((t) => ({
        text: (t.textContent || "").trim(),
        srText: [...t.querySelectorAll(".sr-only")].map((s) => s.textContent).join("|"),
        svgCount: t.querySelectorAll("svg").length,
        svgAriaHidden: [...t.querySelectorAll("svg")].map((s) => s.getAttribute("aria-hidden")),
        selected: t.getAttribute("aria-selected"),
        controls: t.getAttribute("aria-controls"),
        controlsExists: Boolean(t.getAttribute("aria-controls") && document.getElementById(t.getAttribute("aria-controls") as string)),
        tabindex: t.getAttribute("tabindex"),
        ...m.box(t),
        contrast: m.contrast(t),
      }))
    }
    out.tabpanels = [...sec.querySelectorAll('[role="tabpanel"]')].map((p) => ({
      name: p.getAttribute("aria-label"),
      labelledby: p.getAttribute("aria-labelledby"),
      hidden: p.hasAttribute("hidden"),
      id: p.id,
      tabindex: p.getAttribute("tabindex"),
      display: getComputedStyle(p).display,
    }))
    const panel = [...sec.querySelectorAll('[role="tabpanel"]')].find((p) => !p.hasAttribute("hidden") && getComputedStyle(p).display !== "none") as HTMLElement | undefined
    if (!panel) return out
    out.panel = m.box(panel)
    const purpose = panel.querySelector("p")
    if (purpose) out.purpose = { text: purpose.textContent, ...m.box(purpose), contrast: m.contrast(purpose), font: getComputedStyle(purpose).font }
    // Interactive elements in the panel, in DOM order.
    out.controls = [...panel.querySelectorAll("button, a, input, textarea, [role=link], [role=button]")].map((c) => {
      const el = c as HTMLElement
      const cs = getComputedStyle(el)
      return {
        tag: el.tagName.toLowerCase(),
        role: el.getAttribute("role"),
        name: m.label(el),
        ariaDisabled: el.getAttribute("aria-disabled"),
        disabled: (el as HTMLButtonElement).disabled === true,
        href: el.getAttribute("href") ? el.getAttribute("href")!.slice(0, 80) : null,
        readOnly: (el as HTMLInputElement).readOnly || null,
        describedby: el.getAttribute("aria-describedby"),
        tabindex: el.getAttribute("tabindex"),
        ...m.box(el),
        pointerEvents: cs.pointerEvents,
        opacity: cs.opacity,
        contrast: m.contrast(el),
      }
    })
    const ta = panel.querySelector("textarea") as HTMLTextAreaElement | null
    if (ta) {
      const cs = getComputedStyle(ta)
      out.textarea = {
        ...m.box(ta),
        readOnly: ta.readOnly,
        name: ta.getAttribute("aria-label"),
        dir: ta.getAttribute("dir"),
        value: ta.value,
        scrollH: ta.scrollHeight,
        clientH: ta.clientHeight,
        innerScroll: ta.scrollHeight > ta.clientHeight + 1,
        font: cs.font,
        fontSize: cs.fontSize,
        lineHeight: cs.lineHeight,
        padding: cs.padding,
        radius: cs.borderRadius,
        borderWidth: cs.borderTopWidth,
        bg: cs.backgroundColor,
        resize: cs.resize,
        maxWidth: cs.maxWidth,
        chPerLine: Math.round(ta.clientWidth / (parseFloat(cs.fontSize) * 0.55)),
        contrast: m.contrast(ta),
      }
    }
    // Meta line.
    const meta = [...panel.querySelectorAll("p")].find((p) => /characters/.test(p.textContent || "")) as HTMLElement | undefined
    if (meta) out.meta = { text: meta.textContent, ...m.box(meta), contrast: m.contrast(meta), fontSize: getComputedStyle(meta).fontSize, tnum: getComputedStyle(meta).fontVariantNumeric, timeEl: meta.querySelector("time")?.getAttribute("datetime") ?? null }
    // Notice / alerts.
    out.alerts = [...panel.querySelectorAll('[data-slot="alert"], [role="alert"], [role="status"]')].map((a) => {
      const el = a as HTMLElement
      return { slot: el.getAttribute("data-slot"), role: el.getAttribute("role"), text: (el.textContent || "").trim().replace(/\s+/g, " ").slice(0, 700), ...m.box(el), bg: getComputedStyle(el).backgroundColor, border: getComputedStyle(el).border, contrast: m.contrast(el) }
    })
    const bq = panel.querySelector("blockquote") as HTMLElement | null
    if (bq) {
      const cs = getComputedStyle(bq)
      const lab = bq.getAttribute("aria-labelledby")
      const labEl = lab ? document.getElementById(lab) : null
      out.blockquote = {
        ...m.box(bq),
        text: bq.textContent,
        accessibleLabelledBy: lab,
        labelText: labEl?.textContent ?? null,
        labelIsP: labEl?.tagName ?? null,
        labelFont: labEl ? getComputedStyle(labEl).font : null,
        labelContrast: labEl ? m.contrast(labEl) : null,
        labelBox: labEl ? m.box(labEl) : null,
        role: bq.getAttribute("role"),
        tabindex: bq.getAttribute("tabindex"),
        ariaLive: bq.getAttribute("aria-live"),
        dir: bq.getAttribute("dir"),
        whiteSpace: cs.whiteSpace,
        overflowWrap: cs.overflowWrap,
        fontSize: cs.fontSize,
        lineHeight: cs.lineHeight,
        borderLeft: cs.borderLeftWidth + " " + cs.borderLeftStyle + " " + cs.borderLeftColor,
        paddingLeft: cs.paddingLeft,
        bg: cs.backgroundColor,
        lines: Math.round(bq.getBoundingClientRect().height / parseFloat(cs.lineHeight)),
        links: bq.querySelectorAll("a").length,
        buttons: bq.querySelectorAll("button").length,
        quotesChars: { startsWithQuote: /^["'\u201c]/.test(bq.textContent || ""), endsWithQuote: /["'\u201d]$/.test(bq.textContent || "") },
        contrast: m.contrast(bq),
        overflowX: bq.scrollWidth > bq.clientWidth + 1,
        before: getComputedStyle(bq, "::before").content,
        after: getComputedStyle(bq, "::after").content,
      }
    }
    // DOM order of the main pieces within the panel (top to bottom).
    out.order = [...panel.querySelectorAll("p, form, textarea, blockquote, button, a, [data-slot=alert], [role=status]")]
      .filter((e) => !e.closest("blockquote") || e.tagName === "BLOCKQUOTE")
      .map((e) => (e.tagName.toLowerCase() + ":" + m.label(e as HTMLElement)).slice(0, 70))
    // Live regions anywhere on the page.
    out.live = [...document.querySelectorAll("[aria-live], [role=status], [role=alert], output")].map((e) => ({
      tag: e.tagName.toLowerCase(),
      role: e.getAttribute("role"),
      ariaLive: e.getAttribute("aria-live"),
      atomic: e.getAttribute("aria-atomic"),
      cls: (e.getAttribute("class") || "").slice(0, 40),
      slot: e.getAttribute("data-slot"),
      insideSection: sec.contains(e),
      text: (e.textContent || "").trim().replace(/\s+/g, " ").slice(0, 160),
    }))
    return out
  })
