import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"

type MessageListener = (message: unknown, sender: unknown, sendResponse: (response: unknown) => void) => boolean | undefined

type StubOptions = Readonly<{
  origin?: string | null
  activeTab?: { id?: number; url?: string } | null
  eveTabs?: Array<{ id?: number; url?: string; discarded?: boolean }>
  createdTab?: { id?: number; status?: string; url?: string }
  bridge?: EveBridgeResult
  pageFields?: EvePageField[]
  fillResult?: EvePageFillResult
  permissions?: boolean
  downloads?: Partial<Record<EveDocumentKind, EveBridgeDownloadResult>>
  downloadThrows?: boolean
}>

const APPLICATION = { id: "6f1c2a4e-0000-4000-8000-000000000001", company: "Acme Payments", roleTitle: "Senior Frontend Engineer" }
const OK_BRIDGE: EveBridgeResult = { ok: true, status: 200, body: { application: APPLICATION, values: [], documents: [], unanswered: [] } }

function stubChrome(options: StubOptions = {}) {
  const origin = options.origin === undefined ? "https://eve.example.com" : options.origin
  const activeTab = options.activeTab === undefined ? { id: 1, url: "https://employer.example/apply?job=1#section" } : options.activeTab
  const eveTabs = options.eveTabs ?? [{ id: 2, url: `${origin ?? "https://eve.example.com"}/dashboard` }]
  const createdTab = options.createdTab ?? { id: 3, status: "complete", url: `${origin ?? "https://eve.example.com"}/dashboard` }
  const bridge = options.bridge ?? OK_BRIDGE
  const pageFields = options.pageFields ?? [{ ref: "f0", label: "First name", kind: "text", required: true }]
  const fillResult = options.fillResult ?? { filled: 1, attached: 0, unanswered: 0, mismatched: [] }
  const downloads = options.downloads ?? {}
  const sentUrls: string[] = []
  const injectedTabs: number[] = []
  const fillCalls: EvePageFillPayload[] = []
  const downloadCalls: Array<{ applicationId: string; document: EveDocumentKind }> = []
  const sessionStore = new Map<string, unknown>()
  let activeUrl = activeTab?.url ?? ""
  let listener: MessageListener | undefined

  const scripting = {
    executeScript: vi.fn(async (injection: { target?: { tabId?: number }; files?: string[]; args?: unknown[] }) => {
      if (injection.target?.tabId !== undefined) injectedTabs.push(injection.target.tabId)
      if (injection.files !== undefined) return [{ result: undefined }]
      const args = injection.args ?? []
      if (args.length === 0) return [{ result: pageFields }]
      const first = args[0] as { url?: string; values?: unknown[] } | string
      if (typeof first === "string") {
        // A document download: the bridge is called with the Application id and the document kind.
        if (options.downloadThrows === true) throw new Error("No tab with id")
        const document = args[1] as EveDocumentKind
        downloadCalls.push({ applicationId: first, document })
        return [{ result: downloads[document] ?? { ok: true, name: `${document}.pdf`, type: "application/pdf", base64: btoa("prepared bytes") } }]
      }
      if (typeof first.url === "string") {
        sentUrls.push(first.url)
        return [{ result: bridge }]
      }
      if (Array.isArray(first.values)) {
        fillCalls.push(first as EvePageFillPayload)
        return [{ result: fillResult }]
      }
      return [{ result: null }]
    }),
  }

  const stub = {
    runtime: {
      id: "eve-test-extension",
      getURL: (path: string) => `chrome-extension://eve-test-extension/${path}`,
      onMessage: { addListener: (fn: MessageListener) => (listener = fn) },
    },
    storage: {
      local: { get: vi.fn(async () => (origin === null ? {} : { eveOrigin: origin })) },
      // chrome.storage.session is in-memory per browser session; this map stands in for it.
      session: {
        get: vi.fn(async (key: string) => (sessionStore.has(key) ? { [key]: sessionStore.get(key) } : {})),
        set: vi.fn(async (items: Record<string, unknown>) => {
          for (const [key, value] of Object.entries(items)) sessionStore.set(key, value)
        }),
        remove: vi.fn(async (key: string) => {
          sessionStore.delete(key)
        }),
      },
    },
    tabs: {
      query: vi.fn(async (query: { active?: boolean; currentWindow?: boolean; url?: string }) => {
        if (query.active === true) return activeUrl === "" ? [] : [{ id: activeTab?.id, url: activeUrl }]
        if (typeof query.url === "string") return eveTabs
        return []
      }),
      create: vi.fn(async () => ({ id: createdTab.id })),
      get: vi.fn(async (id: number) => {
        if (id === createdTab.id) return createdTab
        return { id, url: activeUrl, status: "complete" }
      }),
      onUpdated: { addListener: vi.fn(), removeListener: vi.fn() },
    },
    permissions: { contains: vi.fn(async () => options.permissions ?? true) },
    scripting,
  }
  return {
    chrome: stub,
    sentUrls,
    injectedTabs,
    fillCalls,
    downloadCalls,
    getListener: () => listener,
    setActiveUrl: (url: string) => (activeUrl = url),
  }
}

