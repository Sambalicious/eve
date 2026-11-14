/**
 * The MV3 service worker (ADR 0016). Two messages from the popup, one fill:
 *
 *  1. FILL_PLAN reads the form in the active employer tab (injected
 *     `dist/page.js`), asks Eve for the values through the bridge in the
 *     Candidate's own Eve tab (`dist/eve-bridge.js`), and returns the plan with
 *     the page's label for every ref. It types nothing.
 *  2. FILL_APPLY carries the refs the Candidate approved in the popup. The
 *     background downloads the approved prepared documents through the same
 *     bridge, fills exactly those refs from the stored plan, and returns a
 *     summary. A document whose download fails is reported as unattached and
 *     does not stop the scalar fill.
 *
 * The plan lives in `chrome.storage.session` between the two clicks, keyed to
 * the tab and URL it was read from, so a service-worker restart loses nothing
 * and a page that changed in between is refused rather than filled. It stores
 * nothing else but the Eve origin, keeps no answer beyond the one plan, and
 * never clicks Submit or a link. It may click a checkbox or radio to set it the
 * way the Candidate would. A classic script with no imports; the wrapped body
 * keeps its names out of the global scope.
 */
void (() => {
  const PAGE_SCRIPT = "dist/page.js"
  const BRIDGE_SCRIPT = "dist/eve-bridge.js"
  const ORIGIN_KEY = "eveOrigin"
  const PLAN_KEY = "fillPlan"
  const LOAD_TIMEOUT_MS = 20_000
  const MAX_PAGE_URL = 2048
  const REF_PATTERN = /^[fr]\d{1,4}$/
  const POPUP_URL = chrome.runtime.getURL("src/popup.html")

  chrome.runtime.onMessage.addListener((message: unknown, sender, sendResponse): boolean | undefined => {
    // Only this extension's popup may ask for a fill: same extension id, no tab, and the popup's own URL.
    // A content script carries its tab and the page's URL, both of which are refused here.
    if (sender.id !== chrome.runtime.id || sender.tab !== undefined || sender.url !== POPUP_URL) return undefined
    if (!isExtensionRequest(message)) return undefined
    const answer = message.type === "FILL_PLAN" ? planFill() : applyFill(message.refs)
    answer.then(sendResponse, (error: unknown) => sendResponse({ ok: false, error: failure(error) }))
    // Keeps the message channel open for the asynchronous answer.
    return true
  })

  function isExtensionRequest(message: unknown): message is EveExtensionRequest {
    if (typeof message !== "object" || message === null) return false
    const type = (message as { type?: unknown }).type
    return type === "FILL_PLAN" || type === "FILL_APPLY"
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

  /**
   * The page as the API matches it: origin, path and query, never credentials
   * and never the fragment. A query that would exceed the cap is dropped.
   */
  function pageUrlForRequest(page: URL): string {
    const clean = new URL(page.toString())
    clean.username = ""
    clean.password = ""
    clean.hash = ""
    const base = `${clean.origin}${clean.pathname}`
    const withSearch = `${base}${clean.search}`
    return withSearch.length <= MAX_PAGE_URL ? withSearch : base
  }

  /** The request form of a stored tab URL, or null when it is not a web URL. */
  function requestUrlOf(raw: string): string | null {
    const parsed = webUrl(raw)
    return parsed === null ? null : pageUrlForRequest(parsed)
  }

  /** The Candidate's open Eve tab, or a new inactive one, loaded and ready for the bridge. `"sign_in"` means the tab left Eve's origin. */
  async function eveTab(origin: string): Promise<number | "sign_in" | null> {
    let open: chrome.tabs.Tab | undefined
    try {
      const found = await chrome.tabs.query({ url: `${origin}/*` })
      // A discarded tab has no page to inject into; prefer one that is still live.
      open = found.find((tab) => tab.id !== undefined && tab.discarded !== true) ?? found[0]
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
    const settled = await chrome.tabs.get(created.id).catch(() => null)
    // A fresh tab that lands on a sign-in page (or elsewhere) has no Eve session to use.
    if (settled !== null && typeof settled.url === "string" && !sameOrigin(settled.url, origin)) return "sign_in"
    return created.id
  }

  function sameOrigin(raw: string, origin: string): boolean {
    try {
      return new URL(raw).origin === origin
    } catch {
      return false
    }
  }

  /** Resolves when the tab reports `complete`, or after the timeout (a slow Eve page still answers the fetch). */
  function waitForLoad(tabId: number): Promise<void> {
    return new Promise((resolve) => {
      let settled = false
      let timer: ReturnType<typeof setTimeout> | undefined
      const finish = () => {
        if (settled) return
        settled = true
        if (timer !== undefined) clearTimeout(timer)
        chrome.tabs.onUpdated.removeListener(listener)
        resolve()
      }
      const listener = (id: number, info: chrome.tabs.OnUpdatedInfo) => {
        if (id === tabId && info.status === "complete") finish()
      }
      chrome.tabs.onUpdated.addListener(listener)
      timer = setTimeout(finish, LOAD_TIMEOUT_MS)
      chrome.tabs.get(tabId).then((tab) => {
        if (tab.status === "complete") finish()
      }, finish)
    })
  }

  /** The bridge's failure as a sentence the Candidate can act on. */
  function bridgeFailure(bridge: Extract<EveBridgeResult, { ok: false }>): string {
    if (bridge.error === "unauthorized" || bridge.status === 401) return "Sign in to Eve in this browser, then try again."
    if (bridge.status === 403) return "Eve refused this request. Nothing was filled."
    if (bridge.status === 429) return "Eve is receiving too many fills. Wait a minute, then try again."
    if (bridge.error === "network") return "Eve could not be reached. Nothing was filled."
    if (bridge.error === "session") return "Eve's session could not be read. Sign in to Eve, then try again."
    if (bridge.error === "csrf") return "Eve refused this request. Reload Eve, then try again."
    return `Eve answered ${bridge.status}. Nothing was filled.`
  }

  /** The active employer tab and its request URL, or a sentence saying why it cannot be read. */
  async function activePage(): Promise<{ tabId: number; url: string } | { error: string }> {
    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true })
    if (tab?.id === undefined || typeof tab.url !== "string") return { error: "This page can't be filled." }
    const page = webUrl(tab.url)
    if (page === null) return { error: "This page can't be filled." }
    return { tabId: tab.id, url: pageUrlForRequest(page) }
  }

  /** The Candidate's Eve tab, injected with the bridge, or a sentence saying why it cannot be used. */
  async function bridgeTab(): Promise<{ tabId: number } | { error: string }> {
    const origin = await eveOrigin()
    if (origin === null) return { error: "Connect Eve first." }
    const allowed = await chrome.permissions.contains({ origins: [`${origin}/*`] })
    if (!allowed) return { error: "Reconnect Eve to allow access to its address." }
    const tabId = await eveTab(origin)
    if (tabId === "sign_in") return { error: "Sign in to Eve in this browser, then try again." }
    if (tabId === null) return { error: "Open Eve in this browser, then try again." }
    try {
      await chrome.scripting.executeScript({ target: { tabId }, files: [BRIDGE_SCRIPT] })
    } catch {
      return { error: "Eve's tab could not be read. Reload it, then try again." }
    }
    return { tabId }
  }

  /** The document failure as the one reason the popup needs. No byte crosses this mapping. */
  function documentFailureReason(result: Extract<EveBridgeDownloadResult, { ok: false }>): EveDocumentFailureReason {
    if (result.error === "unauthorized" || result.status === 401) return "signed_out"
    if (result.error === "not_available" || result.status === 404) return "not_available"
    if (result.error === "too_large") return "too_large"
    return "unattached"
  }

  /**
   * Download each approved document in the Eve tab. A failure is recorded as a
   * reason and left out of the payload, so the page reports it unattached and
   * the scalar fill still runs.
   */
  async function downloadDocuments(
    tabId: number,
    applicationId: string,
    documents: readonly EveFillPlanDocument[]
  ): Promise<{ documents: EvePageDocument[]; failures: EveDocumentFailure[] }> {
    const downloaded: EvePageDocument[] = []
    const failures: EveDocumentFailure[] = []
    for (const document of documents) {
      const result = await runInTab<EveBridgeDownloadResult>(
        tabId,
        (id: unknown, kind: unknown) => (globalThis as unknown as { __eveBridge: EveBridgeApi }).__eveBridge.download(id as string, kind as EveDocumentKind),
        [applicationId, document.document]
      )
      if (result === null) {
        failures.push({ ref: document.ref, reason: "unattached" })
        continue
      }
      if (!result.ok) {
        failures.push({ ref: document.ref, reason: documentFailureReason(result) })
        continue
      }
      downloaded.push({ ref: document.ref, name: result.name, type: result.type, base64: result.base64 })
    }
    return { documents: downloaded, failures }
  }

  /** Ask Eve what it would type. This is the only step that reads the page; it never fills. */
  async function planFill(): Promise<EveFillPlanSummary> {
    // A plan from an earlier popup must not survive a new review: clear it before anything can fail.
    await chrome.storage.session.remove(PLAN_KEY)
    const origin = await eveOrigin()
    if (origin === null) return { ok: false, error: "Connect Eve first." }
    const active = await activePage()
    if ("error" in active) return { ok: false, error: active.error }

    try {
      await chrome.scripting.executeScript({ target: { tabId: active.tabId }, files: [PAGE_SCRIPT] })
    } catch {
      return { ok: false, error: "This page can't be filled. Try an application form in a normal tab." }
    }
    const fields = (await runInTab<EvePageField[]>(active.tabId, () => (globalThis as unknown as { __evePage: EvePageApi }).__evePage.read())) ?? []
    if (fields.length === 0) return { ok: false, error: "No form fields found on this page." }

    const eve = await bridgeTab()
    if ("error" in eve) return { ok: false, error: eve.error }
    const bridge = await runInTab<EveBridgeResult>(eve.tabId, (body: unknown) => (globalThis as unknown as { __eveBridge: EveBridgeApi }).__eveBridge.fill(body as EveFillBody), [
      { url: active.url, fields },
    ])
    if (bridge === null) return { ok: false, error: "Eve did not answer. Nothing was filled." }
    if (!bridge.ok) return { ok: false, error: bridgeFailure(bridge) }

    const plan = bridge.body
    if (plan.application === null) return { ok: true, application: null, fields: fields.length, values: [], documents: [], unanswered: [] }
    // The background read the fields, so it can put the page's label next to every ref Eve answered.
    const labelOf = new Map(fields.map((field) => [field.ref, field.label]))
    const values: EveFillPlanValue[] = plan.values
      .filter((value) => labelOf.has(value.ref))
      .map((value) => ({ ref: value.ref, label: labelOf.get(value.ref) ?? "", value: value.value, kind: value.kind }))
    const documents: EveFillPlanDocument[] = (Array.isArray(plan.documents) ? plan.documents : [])
      .filter((document) => labelOf.has(document.ref))
      .map((document) => ({ ref: document.ref, label: labelOf.get(document.ref) ?? "", document: document.document }))
    const unanswered = Array.isArray(plan.unanswered) ? plan.unanswered : []
    const stored: EveStoredFillPlan = { tabId: active.tabId, url: active.url, fields: fields.length, application: plan.application, values, documents, unanswered }
    await chrome.storage.session.set({ [PLAN_KEY]: stored })
    return { ok: true, application: plan.application, fields: fields.length, values, documents, unanswered }
  }

  async function storedPlan(): Promise<EveStoredFillPlan | null> {
    const stored = await chrome.storage.session.get(PLAN_KEY)
    const plan = stored[PLAN_KEY] as EveStoredFillPlan | undefined
    return plan === undefined ? null : plan
  }

  /** Fill only the refs the Candidate approved, from the plan stored on the first click. */
  async function applyFill(rawRefs: unknown): Promise<EveFillSummary> {
    const plan = await storedPlan()
    if (plan === null) return { ok: false, error: "The review expired. Review the values again." }
    // The tab must still be the page the Candidate reviewed: a new page is never filled from an old plan.
    const tab = await chrome.tabs.get(plan.tabId).catch(() => null)
    if (tab === null || typeof tab.url !== "string" || requestUrlOf(tab.url) !== plan.url) {
      await chrome.storage.session.remove(PLAN_KEY)
      return { ok: false, error: "The page changed. Review the values again." }
    }
    const approved = new Set(
      (Array.isArray(rawRefs) ? rawRefs : []).filter((ref): ref is string => typeof ref === "string" && REF_PATTERN.test(ref))
    )
    const values = plan.values.filter((value) => approved.has(value.ref))
    // Only a document the Candidate reviewed and approved is ever downloaded.
    const documents = plan.documents.filter((document) => approved.has(document.ref))
    if (values.length === 0 && documents.length === 0) {
      await chrome.storage.session.remove(PLAN_KEY)
      return { ok: false, error: "No reviewed values were approved. Nothing was filled." }
    }
    // The page only needs the ref, value and kind; the review label stays in the popup.
    const pageValues = values.map(({ ref, value, kind }) => ({ ref, value, kind }))

    // A failed download is unattached, not fatal: the scalar fill below still runs.
    let pageDocuments: EvePageDocument[] = []
    let failures: EveDocumentFailure[] = []
    if (documents.length > 0) {
      try {
        const eve = await bridgeTab()
        if ("error" in eve) {
          // No Eve tab means no document can be fetched; every approved document is unattached.
          failures = documents.map((document) => ({ ref: document.ref, reason: "unattached" }))
        } else {
          const download = await downloadDocuments(eve.tabId, plan.application.id, documents)
          pageDocuments = download.documents
          failures = download.failures
        }
      } catch {
        // A closed Eve tab throws out of the bridge call: the values still belong on the page.
        failures = documents.map((document) => ({ ref: document.ref, reason: "unattached" }))
      }
    }

    let result: EvePageFillResult | null
    try {
      result = await runInTab<EvePageFillResult>(plan.tabId, (payload: unknown) => (globalThis as unknown as { __evePage: EvePageApi }).__evePage.fill(payload as EvePageFillPayload), [
        { values: pageValues, documents: pageDocuments, unanswered: plan.unanswered },
      ])
    } catch {
      await chrome.storage.session.remove(PLAN_KEY)
      return { ok: false, error: "The page changed while you reviewed. Nothing was filled; review again." }
    }
    // A plan is one-shot: a second click cannot reuse values from a stale review.
    await chrome.storage.session.remove(PLAN_KEY)
    if (result === null) return { ok: false, error: "The page changed while you reviewed. Nothing was filled; review again." }
    return {
      ok: true,
      application: plan.application,
      fields: plan.fields,
      filled: result.filled,
      documents: documents.length,
      attached: result.attached,
      unanswered: result.unanswered,
      mismatched: result.mismatched,
      failures,
    }
  }
})()
