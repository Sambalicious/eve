import { act, fireEvent, render, screen, waitFor, within } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { compile } from "tailwindcss"
import { afterEach, beforeEach, describe, expect, it } from "vitest"

import { createToastManager, Toaster } from "./toast"

/**
 * EPIC-F2 design-spec.r1.md, "Behaviour below 768px" and "Exact classes and props".
 *
 * jsdom does not lay out or evaluate CSS media queries, so placement per
 * breakpoint is checked two ways: the `data-position` and swipe behaviour that
 * `useIsMobile()` drives (real behaviour), and the viewport and toast class
 * tokens the spec names (the only signal jsdom has for CSS-only rules). Real
 * bounding boxes are measured with Playwright at 375px and 1280px.
 */

const MOBILE_QUERY = "(max-width: 767px)"
const REDUCED_MOTION_QUERY = "(prefers-reduced-motion: reduce)"

function mockMatchMedia({ width, reducedMotion = false }: { width: number; reducedMotion?: boolean }) {
  window.matchMedia = (query: string): MediaQueryList => {
    let matches = false
    // Tailwind emits md as (width >= 48rem) and max-md as (width < 48rem).
    if (query === MOBILE_QUERY || query === "(width < 48rem)") matches = width < 768
    if (query === "(width >= 48rem)") matches = width >= 768
    if (query === REDUCED_MOTION_QUERY) matches = reducedMotion
    return {
      matches,
      media: query,
      onchange: null,
      addEventListener: () => undefined,
      removeEventListener: () => undefined,
      addListener: () => undefined,
      removeListener: () => undefined,
      dispatchEvent: () => false,
    }
  }
}

function Trigger({ manager }: { manager: ReturnType<typeof createToastManager> }) {
  return (
    <>
      <button type="button" onClick={() => manager.add({ title: "Saved.", type: "success" })}>
        Save changes
      </button>
      <button
        type="button"
        onClick={() =>
          manager.add({ title: "Couldn't save. Nothing changed. Try again.", type: "error", priority: "high" })
        }
      >
        Fail save
      </button>
    </>
  )
}

function renderToaster() {
  const manager = createToastManager()
  render(
    <Toaster toastManager={manager}>
      <Trigger manager={manager} />
    </Toaster>
  )
  return manager
}

async function showSaved() {
  const user = userEvent.setup()
  await user.click(screen.getByRole("button", { name: "Save changes" }))
  const [title] = await screen.findAllByText("Saved.")
  const toastEl = title.closest<HTMLElement>('[data-slot="toast"]')
  if (!toastEl) throw new Error("toast root not found")
  return { user, toastEl }
}

/** jsdom has no layout. Pins a button's centre y in the 375x812 viewport (mid = 434). */
function placeButton(name: string, centerY: number) {
  screen.getByRole("button", { name }).getBoundingClientRect = () =>
    ({ top: centerY - 16, bottom: centerY + 16, height: 32, left: 16, right: 130, width: 114, x: 16, y: centerY - 16 }) as DOMRect
}

function viewport() {
  const el = document.querySelector<HTMLElement>('[data-slot="toast-viewport"]')
  if (!el) throw new Error("toast viewport not found")
  return el
}

function classTokens(el: HTMLElement) {
  return el.className.split(/\s+/)
}

/** Drags the toast body by (dx, dy) with a primary pointer and releases it. */
function swipe(el: HTMLElement, dx: number, dy: number) {
  const start = { clientX: 100, clientY: 100 }
  fireEvent.pointerDown(el, { ...start, button: 0, pointerId: 1, pointerType: "touch" })
  const steps = 4
  for (let i = 1; i <= steps; i++) {
    fireEvent.pointerMove(el, {
      clientX: start.clientX + (dx * i) / steps,
      clientY: start.clientY + (dy * i) / steps,
      movementX: dx / steps,
      movementY: dy / steps,
      pointerId: 1,
      pointerType: "touch",
    })
  }
  fireEvent.pointerUp(document, {
    clientX: start.clientX + dx,
    clientY: start.clientY + dy,
    pointerId: 1,
    pointerType: "touch",
  })
}

