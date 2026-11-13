/**
 * The MV3 service worker (ADR 0016). One message from the popup, one fill:
 *
 *  1. read the form in the active employer tab (injected `dist/page.js`);
 *  2. ask Eve for the values, through the bridge in the Candidate's own Eve tab
 *     (`dist/eve-bridge.js`), which uses that tab's session;
 *  3. fill the employer tab and return a summary.
 *
 * It stores nothing but the Eve origin, keeps no answer and never clicks or
 * submits anything. A classic script with no imports; the wrapped body keeps
 * its names out of the global scope.
 */
void (() => {
  const PAGE_SCRIPT = "dist/page.js"
  const BRIDGE_SCRIPT = "dist/eve-bridge.js"
  const ORIGIN_KEY = "eveOrigin"
  const LOAD_TIMEOUT_MS = 20_000

  chrome.runtime.onMessage.addListener((message: unknown, _sender, sendResponse): boolean | undefined => {
    if (!isFillRequest(message)) return undefined
    runFill().then(sendResponse, (error: unknown) => sendResponse({ ok: false, error: failure(error) } satisfies EveFillSummary))
    // Keeps the message channel open for the asynchronous answer.
    return true
  })

  function isFillRequest(message: unknown): message is EveFillRequest {
    return typeof message === "object" && message !== null && (message as { type?: unknown }).type === "FILL_REQUEST"
  }

  function failure(error: unknown): string {
    const text = error instanceof Error ? error.message : ""
    return text === "" ? "The fill stopped unexpectedly. Nothing was submitted." : text
  }

  function webUrl(raw: string): URL | null {
    try {
      const url = new URL(raw)
      return url.protocol === "https:" || url.protocol === "http:" ? url : null
    } catch {
      return null
    }
  }

  async function eveOrigin(): Promise<string | null> {
    const stored = await chrome.storage.local.get(ORIGIN_KEY)
    const origin = stored[ORIGIN_KEY]
    return typeof origin === "string" && origin !== "" ? origin : null
  }

  /** Runs a function in a tab's isolated world and returns what it answered (a promise is awaited). */
  async function runInTab<T>(tabId: number, func: (...args: unknown[]) => unknown, args: unknown[] = []): Promise<T | null> {
    const injection = { target: { tabId }, func, args } as unknown as chrome.scripting.ScriptInjection<unknown[], unknown>
    const [first] = await chrome.scripting.executeScript(injection)
    const value = await first?.result
    return (value as T | undefined) ?? null
  }

  /** The Candidate's open Eve tab, or a new inactive one, loaded and ready for the bridge. */
  async function eveTab(origin: string): Promise<number | null> {
    let open: chrome.tabs.Tab | undefined
    try {
      const found = await chrome.tabs.query({ url: `${origin}/*` })
      open = found[0]
    } catch {
      open = undefined
    }
    if (open?.id !== undefined) {
      await waitForLoad(open.id)
      return open.id
    }
    const created = await chrome.tabs.create({ url: origin, active: false })
    if (created.id === undefined) return null
    await waitForLoad(created.id)
    return created.id
  }

  /** Resolves when the tab reports `complete`, or after the timeout (a slow Eve page still answers the fetch). */
  function waitForLoad(tabId: number): Promise<void> {
    return new Promise((resolve) => {
      let settled = false
      const finish = () => {
        if (settled) return
        settled = true
        chrome.tabs.onUpdated.removeListener(listener)
        resolve()
      }
      const listener = (id: number, info: chrome.tabs.OnUpdatedInfo) => {
        if (id === tabId && info.status === "complete") finish()
      }
      chrome.tabs.onUpdated.addListener(listener)
      chrome.tabs.get(tabId).then((tab) => {
        if (tab.status === "complete") finish()
      }, finish)
      setTimeout(finish, LOAD_TIMEOUT_MS)
    })
  }

  async function runFill(): Promise<EveFillSummary> {
    const origin = await eveOrigin()
    if (origin === null) return { ok: false, error: "Connect Eve first." }

    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true })
    if (tab?.id === undefined || typeof tab.url !== "string") return { ok: false, error: "This page can't be filled." }
    const page = webUrl(tab.url)
    if (page === null) return { ok: false, error: "This page can't be filled." }
    const tabId = tab.id

    try {
      await chrome.scripting.executeScript({ target: { tabId }, files: [PAGE_SCRIPT] })
    } catch {
      return { ok: false, error: "This page can't be filled. Try an application form in a normal tab." }
    }
    const fields = (await runInTab<EvePageField[]>(tabId, () => (globalThis as unknown as { __evePage: EvePageApi }).__evePage.read())) ?? []
    if (fields.length === 0) return { ok: false, error: "No form fields found on this page." }

    const allowed = await chrome.permissions.contains({ origins: [`${origin}/*`] })
    if (!allowed) return { ok: false, error: "Reconnect Eve to allow access to its address." }
    const eveTid = await eveTab(origin)
    if (eveTid === null) return { ok: false, error: "Open Eve in this browser, then try again." }

    try {
      await chrome.scripting.executeScript({ target: { tabId: eveTid }, files: [BRIDGE_SCRIPT] })
    } catch {
      return { ok: false, error: "Eve's tab could not be read. Reload it, then try again." }
    }
    const bridge = await runInTab<EveBridgeResult>(eveTid, (body: unknown) => (globalThis as unknown as { __eveBridge: EveBridgeApi }).__eveBridge.fill(body as EveFillBody), [
      { url: page.toString(), fields },
    ])
    if (bridge === null) return { ok: false, error: "Eve did not answer. Nothing was filled." }
    if (!bridge.ok) {
      if (bridge.error === "unauthorized") return { ok: false, error: "Sign in to Eve in this browser, then try again." }
      if (bridge.error === "network") return { ok: false, error: "Eve could not be reached. Nothing was filled." }
      return { ok: false, error: `Eve answered ${bridge.status}. Nothing was filled.` }
    }

    const plan = bridge.body
    if (plan.application === null) return { ok: true, application: null, fields: fields.length, filled: 0, unanswered: 0, mismatched: [] }
    const values = Array.isArray(plan.values) ? plan.values : []
    const unanswered = Array.isArray(plan.unanswered) ? plan.unanswered : []
    const result = await runInTab<EvePageFillResult>(tabId, (payload: unknown) => (globalThis as unknown as { __evePage: EvePageApi }).__evePage.fill(payload as EvePageFillPayload), [
      { values, unanswered },
    ])
    if (result === null) return { ok: false, error: "The page changed while Eve answered. Nothing was submitted; try again." }
    return { ok: true, application: plan.application, fields: fields.length, filled: result.filled, unanswered: result.unanswered, mismatched: result.mismatched }
  }
})()