type Stub = ReturnType<typeof stubChrome>

async function send(stub: Stub, message: EveExtensionRequest): Promise<unknown> {
  ;(globalThis as unknown as { chrome: typeof chrome }).chrome = stub.chrome as unknown as typeof chrome
  vi.resetModules()
  // @ts-expect-error -- background.ts is a classic injected script and has no exports.
  await import("./background.js")
  const listener = stub.getListener()
  if (listener === undefined) throw new Error("background.js did not register a message listener")
  return new Promise((resolve) => {
    listener(message, { id: "eve-test-extension", url: "chrome-extension://eve-test-extension/src/popup.html" }, (response) => resolve(response))
  })
}

describe("only the popup may ask for a fill", () => {
  it("ignores a message from a content script without injecting or calling Eve", async () => {
    const stub = stubChrome()
    ;(globalThis as unknown as { chrome: typeof chrome }).chrome = stub.chrome as unknown as typeof chrome
    vi.resetModules()
    // @ts-expect-error -- background.ts is a classic injected script and has no exports.
    await import("./background.js")
    const listener = stub.getListener()
    if (listener === undefined) throw new Error("background.js did not register a message listener")
    let answered = false
    const returned = listener({ type: "FILL_PLAN" }, { id: "eve-test-extension", url: "https://employer.example/apply" }, () => {
      answered = true
    })
    expect(returned).toBeUndefined()
    expect(answered).toBe(false)
    expect(stub.injectedTabs).toEqual([])
    expect(stub.sentUrls).toEqual([])
  })

  it("refuses a page that merely ends in /popup.html", async () => {
    const stub = stubChrome()
    ;(globalThis as unknown as { chrome: typeof chrome }).chrome = stub.chrome as unknown as typeof chrome
    vi.resetModules()
    // @ts-expect-error -- background.ts is a classic injected script and has no exports.
    await import("./background.js")
    const listener = stub.getListener()
    if (listener === undefined) throw new Error("background.js did not register a message listener")
    let answered = false
    const returned = listener({ type: "FILL_PLAN" }, { url: "https://employer.example/popup.html" }, () => {
      answered = true
    })
    expect(returned).toBeUndefined()
    expect(answered).toBe(false)
    expect(stub.injectedTabs).toEqual([])
  })
})

const plan = (stub: Stub): Promise<EveFillPlanSummary> => send(stub, { type: "FILL_PLAN" }) as Promise<EveFillPlanSummary>
const apply = (stub: Stub, refs: string[]): Promise<EveFillSummary> => send(stub, { type: "FILL_APPLY", refs }) as Promise<EveFillSummary>