function isClosing(el: HTMLElement) {
  return el.hasAttribute("data-ending-style") || !el.isConnected
}

/**
 * Longer than the toast's 150ms exit transition (toast.tsx) plus a frame. A
 * negative "does not close" assertion is only meaningful after this window.
 */
const DISMISS_WINDOW_MS = 700

async function waitPastDismissWindow() {
  await act(() => new Promise((resolve) => setTimeout(resolve, DISMISS_WINDOW_MS)))
}

/**
 * Asserts a wrong-direction swipe leaves the toast open after the dismiss
 * window, then calibrates the wait: a right-direction swipe on the same toast,
 * given the same wait, must close it.
 */
async function expectSwipeKeepsThenCloses(el: HTMLElement, wrongDy: number, rightDy: number) {
  act(() => swipe(el, 0, wrongDy))
  await waitPastDismissWindow()
  expect(el).toBeInTheDocument()
  expect(el).not.toHaveAttribute("data-ending-style")
  act(() => swipe(el, 0, rightDy))
  await waitPastDismissWindow()
  expect(isClosing(el)).toBe(true)
}

/**
 * jsdom does not evaluate media queries in stylesheets. This compiles the
 * toast's real class list with Tailwind, keeps each @media block only when the
 * mocked matchMedia says it matches (so prefers-reduced-motion follows the
 * test's setting), and injects the result, so getComputedStyle reflects the
 * CSS a browser would apply.
 */
/**
 * Read with Node, not `?raw` (Vitest's CSS handling returns ""). Loaded
 * dynamically with local types so the app's type program gets no Node globals.
 */
async function tailwindUtilities(): Promise<string> {
  const fs = (await import(/* @vite-ignore */ "node:fs" as string)) as { readFileSync(path: string, encoding: "utf8"): string }
  const nodeModule = (await import(/* @vite-ignore */ "node:module" as string)) as {
    createRequire(url: string): { resolve(id: string): string }
  }
  return fs.readFileSync(nodeModule.createRequire(import.meta.url).resolve("tailwindcss/utilities.css"), "utf8")
}

async function applyTailwind(el: HTMLElement) {
  const content = await tailwindUtilities()
  const compiler = await compile('@import "tailwindcss/utilities";', {
    loadStylesheet: async (id, base) => ({ path: id, base, content }),
  })
  const raw = document.createElement("style")
  raw.textContent = compiler.build(classTokens(el))
  document.head.append(raw)
  const flattened: string[] = []
  for (const rule of Array.from(raw.sheet?.cssRules ?? [])) {
    if (rule instanceof CSSMediaRule) {
      if (window.matchMedia(rule.media.mediaText).matches) {
        flattened.push(...Array.from(rule.cssRules, (inner) => inner.cssText))
      }
    } else if (rule instanceof CSSStyleRule) {
      flattened.push(rule.cssText)
    }
  }
  raw.textContent = flattened.map(expandTransitionShorthand).join("\n")
}

/** Splits on commas outside parentheses. */
function splitTopLevel(value: string) {
  const parts: string[] = []
  let depth = 0
  let current = ""
  for (const ch of value) {
    if (ch === "(") depth++
    if (ch === ")") depth--
    if (ch === "," && depth === 0) {
      parts.push(current.trim())
      current = ""
    } else current += ch
  }
  parts.push(current.trim())
  return parts
}

/**
 * jsdom keeps `transition:` as a shorthand and leaves the longhands at their
 * defaults, so a later `transition-property` rule cannot be compared with it.
 * Rewrites it into the longhands a browser would derive, in place.
 */
