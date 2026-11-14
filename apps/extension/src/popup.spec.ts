// @ts-expect-error -- Vite serves the popup's markup as raw text in the test.
import popupHtml from "./popup.html?raw"

import { readFileSync } from "node:fs"
import { join } from "node:path"

import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"

/**
 * The popup renders from the real `popup.html` body, so a row, a note or a
 * button the markup does not have is caught here rather than in the browser.
 * The run arrives the way the worker delivers it: from `storage.session` on
 * open, and through `storage.onChanged` afterwards.
 */
function popupBody(): string {
  const match = /<body>([\s\S]*)<\/body>/i.exec(popupHtml)
  if (match === null) throw new Error("popup.html has no body")
  return match[1]!
}

const APPLICATION = { id: "6f1c2a4e-0000-4000-8000-000000000001", company: "Acme Payments", roleTitle: "Senior Frontend Engineer" }
const ACTIVE_TAB = 7

const PLAN_WITH_DOCUMENTS: EveFillPlanSummary = {
  ok: true,
  application: APPLICATION,
  fields: 2,
  values: [{ ref: "f0", label: "First name", value: "Ada", kind: "text" }],
  documents: [{ ref: "f1", label: "Resume", document: "resume" }],
  unanswered: [],
}

const PLAN_WITHOUT_DOCUMENTS: EveFillPlanSummary = {
  ok: true,
  application: APPLICATION,
  fields: 1,
  values: [{ ref: "f0", label: "First name", value: "Ada", kind: "text" }],
  documents: [],
  unanswered: [],
}

const PLAN_EMPTY: EveFillPlanSummary = { ok: true, application: APPLICATION, fields: 3, values: [], documents: [], unanswered: [] }

type Changes = Record<string, { oldValue?: unknown; newValue?: unknown }>
type ChangeListener = (changes: Changes, areaName: string) => void

interface StubOptions {
  origin?: string | null
  plan?: EveFillPlanSummary | (() => Promise<EveFillPlanSummary>)
  ack?: EveFillApplyAck
  /** The record the worker writes when a start is claimed. */
  appliedRun?: EveFillRun
  run?: EveFillRun | null
  activeTabId?: number | null
  stopAnswer?: () => Promise<unknown>
}

function aRun(overrides: Partial<EveFillRun> = {}): EveFillRun {
  return {
    id: "run-1",
    status: "filling",
    tabId: ACTIVE_TAB,
    url: "https://employer.example/apply",
    application: APPLICATION,
    total: 7,
    completed: 2,
    current: { index: 2, kind: "value", label: "First name" },
    summary: null,
    error: null,
    startedAt: 1,
    updatedAt: Date.now(),
    ...overrides,
  }
}

function summary(overrides: Partial<EveFillRunSummary> = {}): EveFillRunSummary {
  return { fields: 3, filled: 3, documents: 0, attached: 0, unanswered: 0, mismatched: [], failures: [], ...overrides }
}

function stubChrome(options: StubOptions = {}) {
  const sent: EveExtensionRequest[] = []
  const listeners: ChangeListener[] = []
  const state = {
    origin: options.origin === undefined ? "https://eve.example.com" : options.origin,
    run: options.run ?? null,
    permission: true,
  }

  const stub = {
    runtime: {
      sendMessage: vi.fn(async (message: EveExtensionRequest) => {
        sent.push(message)
        if (message.type === "FILL_PLAN") {
          return typeof options.plan === "function" ? options.plan() : (options.plan ?? PLAN_WITH_DOCUMENTS)
        }
        if (message.type === "FILL_APPLY") {
          const ack = options.ack ?? { ok: true, runId: "run-1" }
          if (ack.ok && options.appliedRun !== undefined) state.run = { ...options.appliedRun }
          return ack
        }
        return options.stopAnswer === undefined ? { ok: true } : options.stopAnswer()
      }),
    },
    storage: {
      local: { get: vi.fn(async () => (state.origin === null ? {} : { eveOrigin: state.origin })) },
      session: { get: vi.fn(async (key: string) => (key === "fillRun" && state.run !== null ? { fillRun: state.run } : {})) },
      onChanged: { addListener: (fn: ChangeListener) => listeners.push(fn) },
    },
    tabs: { query: vi.fn(async () => (options.activeTabId === null ? [] : [{ id: options.activeTabId ?? ACTIVE_TAB }])) },
    permissions: { request: vi.fn(async () => state.permission) },
  }

  return {
    stub,
    sent,
    state,
    /** Delivers a `fillRun` change the way `chrome.storage.onChanged` does. */
    fire: (run: EveFillRun | null) => {
      state.run = run
      for (const listener of listeners) listener({ fillRun: { oldValue: undefined, newValue: run } }, "session")
    },
  }
}

