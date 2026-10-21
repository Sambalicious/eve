import { act, fireEvent, render, screen } from "@testing-library/react"
import { MemoryRouter } from "react-router-dom"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"

import { LandingContent } from "./landing-content"

type FakeAnimation = { element: Element; keyframes: Keyframe[]; options: KeyframeAnimationOptions; calls: string[]; resolve: () => void }

/** A world with motion allowed: WAAPI, IntersectionObserver and matchMedia under test control. */
function motionWorld({ reduce = false, fineHover = true, wide = true } = {}) {
  const animations: FakeAnimation[] = []
  const observers: { callback: IntersectionObserverCallback; targets: Element[] }[] = []
  const mediaListeners = new Map<string, Set<() => void>>()
  const media = { reduce, fineHover, wide }

  vi.stubGlobal(
    "IntersectionObserver",
    class {
      targets: Element[] = []
      callback: IntersectionObserverCallback
      constructor(callback: IntersectionObserverCallback) {
        this.callback = callback
        observers.push(this)
      }
      observe(el: Element) {
        this.targets.push(el)
      }
      unobserve(el: Element) {
        this.targets = this.targets.filter((t) => t !== el)
      }
      disconnect() {
        this.targets = []
      }
    }
  )
  Element.prototype.animate = function (this: Element, keyframes: Keyframe[] | PropertyIndexedKeyframes | null, options?: number | KeyframeAnimationOptions) {
    let resolve!: () => void
    const finished = new Promise<Animation>((ok) => (resolve = () => ok(animation as unknown as Animation)))
    const calls: string[] = []
    const record: FakeAnimation = { element: this, keyframes: keyframes as Keyframe[], options: options as KeyframeAnimationOptions, calls, resolve: () => resolve() }
    const animation = {
      finished,
      pause: () => calls.push("pause"),
      play: () => calls.push("play"),
      cancel: () => calls.push("cancel"),
      finish: () => {
        calls.push("finish")
        resolve()
      },
    }
    animations.push(record)
    return animation as unknown as Animation
  } as typeof Element.prototype.animate
  window.matchMedia = (query: string) =>
    ({
      // Live, like a real MediaQueryList.
      get matches() {
        return query.includes("reduced-motion: reduce") ? media.reduce : query.includes("hover: hover") ? media.fineHover : query.includes("min-width: 768px") ? media.wide : false
      },
      media: query,
      addEventListener: (_: string, fn: () => void) => {
        if (!mediaListeners.has(query)) mediaListeners.set(query, new Set())
        mediaListeners.get(query)!.add(fn)
      },
      removeEventListener: (_: string, fn: () => void) => mediaListeners.get(query)?.delete(fn),
    }) as unknown as MediaQueryList
  if (!reduce) document.documentElement.classList.add("motion-ok")

  const frameObserver = () => observers.find((o) => o.targets.some((t) => t.classList.contains("hf")))!
  return {
    animations,
    media,
    showFrame(ratio = 1) {
      const o = frameObserver()
      act(() =>
        o.callback(
          [{ target: o.targets[0], isIntersecting: ratio > 0, intersectionRatio: ratio, intersectionRect: { height: 400 * ratio }, rootBounds: { height: 800 } } as unknown as IntersectionObserverEntry],
          {} as IntersectionObserver
        )
      )
    },
    setReduce(value: boolean) {
      media.reduce = value
      act(() => mediaListeners.get("(prefers-reduced-motion: reduce)")?.forEach((fn) => fn()))
    },
  }
}

const frame = () => document.querySelector<HTMLElement>(".hf")!
const sceneAnimations = (all: FakeAnimation[]) => all.filter((a) => a.element.hasAttribute("data-a"))

async function renderLanding() {
  render(
    <MemoryRouter>
      <LandingContent path="/" signedIn={false} />
    </MemoryRouter>
  )
  // Two animation frames plus the 300 ms font cap.
  await act(async () => {
    await vi.advanceTimersByTimeAsync(350)
  })
}