function expandTransitionShorthand(cssText: string) {
  return cssText.replace(/(^|[;{\s])transition:\s*([^;}]+)/g, (_, lead: string, declared: string) => {
    const important = /!\s*important\s*$/.test(declared) ? " !important" : ""
    const value = declared.replace(/!\s*important\s*$/, "")
    const layers = splitTopLevel(value).map((layer) => {
      const tokens = layer.match(/[\w-]+\([^)]*\)|[^\s]+/g) ?? []
      const times = tokens.filter((t) => /^[\d.]+m?s$/.test(t))
      const property = tokens.find((t) => !/^[\d.]+m?s$/.test(t) && !/^(ease|linear|step|cubic-bezier)/.test(t)) ?? "all"
      return { property, duration: times[0] ?? "0s" }
    })
    return `${lead}transition-property: ${layers.map((l) => l.property).join(", ")}${important}; transition-duration: ${layers.map((l) => l.duration).join(", ")}${important}`
  })
}

/**
 * Transition properties, per-layer durations in ms and the longest one, from the
 * computed style. A duration list shorter than the property list repeats to
 * cover every property (CSS Transitions §2), so `durations` has one entry per
 * layer in declared order.
 */
function computedTransition(el: HTMLElement) {
  const style = getComputedStyle(el)
  const properties = style.transitionProperty.split(",").map((p) => p.trim())
  const declared = style.transitionDuration
    .split(",")
    .map((d) => d.trim())
    .map((d) => (d.endsWith("ms") ? parseFloat(d) : parseFloat(d) * 1000))
  const durations = properties.map((_, i) => declared[i % declared.length])
  return {
    properties,
    durations,
    maxMs: Math.max(...durations),
    enterDistance: style.getPropertyValue("--enter-distance").trim(),
  }
}

/**
 * A detached copy of the toast with exit attributes set. Base UI removes the real
 * toast after its exit and jsdom never fires `transitionend` (design-spec.r2).
 */
function exitingClone(el: HTMLElement, attributes: string[]) {
  const clone = el.cloneNode(true) as HTMLElement
  clone.setAttribute("data-test-clone", "")
  for (const name of attributes) clone.setAttribute(name, "")
  document.body.append(clone)
  return clone
}

/** jsdom keeps Tailwind v4's `opacity: 0%` as written; a browser computes the number `0`. */
function computedOpacity(el: HTMLElement) {
  const value = getComputedStyle(el).opacity.trim()
  return value.endsWith("%") ? parseFloat(value) / 100 : parseFloat(value)
}

describe("Toast placement at 375px (below 768px), Save in the lower half", () => {
  beforeEach(() => mockMatchMedia({ width: 375 }))

  it("marks each toast as top-positioned", async () => {
    renderToaster()
    placeButton("Save changes", 796)
    const { toastEl } = await showSaved()
    expect(toastEl).toHaveAttribute("data-position", "top")
  })

  it("places the viewport under the sticky header and safe area, centred between safe-area gutters", async () => {
    renderToaster()
    placeButton("Save changes", 796)
    await showSaved()
    const tokens = classTokens(viewport())
    expect(viewport()).toHaveAttribute("data-position", "top")
    expect(tokens).toEqual(
      expect.arrayContaining([
        "max-md:data-[position=top]:top-[calc(var(--header-height,3.5rem)+env(safe-area-inset-top,0px)+0.5rem)]",
        "max-md:data-[position=top]:bottom-auto",
        "left-[max(1rem,env(safe-area-inset-left,0px))]",
        "right-[max(1rem,env(safe-area-inset-right,0px))]",
        "mx-auto",
        "w-auto",
        "max-w-sm",
        "z-50",
      ])
    )
    expect(tokens).not.toContain("bottom-4")
  })

  it("anchors top-positioned toasts to the top and enters from above", async () => {
    renderToaster()
    placeButton("Save changes", 796)
    const { toastEl } = await showSaved()
    expect(classTokens(toastEl)).toEqual(
      expect.arrayContaining([
        "data-[position=top]:top-0",
        "data-[position=top]:bottom-auto",
        "data-[position=top]:origin-top",
        "data-[position=top]:after:top-auto",
        "data-[position=top]:after:bottom-full",
        "data-[position=top]:[--stack-sign:1]",
        "data-[position=top]:[--enter-sign:-1]",
      ])
    )
  })

  it("dismisses when swiped up", async () => {
    renderToaster()
    placeButton("Save changes", 796)
    const { toastEl } = await showSaved()
    act(() => swipe(toastEl, 0, -120))
    await waitFor(() => expect(isClosing(toastEl)).toBe(true))
  })

  it("does not dismiss when swiped down", async () => {
    renderToaster()
    placeButton("Save changes", 796)
    const { toastEl } = await showSaved()
    await expectSwipeKeepsThenCloses(toastEl, 120, -120)
  })
})