type Harness = ReturnType<typeof stubChrome>

const flush = (): Promise<void> => new Promise((resolve) => setTimeout(resolve, 0))

async function open(options: StubOptions = {}): Promise<Harness> {
  const harness = stubChrome(options)
  document.body.innerHTML = popupBody()
  ;(globalThis as unknown as { chrome: typeof chrome }).chrome = harness.stub as unknown as typeof chrome
  vi.resetModules()
  await import("./popup.js")
  await flush()
  await flush()
  return harness
}

const element = <T extends HTMLElement>(id: string): T => {
  const found = document.getElementById(id)
  if (found === null) throw new Error(`missing #${id}`)
  return found as T
}

const statusText = (): string => element("status-text").textContent ?? ""
const resultLines = (): string[] => [...document.querySelectorAll("#result-lines li")].map((line) => line.textContent ?? "")
const progressText = (): string => element("progress-text").textContent ?? ""
const progress = (): HTMLProgressElement => element("progress") as HTMLProgressElement
const stopButton = (): HTMLButtonElement => element("stop")
const applyButton = (): HTMLButtonElement => element("apply")
const fillButton = (): HTMLButtonElement => element("fill")

/** An element is visible when neither it nor an ancestor carries `hidden`. */
function visible(target: Element): boolean {
  for (let node: Element | null = target; node !== null; node = node.parentElement) {
    if (node instanceof HTMLElement && node.hidden) return false
  }
  return true
}

const primaries = (): Element[] => [...document.querySelectorAll(".btn-primary")].filter((node) => visible(node))

/** Review the page, which is the only way a plan reaches the popup. */
async function review(): Promise<void> {
  fillButton().click()
  await flush()
  await flush()
}

beforeEach(() => {
  vi.resetModules()
})

afterEach(() => {
  delete (globalThis as unknown as { chrome?: typeof chrome }).chrome
  vi.restoreAllMocks()
})