beforeEach(() => {
  vi.resetModules()
})

afterEach(() => {
  delete (globalThis as unknown as { chrome?: typeof chrome }).chrome
})

describe("the background worker (ADR 0016: review first, then fill only what was approved)", () => {
  it("asks the Candidate to connect Eve first", async () => {
    const stub = stubChrome({ origin: null })
    expect(await plan(stub)).toEqual({ ok: false, error: "Connect Eve first." })
    expect(stub.fillCalls).toEqual([])
  })

  it("refuses a tab that is not a web page", async () => {
    const stub = stubChrome({ activeTab: { id: 1, url: "chrome://extensions" } })
    expect(await plan(stub)).toEqual({ ok: false, error: "This page can't be filled." })
  })

  it("routes a signed-out bridge answer to 'Sign in to Eve'", async () => {
    const stub = stubChrome({ bridge: { ok: false, status: 401, error: "unauthorized" } })
    expect(await plan(stub)).toEqual({ ok: false, error: "Sign in to Eve in this browser, then try again." })
  })

  it("routes a refused request (403) to its own sentence, not 'Eve answered 403'", async () => {
    const stub = stubChrome({ bridge: { ok: false, status: 403, error: "fill" } })
    expect(await plan(stub)).toEqual({ ok: false, error: "Eve refused this request. Nothing was filled." })
  })

  it("routes a throttled request (429) to a wait, not a generic status", async () => {
    const stub = stubChrome({ bridge: { ok: false, status: 429, error: "fill" } })
    expect(await plan(stub)).toEqual({ ok: false, error: "Eve is receiving too many fills. Wait a minute, then try again." })
  })

  it("routes network, session and csrf failures to their own sentences", async () => {
    expect(await plan(stubChrome({ bridge: { ok: false, status: 0, error: "network" } }))).toEqual({ ok: false, error: "Eve could not be reached. Nothing was filled." })
    expect(await plan(stubChrome({ bridge: { ok: false, status: 500, error: "session" } }))).toEqual({ ok: false, error: "Eve's session could not be read. Sign in to Eve, then try again." })
    expect(await plan(stubChrome({ bridge: { ok: false, status: 200, error: "csrf" } }))).toEqual({ ok: false, error: "Eve refused this request. Reload Eve, then try again." })
  })

  it("says 'Sign in to Eve' when a freshly opened Eve tab lands off-origin", async () => {
    const stub = stubChrome({ eveTabs: [], createdTab: { id: 3, status: "complete", url: "https://accounts.example.com/sign-in" } })
    expect(await plan(stub)).toEqual({ ok: false, error: "Sign in to Eve in this browser, then try again." })
  })

  it("prefers a live Eve tab over a discarded one", async () => {
    const stub = stubChrome({
      eveTabs: [
        { id: 4, url: "https://eve.example.com/dashboard", discarded: true },
        { id: 5, url: "https://eve.example.com/dashboard", discarded: false },
      ],
    })
    expect(await plan(stub)).toMatchObject({ ok: true })
    expect(stub.injectedTabs).toContain(5)
    expect(stub.injectedTabs).not.toContain(4)
  })

  it("sends origin, path and query but never the fragment", async () => {
    const stub = stubChrome()
    expect(await plan(stub)).toMatchObject({ ok: true })
    expect(stub.sentUrls).toEqual(["https://employer.example/apply?job=1"])
  })

  it("drops a username, a password and the fragment before sending the URL", async () => {
    const stub = stubChrome({ activeTab: { id: 1, url: "https://ada:secret@employer.example/apply?job=1#section" } })
    expect(await plan(stub)).toMatchObject({ ok: true })
    expect(stub.sentUrls).toEqual(["https://employer.example/apply?job=1"])
  })

  it("drops the query rather than sending a URL over the 2048-character cap", async () => {
    const stub = stubChrome({ activeTab: { id: 1, url: `https://employer.example/apply?${"a".repeat(2100)}` } })
    expect(await plan(stub)).toMatchObject({ ok: true })
    expect(stub.sentUrls).toEqual(["https://employer.example/apply"])
  })

  it("returns the plan with each value's page label and fills nothing on the first click", async () => {
    const stub = stubChrome({
      pageFields: [
        { ref: "f0", label: "First name", kind: "text", required: true },
        { ref: "f1", label: "Email", kind: "text", required: true },
      ],
      bridge: {
        ok: true,
        status: 200,
        body: {
          application: APPLICATION,
          values: [
            { ref: "f0", value: "Ada", kind: "text" },
            { ref: "f1", value: "ada@example.com", kind: "text" },
          ],
          documents: [],
          unanswered: [],
        },
      },
    })
    expect(await plan(stub)).toEqual({
      ok: true,
      application: APPLICATION,
      fields: 2,
      values: [
        { ref: "f0", label: "First name", value: "Ada", kind: "text" },
        { ref: "f1", label: "Email", value: "ada@example.com", kind: "text" },
      ],
      documents: [],
      unanswered: [],
    })
    // The first click is a review: no value reached the page.
    expect(stub.fillCalls).toEqual([])
  })

  it("fills exactly the approved refs on the second click, from the stored plan", async () => {
    const stub = stubChrome({
      pageFields: [
        { ref: "f0", label: "First name", kind: "text", required: true },
        { ref: "f1", label: "Email", kind: "text", required: true },
      ],
      bridge: {
        ok: true,
        status: 200,
        body: {
          application: APPLICATION,
          values: [
            { ref: "f0", value: "Ada", kind: "text" },
            { ref: "f1", value: "ada@example.com", kind: "text" },
          ],
          documents: [],
          unanswered: [{ ref: "f2", label: "Pronouns", detail: "No Approved Answer." }],
        },
      },
      fillResult: { filled: 1, attached: 0, unanswered: 0, mismatched: [] },
    })
    const planned = await plan(stub)
    expect(planned).toMatchObject({ ok: true, values: [{ ref: "f0" }, { ref: "f1" }] })
    expect(stub.fillCalls).toEqual([])

    expect(await apply(stub, ["f1"])).toEqual({
      ok: true,
      application: APPLICATION,
      fields: 2,
      filled: 1,
      documents: 0,
      attached: 0,
      unanswered: 0,
      mismatched: [],
      failures: [],
    })
    expect(stub.fillCalls).toHaveLength(1)
    expect(stub.fillCalls[0]?.values).toEqual([{ ref: "f1", value: "ada@example.com", kind: "text" }])
    // Unanswered refs are still handed to the page so their required outline survives.
    expect(stub.fillCalls[0]?.unanswered.map((field) => field.ref)).toEqual(["f2"])
  })

  it("ignores a ref that was never in the plan, so a forged ref fills nothing", async () => {
    const stub = stubChrome({
      bridge: { ok: true, status: 200, body: { application: APPLICATION, values: [{ ref: "f0", value: "Ada", kind: "text" }], documents: [], unanswered: [] } },
    })
    await plan(stub)
    expect(await apply(stub, ["f9"])).toEqual({ ok: false, error: "No reviewed values were approved. Nothing was filled." })
    expect(stub.fillCalls).toEqual([])
  })

  it("refuses to apply a plan that was never reviewed", async () => {
    const stub = stubChrome()
    expect(await apply(stub, ["f0"])).toEqual({ ok: false, error: "The review expired. Review the values again." })
    expect(stub.fillCalls).toEqual([])
  })

  it("refuses to apply after the tab moved to another page", async () => {
    const stub = stubChrome({
      bridge: { ok: true, status: 200, body: { application: APPLICATION, values: [{ ref: "f0", value: "Ada", kind: "text" }], documents: [], unanswered: [] } },
    })
    await plan(stub)
    stub.setActiveUrl("https://employer.example/other")
    expect(await apply(stub, ["f0"])).toEqual({ ok: false, error: "The page changed. Review the values again." })
    expect(stub.fillCalls).toEqual([])
  })

  it("downloads only the approved documents and hands them to the page filler", async () => {
    const stub = stubChrome({
      pageFields: [
        { ref: "f0", label: "First name", kind: "text", required: true },
        { ref: "f1", label: "Resume", kind: "file", required: true },
        { ref: "f2", label: "Cover Letter", kind: "file", required: false },
      ],
      bridge: {
        ok: true,
        status: 200,
        body: {
          application: APPLICATION,
          values: [{ ref: "f0", value: "Ada", kind: "text" }],
          documents: [
            { ref: "f1", document: "resume" },
            { ref: "f2", document: "cover_letter" },
          ],
          unanswered: [],
        },
      },
      fillResult: { filled: 1, attached: 1, unanswered: 0, mismatched: [] },
      downloads: { resume: { ok: true, name: "Ada Okafor - Resume.pdf", type: "application/pdf", base64: btoa("resume") } },
    })
    const planned = await plan(stub)
    expect(planned).toMatchObject({
      ok: true,
      documents: [
        { ref: "f1", label: "Resume", document: "resume" },
        { ref: "f2", label: "Cover Letter", document: "cover_letter" },
      ],
    })
    // The first click reviews documents; it downloads nothing.
    expect(stub.downloadCalls).toEqual([])

    expect(await apply(stub, ["f0", "f1"])).toEqual({
      ok: true,
      application: APPLICATION,
      fields: 3,
      filled: 1,
      documents: 1,
      attached: 1,
      unanswered: 0,
      mismatched: [],
      failures: [],
    })
    expect(stub.downloadCalls).toEqual([{ applicationId: APPLICATION.id, document: "resume" }])
    expect(stub.fillCalls[0]?.documents).toEqual([
      { ref: "f1", name: "Ada Okafor - Resume.pdf", type: "application/pdf", base64: btoa("resume") },
    ])
  })

  it("reports a failed download as unattached and keeps filling the scalar values", async () => {
    const stub = stubChrome({
      pageFields: [
        { ref: "f0", label: "First name", kind: "text", required: true },
        { ref: "f1", label: "Resume", kind: "file", required: true },
      ],
      bridge: {
        ok: true,
        status: 200,
        body: {
          application: APPLICATION,
          values: [{ ref: "f0", value: "Ada", kind: "text" }],
          documents: [{ ref: "f1", document: "resume" }],
          unanswered: [],
        },
      },
      fillResult: { filled: 1, attached: 0, unanswered: 0, mismatched: [] },
      downloads: { resume: { ok: false, status: 404, error: "not_available" } },
    })
    await plan(stub)
    expect(await apply(stub, ["f0", "f1"])).toEqual({
      ok: true,
      application: APPLICATION,
      fields: 2,
      filled: 1,
      documents: 1,
      attached: 0,
      unanswered: 0,
      mismatched: [],
      failures: [{ ref: "f1", reason: "not_available" }],
    })
    // The scalar value still reached the page; the failed document simply has no payload.
    expect(stub.fillCalls[0]?.values).toEqual([{ ref: "f0", value: "Ada", kind: "text" }])
    expect(stub.fillCalls[0]?.documents).toEqual([])
  })

  it("keeps filling the scalar values and removes the plan when the bridge throws (the Eve tab was closed)", async () => {
    const stub = stubChrome({
      pageFields: [
        { ref: "f0", label: "First name", kind: "text", required: true },
        { ref: "f1", label: "Resume", kind: "file", required: true },
      ],
      bridge: {
        ok: true,
        status: 200,
        body: {
          application: APPLICATION,
          values: [{ ref: "f0", value: "Ada", kind: "text" }],
          documents: [{ ref: "f1", document: "resume" }],
          unanswered: [],
        },
      },
      fillResult: { filled: 1, attached: 0, unanswered: 0, mismatched: [] },
      downloadThrows: true,
    })
    await plan(stub)
    expect(await apply(stub, ["f0", "f1"])).toEqual({
      ok: true,
      application: APPLICATION,
      fields: 2,
      filled: 1,
      documents: 1,
      attached: 0,
      unanswered: 0,
      mismatched: [],
      failures: [{ ref: "f1", reason: "unattached" }],
    })
    // The scalar fill still ran, with no document payload, and the plan is gone after exactly one use.
    expect(stub.fillCalls[0]?.values).toEqual([{ ref: "f0", value: "Ada", kind: "text" }])
    expect(stub.fillCalls[0]?.documents).toEqual([])
    expect(await apply(stub, ["f0", "f1"])).toEqual({ ok: false, error: "The review expired. Review the values again." })
  })

  it("reports a signed-out document download as signed_out, and still fills the values", async () => {
    const stub = stubChrome({
      pageFields: [
        { ref: "f0", label: "First name", kind: "text", required: true },
        { ref: "f1", label: "Resume", kind: "file", required: true },
      ],
      bridge: {
        ok: true,
        status: 200,
        body: {
          application: APPLICATION,
          values: [{ ref: "f0", value: "Ada", kind: "text" }],
          documents: [{ ref: "f1", document: "resume" }],
          unanswered: [],
        },
      },
      downloads: { resume: { ok: false, status: 401, error: "unauthorized" } },
    })
    await plan(stub)
    expect(await apply(stub, ["f0", "f1"])).toMatchObject({ ok: true, filled: 1, attached: 0, failures: [{ ref: "f1", reason: "signed_out" }] })
    expect(stub.fillCalls[0]?.values).toEqual([{ ref: "f0", value: "Ada", kind: "text" }])
  })

  it("reports a document the bridge found too large as too_large", async () => {
    const stub = stubChrome({
      pageFields: [
        { ref: "f0", label: "First name", kind: "text", required: true },
        { ref: "f1", label: "Resume", kind: "file", required: true },
      ],
      bridge: {
        ok: true,
        status: 200,
        body: {
          application: APPLICATION,
          values: [{ ref: "f0", value: "Ada", kind: "text" }],
          documents: [{ ref: "f1", document: "resume" }],
          unanswered: [],
        },
      },
      downloads: { resume: { ok: false, status: 200, error: "too_large" } },
    })
    await plan(stub)
    expect(await apply(stub, ["f0", "f1"])).toMatchObject({ ok: true, attached: 0, failures: [{ ref: "f1", reason: "too_large" }] })
  })
  it("keeps the plan one-shot after a document fill", async () => {
    const stub = stubChrome({
      pageFields: [{ ref: "f1", label: "Resume", kind: "file", required: true }],
      bridge: {
        ok: true,
        status: 200,
        body: {
          application: APPLICATION,
          values: [],
          documents: [{ ref: "f1", document: "resume" }],
          unanswered: [],
        },
      },
      fillResult: { filled: 0, attached: 1, unanswered: 0, mismatched: [] },
    })
    await plan(stub)
    expect(await apply(stub, ["f1"])).toMatchObject({ ok: true, documents: 1, attached: 1 })
    expect(await apply(stub, ["f1"])).toEqual({ ok: false, error: "The review expired. Review the values again." })
    expect(stub.downloadCalls).toHaveLength(1)
    expect(stub.fillCalls).toHaveLength(1)
  })

  it("returns application null from the plan when the page is not an Eve application", async () => {
    const stub = stubChrome({ bridge: { ok: true, status: 200, body: { application: null, values: [], documents: [], unanswered: [] } } })
    expect(await plan(stub)).toEqual({ ok: true, application: null, fields: 1, values: [], documents: [], unanswered: [] })
    expect(stub.fillCalls).toEqual([])
  })
})
