import { readFileSync } from "node:fs"
import { afterEach, beforeAll, describe, expect, it } from "vitest"

// F-QA-E3-01, request-access.feature:168. Vitest stubs CSS imports, so the real
// landing.css is loaded into jsdom. jsdom applies top-level rules (the >=640px
// path) and ignores @media blocks, so the media queries are checked as text.
const css = readFileSync(`${(import.meta as ImportMeta & { dirname: string }).dirname}/landing.css`, "utf8")
const CENTRED = "translate(-50%, -50%)"

function dialogWith(attribute?: string) {
  const el = document.createElement("div")
  el.className = "request-dialog"
  if (attribute) el.setAttribute(attribute, "")
  document.body.append(el)
  return getComputedStyle(el)
}

/** The rule bodies for `selector` inside the first block that starts with `blockStart`. */
function ruleIn(blockStart: string, selector: string) {
  const start = css.indexOf(blockStart)
  expect(start, `${blockStart} missing`).toBeGreaterThan(-1)
  const block = css.slice(start)
  const match = new RegExp(`${selector.replace(/[[\]]/g, "\\$&")}\\s*\\{([^}]*)\\}`).exec(block)
  expect(match, `${selector} missing in ${blockStart}`).not.toBeNull()
  return match![1]
}

describe("request dialog geometry (>= 640px)", () => {
  beforeAll(() => {
    const style = document.createElement("style")
    style.textContent = css
    document.head.append(style)
  })
  afterEach(() => document.querySelectorAll(".request-dialog").forEach((el) => el.remove()))

  it("rests centred on both axes at scale 1", () => {
    const style = dialogWith()
    expect(style.transform).toContain(CENTRED)
    expect(style.transform).toContain("scale(1)")
    expect(style.transformOrigin).toBe("center")
  })

  it("enters and exits with the same translate, so only scale and opacity move", () => {
    const enter = dialogWith("data-starting-style")
    expect(enter.transform).toBe(`${CENTRED} scale(0.97)`)
    expect(enter.opacity).toBe("0")
    const exit = dialogWith("data-ending-style")
    expect(exit.transform).toContain(CENTRED)
    expect(exit.transform).toMatch(/scale\(0\.9\d\)/)
    expect(exit.transitionDuration).toBe("var(--duration-dialog-out)")
  })

  it("caps its height to the viewport and scrolls inside itself", () => {
    expect(dialogWith().maxHeight).toBe("calc(100dvh - 32px)")
    expect(dialogWith().overflow).toBe("hidden")
  })
})

describe("request dialog media rules", () => {
  it("below 640px pins to the top and keeps the horizontal translate in every state", () => {
    expect(ruleIn("@media (max-width: 639px)", ".request-dialog")).toContain("translate(-50%, 0)")
    expect(ruleIn("@media (max-width: 639px)", ".request-dialog[data-starting-style]")).toContain("translate(-50%, 0) scale(0.97)")
  })

  it("on short viewports pins to the top in every state", () => {
    const block = "@media (max-height: 479px)"
    expect(ruleIn(block, ".request-dialog")).toContain("translate(-50%, 0)")
    expect(ruleIn(block, ".request-dialog[data-starting-style]")).toContain("translate(-50%, 0) scale(0.97)")
    expect(ruleIn(block, ".request-dialog[data-ending-style]")).toContain("translate(-50%, 0)")
  })

  it("turns the transition off under reduced motion", () => {
    expect(css).toMatch(
      /@media \(prefers-reduced-motion: reduce\)\s*\{\s*\.request-dialog,\s*\.request-dialog-backdrop,\s*\.request-swap\s*\{\s*transition: none;/
    )
  })
})