describe("the popup's review (ADR 0016: the page label next to the prepared PDF)", () => {
  it("renders one row per planned document without throwing", async () => {
    await open()
    await review()

    expect(document.querySelectorAll("#review-values li")).toHaveLength(2)
    const rows = [...document.querySelectorAll("#review-values li")].map((row) => row.textContent ?? "")
    expect(rows[1]).toContain("Resume")
    expect(rows[1]).toContain("will attach the prepared resume PDF")
  })

  it("approves every reviewed ref, the document refs included", async () => {
    const { sent } = await open()
    await review()

    expect(applyButton().disabled).toBe(false)
    expect(applyButton().textContent).toBe("Fill these values and documents (2)")

    applyButton().click()
    await flush()
    expect(sent.filter((message) => message.type === "FILL_APPLY")).toEqual([{ type: "FILL_APPLY", refs: ["f0", "f1"] }])
  })

  it("shows the upload note above the list, and only when the plan has documents", async () => {
    await open()
    await review()
    const note = element("upload-note")
    expect(note.hidden).toBe(false)
    expect(note.textContent).toBe("Attaching a file can send it to the employer's site right away, before you submit.")
    // A2: both safety notes sit above the rows they qualify.
    const values = element("review-values")
    expect(note.compareDocumentPosition(values) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy()
    expect(element("page-note").compareDocumentPosition(values) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy()

    delete (globalThis as unknown as { chrome?: typeof chrome }).chrome
    await open({ plan: PLAN_WITHOUT_DOCUMENTS })
    await review()
    expect(element("upload-note").hidden).toBe(true)
  })

  it("names a document that failed to attach, from the record a reopened popup reads", async () => {
    const failed = aRun({
      status: "done",
      completed: 2,
      current: null,
      summary: summary({ fields: 2, filled: 1, documents: 1, attached: 0, failures: [{ ref: "f1", document: "resume", reason: "not_available" }] }),
    })
    await open({ run: failed })

    expect(resultLines()).toContain("Attached 0 of 1 document(s); attach the rest yourself.")
    expect(resultLines()).toContain("Resume was not attached: Eve has no prepared PDF for it.")
  })
})

describe("U1-U4: the popup renders the run it is given", () => {
  it("U1: shows the item in progress with the progress it has already made", async () => {
    await open({ run: aRun() })

    expect(statusText()).toBe("Filling 3 of 7: First name")
    expect(progressText()).toBe("3 of 7")
    expect(progress().value).toBe(2)
    expect(progress().max).toBe(7)
    expect(stopButton().hidden).toBe(false)
    expect(visible(stopButton())).toBe(true)
  })

  it("U2: names a document step by the prepared PDF", async () => {
    await open({ run: aRun({ current: { index: 5, kind: "resume", label: "Resume" } }) })
    expect(statusText()).toBe("Attaching 6 of 7: Resume")
    expect(progressText()).toBe("6 of 7")
  })

  it("U3: reopens a stored filling run with no message, then follows storage", async () => {
    const harness = await open({ run: aRun() })
    expect(harness.sent).toEqual([])
    expect(statusText()).toBe("Filling 3 of 7: First name")

    harness.fire(aRun({ completed: 5, current: { index: 5, kind: "cover_letter", label: "Cover letter" } }))
    expect(statusText()).toBe("Attaching 6 of 7: Cover letter")
    expect(progressText()).toBe("6 of 7")
    expect(progress().value).toBe(5)
  })

  it("U4: each terminal status renders its copy and hides Stop", async () => {
    const done = await open({ run: aRun({ status: "done", completed: 7, current: null, summary: summary({ filled: 3 }) }) })
    expect(done.state.run).not.toBeNull()
    expect(statusText()).toBe("Matched Acme Payments · Senior Frontend Engineer.")
    expect(resultLines()).toEqual(["Filled 3 of 3 fields."])
    expect(stopButton().hidden).toBe(true)
    expect(element("status-icon").classList.contains("is-success")).toBe(true)

    delete (globalThis as unknown as { chrome?: typeof chrome }).chrome
    await open({
      run: aRun({
        status: "stopped",
        completed: 4,
        current: null,
        summary: summary({ filled: 2, documents: 1, attached: 1 }),
      }),
    })
    expect(statusText()).toBe("Stopped after 4 of 7. Nothing was submitted.")
    expect(resultLines()).toEqual(["What was filled stays on the page.", "Attached documents stay on the page; remove them there if you do not want them sent."])
    expect(stopButton().hidden).toBe(true)

    delete (globalThis as unknown as { chrome?: typeof chrome }).chrome
    await open({ run: aRun({ status: "failed", completed: 1, current: null, error: "The tab was closed while filling. Nothing was submitted." }) })
    expect(statusText()).toBe("The tab was closed while filling. Nothing was submitted.")
    expect(element("status-icon").classList.contains("is-destructive")).toBe(true)
    expect(stopButton().hidden).toBe(true)
  })
})

describe("U5-U6: Stop sends one message, and only when the Candidate means it", () => {
  /** Starts a fill from the popup, so the Stop button replaces the Fill button the Candidate pressed. */
  async function startFill(overrides: Partial<EveFillRun> = {}): Promise<Harness> {
    const harness = await open({ appliedRun: aRun(overrides) })
    await review()
    applyButton().click()
    await flush()
    await flush()
    return harness
  }

  it("U5: one accepted click sends one FILL_STOP and shows Stopping…", async () => {
    let clock = 1_000_000
    vi.spyOn(Date, "now").mockImplementation(() => clock)
    const harness = await startFill()
    expect(stopButton().hidden).toBe(false)

    clock += 800
    stopButton().click()
    await flush()

    expect(harness.sent.filter((message) => message.type === "FILL_STOP")).toHaveLength(1)
    expect(stopButton().textContent).toBe("Stopping…")
    expect(stopButton().getAttribute("aria-disabled")).toBe("true")

    stopButton().click()
    await flush()
    expect(harness.sent.filter((message) => message.type === "FILL_STOP")).toHaveLength(1)
  })

  it("U6: ignores the arming window, a double click and a held key", async () => {
    let clock = 1_000_000
    vi.spyOn(Date, "now").mockImplementation(() => clock)
    const harness = await startFill()

    // Inside the 700 ms window the second half of the Fill click must not stop anything.
    stopButton().click()
    await flush()
    expect(harness.sent.filter((message) => message.type === "FILL_STOP")).toHaveLength(0)
    expect(stopButton().getAttribute("aria-disabled")).toBe("true")

    clock += 800
    stopButton().dispatchEvent(new MouseEvent("click", { bubbles: true, detail: 2 }))
    await flush()
    expect(harness.sent.filter((message) => message.type === "FILL_STOP")).toHaveLength(0)

    // A held Enter repeats the keydown; the click it synthesises is not a new choice.
    stopButton().dispatchEvent(new KeyboardEvent("keydown", { key: "Enter", repeat: true, bubbles: true }))
    stopButton().click()
    await flush()
    expect(harness.sent.filter((message) => message.type === "FILL_STOP")).toHaveLength(0)

    stopButton().dispatchEvent(new KeyboardEvent("keyup", { key: "Enter", bubbles: true }))
    stopButton().click()
    await flush()
    expect(harness.sent.filter((message) => message.type === "FILL_STOP")).toHaveLength(1)
  })
})

describe("U7-U9: announcements, one start per click, and focus", () => {
  it("U7: seven fast items announce at most twice, and a terminal state always lands", async () => {
    let clock = 1_000_000
    vi.spyOn(Date, "now").mockImplementation(() => clock)
    const harness = await open({ run: aRun({ current: { index: 0, kind: "value", label: "Field 1" }, completed: 0 }) })
    const seen = new Set<string>([statusText()])
    const counters: string[] = []

    for (let index = 1; index < 7; index++) {
      clock += 50
      harness.fire(aRun({ completed: index, current: { index, kind: "value", label: `Field ${index + 1}` } }))
      seen.add(statusText())
      counters.push(progressText())
    }

    expect(counters).toEqual(["2 of 7", "3 of 7", "4 of 7", "5 of 7", "6 of 7", "7 of 7"])
    expect(seen.size).toBeLessThanOrEqual(2)

    harness.fire(aRun({ status: "done", completed: 7, current: null, summary: summary() }))
    expect(statusText()).toBe("Matched Acme Payments · Senior Frontend Engineer.")
  })

  it("U8: a double click on Fill sends one FILL_APPLY", async () => {
    const harness = await open()
    await review()

    applyButton().click()
    applyButton().click()
    await flush()

    expect(harness.sent.filter((message) => message.type === "FILL_APPLY")).toHaveLength(1)
  })

  it("U9: names every control, keeps the live region, and moves focus with the run", async () => {
    const harness = await open({ appliedRun: aRun() })
    expect(element("status").getAttribute("role")).toBe("status")
    expect(element("status").getAttribute("aria-live")).toBe("polite")
    expect(stopButton().getAttribute("aria-label")).toBe("Stop filling")
    expect(stopButton().textContent).toBe("Stop")
    expect(progress().getAttribute("aria-labelledby")).toBe("progress-text")
    expect(element("origin").getAttribute("aria-label") ?? element("origin").id).toBe("origin")

    await review()
    applyButton().click()
    await flush()
    await flush()
    expect(document.activeElement).toBe(stopButton())

    harness.fire(aRun({ status: "done", completed: 7, current: null, summary: summary() }))
    expect(document.activeElement).toBe(fillButton())
  })
})

describe("U10: whose run the popup is looking at", () => {
  it("shows another tab's live run with Stop, and hides its result", async () => {
    const harness = await open({ run: aRun({ tabId: 99, completed: 3 }) })
    expect(statusText()).toBe("A fill is running in another tab. 3 of 7 done.")
    expect(visible(stopButton())).toBe(true)
    expect(stopButton().getAttribute("aria-disabled")).toBeNull()
    expect(progressText()).toBe("3 of 7")

    const sentBefore = harness.sent.length
    stopButton().click()
    await flush()
    expect(harness.sent.length).toBe(sentBefore + 1)
    expect(harness.sent.at(-1)).toEqual({ type: "FILL_STOP" })

    harness.fire(aRun({ tabId: 99, status: "done", completed: 7, current: null, summary: summary() }))
    expect(element("status").hidden).toBe(true)
    expect(stopButton().hidden).toBe(true)
    expect(fillButton().textContent).toBe("Review values")
  })

  it("renders a run older than 60 s as interrupted and sends one FILL_STOP", async () => {
    const clock = 1_000_000
    vi.spyOn(Date, "now").mockImplementation(() => clock)
    const stale = aRun({ updatedAt: clock - 61_000 })
    const harness = await open({ run: stale })

    expect(statusText()).toBe("Filling was interrupted after 2 of 7. Nothing was submitted. Check the page, then fill again.")
    expect(harness.sent.filter((message) => message.type === "FILL_STOP")).toHaveLength(1)
    expect(stopButton().hidden).toBe(true)

    // The same record arriving again is not a second Stop.
    harness.fire({ ...stale, updatedAt: stale.updatedAt })
    expect(harness.sent.filter((message) => message.type === "FILL_STOP")).toHaveLength(1)
  })
})

describe("U11: reduced motion is the default rendering", () => {
  it("declares every transition and animation inside prefers-reduced-motion: no-preference", () => {
    const css = readFileSync(join(process.cwd(), "src", "popup.css"), "utf8")
    const media = /@media\s*\(prefers-reduced-motion:\s*no-preference\)\s*\{([\s\S]*)\}\s*$/.exec(css)
    expect(media).not.toBeNull()
    const outside = css.replace(media?.[0] ?? "", "")
    expect(outside).not.toMatch(/[\s;{]transition:/)
    expect(outside).not.toMatch(/[\s;{]animation:/)
    expect(media?.[1]).toContain("animation: spin")
    expect(media?.[1]).toContain("transform: scale(0.97)")
  })
})

describe("A2: the DOM order, the one filled primary, and the quiet sensitive badge", () => {
  it("shows exactly one filled primary in every view that names one", async () => {
    const views: Array<{ view: string; options: StubOptions; primaries: number }> = [
      { view: "V0 not connected", options: { origin: null }, primaries: 1 },
      { view: "V1 connected, idle", options: {}, primaries: 1 },
      { view: "V2 planning", options: { plan: () => new Promise<EveFillPlanSummary>(() => {}) }, primaries: 0 },
      { view: "V3 review", options: {}, primaries: 1 },
      { view: "V4 review empty", options: { plan: PLAN_EMPTY }, primaries: 0 },
      { view: "V5 filling, before the first item", options: { run: aRun({ completed: 0, current: null }) }, primaries: 0 },
      { view: "V6 filling a value", options: { run: aRun() }, primaries: 0 },
      { view: "V7 filling a document", options: { run: aRun({ current: { index: 5, kind: "resume", label: "Resume" } }) }, primaries: 0 },
      { view: "V8 stopping", options: { run: aRun({ status: "stopping" }) }, primaries: 0 },
      { view: "V9 done clean", options: { run: aRun({ status: "done", current: null, summary: summary() }) }, primaries: 1 },
      {
        view: "V10 done with notes",
        options: { run: aRun({ status: "done", current: null, summary: summary({ unanswered: 2 }) }) },
        primaries: 1,
      },
      { view: "V11 stopped", options: { run: aRun({ status: "stopped", completed: 3, current: null, summary: summary() }) }, primaries: 1 },
      { view: "V12 failed", options: { run: aRun({ status: "failed", current: null, error: "No form fields found on this page." }) }, primaries: 1 },
      { view: "V13 another tab", options: { run: aRun({ tabId: 99 }) }, primaries: 0 },
    ]

    const counts: string[] = []
    for (const entry of views) {
      delete (globalThis as unknown as { chrome?: typeof chrome }).chrome
      await open(entry.options)
      // The planning and review views are reached by pressing Review values.
      if (/^V[234] /.test(entry.view)) await review()
      counts.push(`${entry.view}: ${primaries().length} (expected ${entry.primaries})`)
    }
    expect(counts).toEqual(views.map((entry) => `${entry.view}: ${entry.primaries} (expected ${entry.primaries})`))
  })

  it("masks a sensitive value and marks it in words, with no red", async () => {
    const harness = await open({
      plan: {
        ok: true,
        application: APPLICATION,
        fields: 1,
        values: [
          { ref: "f0", label: "Gender", value: "Woman", kind: "select" },
          { ref: "f1", label: "First name", value: "Ada", kind: "text" },
        ],
        documents: [],
        unanswered: [],
      },
    })
    await review()

    const rows = [...document.querySelectorAll("#review-values li")]
    const sensitive = rows[0] as HTMLElement
    expect(sensitive.querySelector(".sensitive")?.textContent).toBe("sensitive")
    expect(sensitive.querySelector(".review-value")?.textContent).toBe("•••••")
    expect((rows[1] as HTMLElement).querySelector(".sensitive")).toBeNull()
    expect((rows[1] as HTMLElement).querySelector(".review-value")?.textContent).toBe("Ada")

    // The badge is muted, not red: no destructive token reaches it.
    const css = readFileSync(join(process.cwd(), "src", "popup.css"), "utf8")
    const badge = /\.sensitive\s*\{([^}]*)\}/.exec(css)
    expect(badge?.[1] ?? "").toContain("var(--muted)")
    expect(badge?.[1] ?? "").toContain("var(--muted-foreground)")
    expect(badge?.[1] ?? "").not.toMatch(/destructive|--warning/)
    expect(harness.sent.filter((message) => message.type === "FILL_PLAN")).toHaveLength(1)
  })
})