describe("hero frame motion (hero-frame.feature, reduced-motion-preferences.feature)", () => {
  const originalAnimate = Element.prototype.animate
  beforeEach(() => {
    vi.useFakeTimers({ toFake: ["setTimeout", "clearTimeout", "requestAnimationFrame", "cancelAnimationFrame"] })
  })
  afterEach(() => {
    Element.prototype.animate = originalAnimate
    document.documentElement.classList.remove("motion-ok", "motion-ready")
    vi.unstubAllGlobals()
  })

  it("arms on first paint and starts only once the frame is half visible", async () => {
    const world = motionWorld()
    await renderLanding()
    expect(frame().dataset.motion).toBe("armed")
    world.showFrame(0.3)
    expect(sceneAnimations(world.animations)).toHaveLength(0)
    world.showFrame(0.6)
    expect(frame().dataset.motion).toBe("playing")
    const groups = new Set(sceneAnimations(world.animations).map((a) => a.element.getAttribute("data-a")))
    expect(groups).toEqual(new Set(["posting", "elig-label", "rule", "rule-badge", "match-badge", "match-line", "fact", "arrow", "line-label", "chunk", "status-row", "status-prev", "status-next", "evidence", "mail"]))
  })

  it("animates only transform and opacity, with backwards fill", async () => {
    const world = motionWorld()
    await renderLanding()
    world.showFrame(1)
    for (const a of sceneAnimations(world.animations)) {
      for (const frame of a.keyframes) for (const key of Object.keys(frame)) expect(["opacity", "transform", "transformOrigin"]).toContain(key)
      expect(a.options.fill).toBe("backwards")
    }
  })

  it("narrow layouts animate three rules, not five", async () => {
    const world = motionWorld({ wide: false })
    await renderLanding()
    world.showFrame(1)
    expect(sceneAnimations(world.animations).filter((a) => a.element.getAttribute("data-a") === "rule")).toHaveLength(3)
  })

  it("plays once, then rests on the end state", async () => {
    const world = motionWorld()
    await renderLanding()
    world.showFrame(1)
    await act(async () => {
      world.animations.forEach((a) => a.resolve())
      await Promise.resolve()
    })
    expect(frame().dataset.motion).toBe("end")
    const count = world.animations.length
    world.showFrame(0)
    world.showFrame(1)
    expect(world.animations).toHaveLength(count)
  })

  it("hover pauses on fine pointers and shows Paused; leaving resumes", async () => {
    const world = motionWorld()
    await renderLanding()
    world.showFrame(1)
    fireEvent.pointerEnter(frame())
    expect(frame().dataset.motion).toBe("paused")
    expect(document.querySelector(".hf-paused")).toHaveAttribute("data-show")
    fireEvent.pointerLeave(frame())
    expect(frame().dataset.motion).toBe("playing")
    expect(document.querySelector(".hf-paused")).not.toHaveAttribute("data-show")
  })

  it("touch does not pause the sequence", async () => {
    const world = motionWorld({ fineHover: false })
    await renderLanding()
    world.showFrame(1)
    fireEvent.pointerEnter(frame())
    expect(frame().dataset.motion).toBe("playing")
  })

  it("window blur pauses without the Paused label, focus resumes", async () => {
    const world = motionWorld()
    await renderLanding()
    world.showFrame(1)
    act(() => void window.dispatchEvent(new Event("blur")))
    expect(frame().dataset.motion).toBe("paused")
    expect(document.querySelector(".hf-paused")).not.toHaveAttribute("data-show")
    act(() => void window.dispatchEvent(new Event("focus")))
    expect(frame().dataset.motion).toBe("playing")
  })

  it("Replay is shown when motion is allowed and fades before rebuilding", async () => {
    const world = motionWorld()
    await renderLanding()
    world.showFrame(1)
    const replay = screen.getByRole("button", { name: "Replay animation" })
    expect(replay).toBeVisible()
    fireEvent.click(replay)
    expect(frame().dataset.motion).toBe("rewinding")
    fireEvent.click(replay)
    const fades = world.animations.filter((a) => a.element.classList.contains("hf-body"))
    expect(fades).toHaveLength(1)
  })

  it("turning reduced motion on mid-run finishes the run, hides Replay and drops motion-ok", async () => {
    const world = motionWorld()
    await renderLanding()
    world.showFrame(1)
    world.setReduce(true)
    expect(frame().dataset.motion).toBe("end")
    for (const a of sceneAnimations(world.animations)) expect(a.calls).toContain("finish")
    expect(document.documentElement).not.toHaveClass("motion-ok")
    expect(document.querySelector('button[aria-label="Replay animation"]')).toHaveAttribute("hidden")
  })

  it("under reduced motion the frame rests at the end, Replay is hidden, and turning it off shows Replay without replaying", async () => {
    const world = motionWorld({ reduce: true })
    await renderLanding()
    world.showFrame(1)
    expect(frame().dataset.motion).toBe("end")
    expect(world.animations).toHaveLength(0)
    expect(document.querySelector('button[aria-label="Replay animation"]')).toHaveAttribute("hidden")
    world.setReduce(false)
    expect(screen.getByRole("button", { name: "Replay animation" })).toBeVisible()
    expect(world.animations).toHaveLength(0)
  })

  it("leaving the page tears down the player", async () => {
    const world = motionWorld()
    const view = render(
      <MemoryRouter>
        <LandingContent path="/" signedIn={false} />
      </MemoryRouter>
    )
    await act(async () => {
      await vi.advanceTimersByTimeAsync(350)
    })
    world.showFrame(1)
    view.unmount()
    for (const a of sceneAnimations(world.animations)) expect(a.calls).toContain("cancel")
  })

  it("adds motion-ready for scroll reveals and marks sections in view revealed at once", async () => {
    motionWorld()
    await renderLanding()
    expect(document.documentElement).toHaveClass("motion-ready")
    // jsdom lays everything out at top 0, inside the fold.
    for (const section of document.querySelectorAll("[data-reveal]")) expect(section).toHaveAttribute("data-revealed")
  })
})