describe("Toast placement at 375px (below 768px), Save in the upper half (r1)", () => {
  beforeEach(() => mockMatchMedia({ width: 375 }))

  it("marks the toast and the viewport bottom-positioned, above the home indicator", async () => {
    renderToaster()
    placeButton("Save changes", 88)
    const { toastEl } = await showSaved()
    expect(toastEl).toHaveAttribute("data-position", "bottom")
    expect(viewport()).toHaveAttribute("data-position", "bottom")
    expect(classTokens(viewport())).toEqual(
      expect.arrayContaining([
        "max-md:data-[position=bottom]:top-auto",
        "max-md:data-[position=bottom]:bottom-[max(1rem,calc(env(safe-area-inset-bottom,0px)+0.5rem))]",
      ])
    )
  })

  it("dismisses when swiped down", async () => {
    renderToaster()
    placeButton("Save changes", 88)
    const { toastEl } = await showSaved()
    act(() => swipe(toastEl, 0, 120))
    await waitFor(() => expect(isClosing(toastEl)).toBe(true))
  })
})

describe("Toast with no recent trigger at 375px (r1)", () => {
  beforeEach(() => mockMatchMedia({ width: 375 }))

  it("goes to the top", async () => {
    const manager = renderToaster()
    act(() => {
      manager.add({ title: "Saved.", type: "success" })
    })
    const [title] = await screen.findAllByText("Saved.")
    expect(title.closest('[data-slot="toast"]')).toHaveAttribute("data-position", "top")
  })
})

describe("Pressing a submit button closes visible toasts (r1 rule 4)", () => {
  function renderForm() {
    const manager = createToastManager()
    render(
      <Toaster toastManager={manager}>
        <form onSubmit={(e) => e.preventDefault()}>
          <button type="submit">Submit form</button>
        </form>
      </Toaster>
    )
    act(() => {
      manager.add({ title: "Saved.", type: "success" })
    })
    return manager
  }

  it("closes them at 375px and keeps focus on the pressed button", async () => {
    mockMatchMedia({ width: 375 })
    renderForm()
    const [title] = await screen.findAllByText("Saved.")
    const toastEl = title.closest<HTMLElement>('[data-slot="toast"]')!
    const submit = screen.getByRole("button", { name: "Submit form" })
    await userEvent.setup().click(submit)
    await waitFor(() => expect(isClosing(toastEl)).toBe(true))
    expect(submit).toHaveFocus()
  })

  it("leaves them alone at 1280px", async () => {
    mockMatchMedia({ width: 1280 })
    renderForm()
    const [title] = await screen.findAllByText("Saved.")
    const toastEl = title.closest<HTMLElement>('[data-slot="toast"]')!
    await userEvent.setup().click(screen.getByRole("button", { name: "Submit form" }))
    await waitPastDismissWindow()
    expect(toastEl).toBeInTheDocument()
    expect(toastEl).not.toHaveAttribute("data-ending-style")
  })
})

describe("One position at a time at 375px (r1 rule 3)", () => {
  beforeEach(() => mockMatchMedia({ width: 375 }))

  it("closes a top toast when a newer toast goes to the bottom", async () => {
    renderToaster()
    placeButton("Save changes", 796)
    const { toastEl: first } = await showSaved()
    expect(first).toHaveAttribute("data-position", "top")
    placeButton("Fail save", 88)
    await userEvent.setup().click(screen.getByRole("button", { name: "Fail save" }))
    await waitFor(() => expect(isClosing(first)).toBe(true))
    expect(viewport()).toHaveAttribute("data-position", "bottom")
  })
})

