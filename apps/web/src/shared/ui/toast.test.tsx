import { act, fireEvent, render, screen, waitFor, within } from "@testing-library/react"
import userEvent from "@testing-library/user-event"
import { beforeEach, describe, expect, it } from "vitest"

import { createToastManager, Toaster } from "./toast"

/**
 * EPIC-F2 design-spec.md, "Exact props and classes per breakpoint".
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
    if (query === MOBILE_QUERY) matches = width < 768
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
    act(() => swipe(toastEl, 0, 120))
    expect(toastEl).toBeInTheDocument()
    expect(toastEl).not.toHaveAttribute("data-ending-style")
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
    act(() => swipe(toastEl, 0, -120))
    expect(toastEl).toBeInTheDocument()
    expect(toastEl).not.toHaveAttribute("data-ending-style")
  })
})

describe.each([375, 1280])("Reduced motion at %ipx", (width) => {
  beforeEach(() => mockMatchMedia({ width, reducedMotion: true }))

  it("fades over 150ms with no translate on enter and exit", async () => {
    renderToaster()
    const { toastEl } = await showSaved()
    const tokens = classTokens(toastEl)
    expect(tokens).toEqual(
      expect.arrayContaining([
        "motion-reduce:transition-opacity",
        "motion-reduce:duration-150",
        "motion-reduce:[--enter-distance:0px]",
        "motion-reduce:data-starting-style:opacity-0",
        "motion-reduce:data-ending-style:opacity-0",
      ])
    )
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