describe("Toast placement at 1280px (768px and up, unchanged)", () => {
  beforeEach(() => mockMatchMedia({ width: 1280 }))

  it("marks each toast as bottom-positioned", async () => {
    renderToaster()
    const { toastEl } = await showSaved()
    expect(toastEl).toHaveAttribute("data-position", "bottom")
  })

  it("keeps the viewport 16px from the bottom-right, at most 384px wide, from md", () => {
    renderToaster()
    expect(classTokens(viewport())).toEqual(
      expect.arrayContaining(["md:top-auto", "md:bottom-4", "md:right-4", "md:left-auto", "md:mx-0", "md:w-full", "max-w-sm"])
    )
  })

  it("keeps toasts anchored to the bottom and entering from below", async () => {
    renderToaster()
    const { toastEl } = await showSaved()
    expect(classTokens(toastEl)).toEqual(
      expect.arrayContaining([
        "bottom-0",
        "origin-bottom",
        "after:top-full",
        "[--stack-sign:-1]",
        "[--enter-sign:1]",
        "[--enter-distance:150%]",
        "data-starting-style:[transform:translateY(calc(var(--enter-sign)*var(--enter-distance)))]",
      ])
    )
  })

  it("dismisses when swiped down", async () => {
    renderToaster()
    const { toastEl } = await showSaved()
    act(() => swipe(toastEl, 0, 120))
    await waitFor(() => expect(isClosing(toastEl)).toBe(true))
  })

  it("does not dismiss when swiped up", async () => {
    renderToaster()
    const { toastEl } = await showSaved()
    await expectSwipeKeepsThenCloses(toastEl, -120, 120)
  })
})

describe.each([
  { width: 375, saveY: 796, position: "top" },
  { width: 375, saveY: 88, position: "bottom" },
  { width: 1280, saveY: 88, position: "bottom" },
])("Reduced motion at $width px, $position toast", ({ width, saveY, position }) => {
  afterEach(() => document.head.querySelectorAll("style").forEach((s) => s.remove()))

  async function shownToast(reducedMotion: boolean) {
    mockMatchMedia({ width, reducedMotion })
    renderToaster()
    placeButton("Save changes", saveY)
    const { toastEl } = await showSaved()
    expect(toastEl).toHaveAttribute("data-position", position)
    await applyTailwind(toastEl)
    return toastEl
  }

  it("with reduce: the computed transition is opacity only, 150ms or less, with no translate", async () => {
    const toastEl = await shownToast(true)
    const t = computedTransition(toastEl)
    expect(t.properties).toEqual(["opacity"])
    expect(t.maxMs).toBeGreaterThan(0)
    expect(t.maxMs).toBeLessThanOrEqual(150)
    expect(t.enterDistance).toBe("0px")
    // Enter and exit fade instead of sliding.
    expect(classTokens(toastEl)).toEqual(
      expect.arrayContaining(["motion-reduce:data-starting-style:opacity-0", "motion-reduce:data-ending-style:opacity-0"])
    )
  })

  it("without reduce: the same toast slides (control, so the check above can fail)", async () => {
    const toastEl = await shownToast(false)
    const t = computedTransition(toastEl)
    expect(t.properties).toContain("transform")
    expect(t.maxMs).toBeGreaterThan(150)
    expect(t.maxMs).toBeLessThanOrEqual(220)
    expect(t.enterDistance).not.toBe("0px")
  })
})

/** EPIC-F2 design-spec.r2.md, "Acceptance checks" > "Unit tests". */
const DESIGN_EASE = "cubic-bezier(0.25,1,0.5,1)"

describe.each([
  { width: 375, saveY: 796, position: "top" },
  { width: 375, saveY: 88, position: "bottom" },
  { width: 1280, saveY: 88, position: "bottom" },
])("Toast motion timing at $width px, $position toast (r2)", ({ width, saveY, position }) => {
  afterEach(() => {
    document.head.querySelectorAll("style").forEach((s) => s.remove())
    document.body.querySelectorAll("[data-test-clone]").forEach((c) => c.remove())
  })

  async function shownToast(reducedMotion: boolean) {
    mockMatchMedia({ width, reducedMotion })
    renderToaster()
    placeButton("Save changes", saveY)
    const { toastEl } = await showSaved()
    expect(toastEl).toHaveAttribute("data-position", position)
    await applyTailwind(toastEl)
    return toastEl
  }

  function content(toastEl: HTMLElement) {
    const el = toastEl.querySelector<HTMLElement>('[data-slot="toast-content"]')
    if (!el) throw new Error("toast content not found")
    return el
  }

  it("resting, motion allowed: transform 200, opacity 200, height 150, on the DESIGN.md curve", async () => {
    const toastEl = await shownToast(false)
    const t = computedTransition(toastEl)
    expect(t.properties).toEqual(["transform", "opacity", "height"])
    expect(t.durations).toEqual([200, 200, 150])
    expect(t.maxMs).toBeGreaterThan(150)
    expect(t.maxMs).toBeLessThanOrEqual(220)
    expect(toastEl.className).toContain(DESIGN_EASE)
    expect(toastEl.className).not.toContain("cubic-bezier(0.22,1,0.36,1)")
    expect(toastEl.className).not.toContain("500ms")
    expect(t.enterDistance).toBe("150%")
  })

  it("exiting, motion allowed: every layer takes 150ms", async () => {
    const toastEl = await shownToast(false)
    const t = computedTransition(exitingClone(toastEl, ["data-ending-style"]))
    expect(t.properties).toEqual(["transform", "opacity", "height"])
    expect(t.durations).toEqual([150, 150, 150])
  })

  it("reduced motion, resting and exiting: opacity only, exactly 150ms, no slide", async () => {
    const toastEl = await shownToast(true)
    for (const el of [toastEl, exitingClone(toastEl, ["data-ending-style"])]) {
      const t = computedTransition(el)
      expect(t.properties).toEqual(["opacity"])
      expect(t.durations).toEqual([150])
      expect(t.enterDistance).toBe("0px")
    }
  })

  it.each([false, true])("orphaned (reduced motion %s): opacity 150ms, transform none, opacity 0", async (reducedMotion) => {
    const toastEl = await shownToast(reducedMotion)
    const orphan = exitingClone(toastEl, ["data-ending-style", "data-orphaned"])
    const t = computedTransition(orphan)
    expect(t.properties).toEqual(["opacity"])
    expect(t.durations).toEqual([150])
    expect(getComputedStyle(orphan).transform).toBe("none")
    expect(computedOpacity(orphan)).toBe(0)
  })

  it("content fade: opacity 200ms, 150ms with reduced motion", async () => {
    const allowed = content(await shownToast(false))
    await applyTailwind(allowed)
    expect(computedTransition(allowed).properties).toEqual(["opacity"])
    expect(computedTransition(allowed).durations).toEqual([200])
    expect(allowed.className).toContain(DESIGN_EASE)
  })

  it("content fade with reduced motion: opacity 150ms", async () => {
    const reduced = content(await shownToast(true))
    await applyTailwind(reduced)
    expect(computedTransition(reduced).properties).toEqual(["opacity"])
    expect(computedTransition(reduced).durations).toEqual([150])
  })
})

describe.each([375, 1280])("Screen reader announcements at %ipx", (width) => {
  beforeEach(() => mockMatchMedia({ width }))

  it("puts 'Saved.' inside the polite live region and keeps focus on Save", async () => {
    renderToaster()
    const save = screen.getByRole("button", { name: "Save changes" })
    const { toastEl } = await showSaved()
    const region = screen.getByRole("region", { name: "Notifications" })
    expect(region).toHaveAttribute("aria-live", "polite")
    expect(within(region).getByText("Saved.")).toBeInTheDocument()
    expect(region).toContainElement(toastEl)
    expect(save).toHaveFocus()
  })

  it("announces a high-priority error toast with role=alert", async () => {
    renderToaster()
    const user = userEvent.setup()
    await user.click(screen.getByRole("button", { name: "Fail save" }))
    const alert = await screen.findByRole("alert")
    expect(alert).toHaveTextContent("Couldn't save. Nothing changed. Try again.")
    expect(screen.getByRole("button", { name: "Fail save" })).toHaveFocus()
  })
})
