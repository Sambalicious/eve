/**
 * The popup: connect an Eve origin, review what Eve would type, then watch the
 * background fill it (ADR 0016).
 *
 * The popup no longer owns a fill. It renders `fillRun` from
 * `chrome.storage.session` and re-renders whenever that record changes, so a
 * popup that closes mid-run loses nothing and reopening shows the live run.
 */
import { eveOriginOf } from "./origin.js"
import { isSensitiveLabel, maskedValue } from "./review.js"

/** A stored `filling` run older than this has lost its worker: the popup says so. */
const STALE_MS = 60_000
/** A popup announces at most one status change per this long, except a terminal one. */
const ANNOUNCE_MS = 2_000
/** The Stop button ignores a click for this long after it appears: the second click of the former Fill button. */
const ARM_MS = 700
/** An item line names the field in progress, cut short. A value never appears in it. */
const MAX_ITEM_LABEL = 40

void (() => {
  const ORIGIN_KEY = "eveOrigin"
  const RUN_KEY = "fillRun"
  const TERMINAL: ReadonlySet<EveFillRunStatus> = new Set(["done", "stopped", "failed"])

  type Tone = "muted" | "success" | "warning" | "destructive"
  type Icon = "info" | "spinner" | "check" | "alert" | "stop" | "x"

  /** The plan on screen. It lives only in this popup's memory, as before. */
  interface ReviewedPlan {
    application: EveFillApplication
    values: EveFillPlanValue[]
    documents: EveFillPlanDocument[]
    unanswered: EvePageUnanswered[]
  }

  type View =
    | { kind: "idle" }
    | { kind: "planning" }
    | { kind: "review" }
    | { kind: "notice" }
    | { kind: "active"; run: EveFillRun }
    | { kind: "other-tab"; run: EveFillRun }
    | { kind: "terminal"; run: EveFillRun }
    | { kind: "interrupted"; run: EveFillRun }

  function element<T extends HTMLElement | SVGElement>(id: string): T {
    const found = document.getElementById(id)
    if (found === null) throw new Error(`missing #${id}`)
    return found as T
  }

  const connection = element<HTMLParagraphElement>("connection")
  const address = element<HTMLInputElement>("origin")
  const connectButton = element<HTMLButtonElement>("connect")
  const reviewButton = element<HTMLButtonElement>("fill")
  const applyButton = element<HTMLButtonElement>("apply")
  const stopButton = element<HTMLButtonElement>("stop")
  const bar = element<HTMLElement>("bar")
  const status = element<HTMLElement>("status")
  const statusText = element<HTMLParagraphElement>("status-text")
  const statusIcon = element<SVGSVGElement>("status-icon")
  const statusIconUse = statusIcon.querySelector("use")
  const resultLines = element<HTMLUListElement>("result-lines")
  const progressBlock = element<HTMLElement>("progress-block")
  const progressText = element<HTMLParagraphElement>("progress-text")
  const progress = element<HTMLProgressElement>("progress")
  const reviewSection = element<HTMLElement>("review")
  const reviewSummary = element<HTMLParagraphElement>("review-summary")
  const reviewValues = element<HTMLUListElement>("review-values")
  const reviewUnanswered = element<HTMLParagraphElement>("review-unanswered")
  const uploadNote = element<HTMLParagraphElement>("upload-note")
  const pageNote = element<HTMLParagraphElement>("page-note")

  /** The saved Eve origin, or null when the extension is not connected. */
  let connected: string | null = null
  /** The review on screen, if any. FILL_APPLY carries exactly its refs. */
  let plan: ReviewedPlan | null = null
  /** True between the FILL_APPLY click and the run record it creates. */
  let planning = false
  /** One sentence that is not a run: a connection result, a review refusal. */
  let notice: { text: string; tone: "info" | "error" } | null = null
  /** The stored run. The popup is a view of this record and of nothing else. */
  let run: EveFillRun | null = null
  let activeTabId: number | null = null

  /** Set synchronously before an await, so two clicks in one tick send one FILL_APPLY. */
  let busy = false
  /** Set once a start is claimed, so the next Stop-able view takes focus. */
  let pendingStopFocus = false

  let stopVisible = false
  let stopAccepted = false
  let stopArmedUntil = 0
  let armTimer: ReturnType<typeof setTimeout> | undefined
  let repeatedKey = false

  let seenRunId: string | null = null
  let staleStopSent: string | null = null
  let lastAnnounceAt = 0
  let renderedKind: View["kind"] = "idle"

  function send<T>(message: EveExtensionRequest): Promise<T | undefined> {
    try {
      return (chrome.runtime.sendMessage(message) as Promise<unknown>).then(
        (answer: unknown) => answer as T | undefined,
        () => undefined
      )
    } catch {
      return Promise.resolve(undefined)
    }
  }

  function matchedName(application: EveFillApplication): string {
    const matched = [application.company, application.roleTitle].filter((part): part is string => part !== null && part !== "").join(" · ")
    return matched === "" ? "Matched your Eve application" : `Matched ${matched}`
  }

  /** What the review says a document field will receive. The file's name is unknown until it is downloaded. */
  function documentSentence(documentKind: EveDocumentKind): string {
    return documentKind === "resume" ? "will attach the prepared resume PDF" : "will attach the prepared cover letter PDF"
  }

  /** One sentence for a document that stayed unattached. `document` comes from the record, so a reopen still names it. */
  function documentFailureLine(failure: EveDocumentFailure): string {
    const name = failure.document === "resume" ? "Resume" : "Cover letter"
    if (failure.reason === "signed_out") return `${name} was not attached: sign in to Eve and try again.`
    if (failure.reason === "not_available") return `${name} was not attached: Eve has no prepared PDF for it.`
    if (failure.reason === "too_large") return `${name} was not attached: the file is too large.`
    return `${name} was not attached. Attach it yourself.`
  }

  /** One review row: the page's own label, the value (masked when sensitive), and the quiet mark. */
  function reviewRow(value: EveFillPlanValue): HTMLLIElement {
    const row = document.createElement("li")
    const label = document.createElement("span")
    label.className = "review-label"
    label.textContent = value.label === "" ? value.ref : value.label
    const shown = document.createElement("span")
    shown.className = "review-value"
    const sensitive = isSensitiveLabel(value.label)
    shown.textContent = sensitive ? maskedValue(value.value) : value.value
    row.append(label, shown)
    if (sensitive) {
      const mark = document.createElement("span")
      mark.className = "sensitive"
      mark.textContent = "sensitive"
      label.append(mark)
    }
    return row
  }

  /** One document row: the page field that asked for it and which prepared PDF will go there. */
  function reviewDocumentRow(planned: EveFillPlanDocument): HTMLLIElement {
    const row = document.createElement("li")
    const label = document.createElement("span")
    label.className = "review-label"
    label.textContent = planned.label === "" ? planned.ref : planned.label
    const shown = document.createElement("span")
    shown.className = "review-value"
    shown.textContent = documentSentence(planned.document)
    row.append(label, shown)
    return row
  }

  function approvedRefs(): string[] {
    if (plan === null) return []
    return [...plan.values.map((value) => value.ref), ...plan.documents.map((document) => document.ref)]
  }

  /** The item line: the plan's label, cut to 40 characters. A field value never goes here. */
  function itemLine(current: EveFillRunCurrent, total: number): string {
    const number = current.index + 1
    if (current.kind === "resume") return `Attaching ${number} of ${total}: Resume`
    if (current.kind === "cover_letter") return `Attaching ${number} of ${total}: Cover letter`
    const raw = current.label.trim()
    const label = raw === "" ? "a field" : raw.length > MAX_ITEM_LABEL ? `${raw.slice(0, MAX_ITEM_LABEL)}…` : raw
    return `Filling ${number} of ${total}: ${label}`
  }

  /** The result lines a finished run leaves under its headline. */
  function resultOf(finished: EveFillRun): string[] {
    const summary = finished.summary
    if (summary === null) return []
    const lines = [`Filled ${summary.filled} of ${summary.fields} fields.`]
    if (summary.documents > 0) {
      lines.push(
        summary.attached === summary.documents
          ? `Attached ${summary.attached} document(s).`
          : `Attached ${summary.attached} of ${summary.documents} document(s); attach the rest yourself.`
      )
    }
    if (summary.unanswered > 0) lines.push(`${summary.unanswered} required field(s) still need your answer; they are outlined on the page.`)
    if (summary.mismatched.length > 0) lines.push(`${summary.mismatched.length} field(s) did not keep the value Eve set. Check them.`)
    for (const failure of summary.failures) lines.push(documentFailureLine(failure))
    return lines
  }

  function stoppedCopy(stopped: EveFillRun): { headline: string; lines: string[] } {
    if (stopped.completed === 0) return { headline: "Stopped before anything was filled. Nothing was submitted.", lines: [] }
    const lines = ["What was filled stays on the page."]
    if ((stopped.summary?.attached ?? 0) > 0) lines.push("Attached documents stay on the page; remove them there if you do not want them sent.")
    return { headline: `Stopped after ${stopped.completed} of ${stopped.total}. Nothing was submitted.`, lines }
  }

  function interruptedCopy(interrupted: EveFillRun): string {
    return `Filling was interrupted after ${interrupted.completed} of ${interrupted.total}. Nothing was submitted. Check the page, then fill again.`
  }

  /** A `filling` run whose heartbeat stopped: its worker is gone. */
  function isStale(candidate: EveFillRun): boolean {
    return candidate.status === "filling" && Date.now() - candidate.updatedAt > STALE_MS
  }

  function isActive(candidate: EveFillRun): boolean {
    return candidate.status === "filling" || candidate.status === "stopping"
  }

  function resolveView(): View {
    if (run !== null && isActive(run)) {
      // A run belongs to one tab. Another tab's live run is shown, never driven.
      if (run.tabId !== activeTabId) return { kind: "other-tab", run }
      if (run.status === "stopping") return { kind: "active", run }
      if (isStale(run)) return { kind: "interrupted", run }
      return { kind: "active", run }
    }
    if (run !== null && TERMINAL.has(run.status)) {
      // A result for another tab is not this page's result.
      if (run.tabId !== activeTabId) return notice !== null ? { kind: "notice" } : { kind: "idle" }
      return { kind: "terminal", run }
    }
    if (planning) return { kind: "planning" }
    if (plan !== null) return { kind: "review" }
    if (notice !== null) return { kind: "notice" }
    return { kind: "idle" }
  }

  function paintStatus(text: string, icon: Icon, tone: Tone): void {
    status.hidden = false
    statusText.textContent = text
    statusIconUse?.setAttribute("href", `#i-${icon}`)
    statusIcon.classList.toggle("is-success", tone === "success")
    statusIcon.classList.toggle("is-warning", tone === "warning")
    statusIcon.classList.toggle("is-destructive", tone === "destructive")
    statusIcon.classList.toggle("spinner", icon === "spinner")
  }

  /** Announce a status change, at most once per ANNOUNCE_MS unless it is a terminal state. */
  function announceStatus(text: string, icon: Icon, tone: Tone, force: boolean): void {
    const now = Date.now()
    if (!force && now - lastAnnounceAt < ANNOUNCE_MS) return
    lastAnnounceAt = now
    paintStatus(text, icon, tone)
  }

  function paintLines(lines: string[]): void {
    if (lines.length === 0) {
      resultLines.hidden = true
      resultLines.replaceChildren()
      return
    }
    resultLines.hidden = false
    resultLines.replaceChildren(
      ...lines.map((line) => {
        const item = document.createElement("li")
        item.textContent = line
        return item
      })
    )
  }

  function hideStatus(): void {
    status.hidden = true
    statusText.textContent = ""
    statusIcon.classList.remove("is-success", "is-warning", "is-destructive", "spinner")
    paintLines([])
  }

  function paintProgress(active: EveFillRun | null): void {
    if (active === null) {
      progressBlock.hidden = true
      progressText.textContent = ""
      progress.value = 0
      progress.max = 1
      return
    }
    progressBlock.hidden = false
    progress.max = Math.max(active.total, 1)
    progress.value = Math.min(active.completed, active.total)
    // A counter for the bar, not the sentence: the status panel above already names the item,
    // and the same sentence twice on one screen reads like a fault.
    progressText.textContent = active.current === null ? `0 of ${active.total}` : `${active.current.index + 1} of ${active.total}`
  }

  function paintFill(label: string, disabled: boolean, primary: boolean): void {
    reviewButton.textContent = label
    reviewButton.disabled = disabled
    reviewButton.classList.toggle("btn-primary", primary)
    reviewButton.classList.toggle("btn-outline", !primary)
  }

  function paintConnect(primary: boolean): void {
    connectButton.classList.toggle("btn-primary", primary)
    connectButton.classList.toggle("btn-outline", !primary)
  }

  function showStopBar(stopping: boolean): void {
    bar.hidden = false
    applyButton.hidden = true
    stopButton.hidden = false
    if (!stopVisible) {
      stopVisible = true
      stopAccepted = false
      stopButton.textContent = "Stop"
      // Only a Stop that replaces the Fill button the Candidate just pressed arms: that
      // click's second half must not stop the fill. The button keeps focus and its ring,
      // so the arming uses aria-disabled, never the disabled attribute.
      if (pendingStopFocus) {
        stopArmedUntil = Date.now() + ARM_MS
        stopButton.setAttribute("aria-disabled", "true")
        if (armTimer !== undefined) clearTimeout(armTimer)
        armTimer = setTimeout(() => {
          stopButton.removeAttribute("aria-disabled")
        }, ARM_MS)
        pendingStopFocus = false
        stopButton.focus()
      } else {
        stopArmedUntil = 0
        stopButton.removeAttribute("aria-disabled")
      }
    }
    if (stopping) {
      stopButton.textContent = "Stopping…"
      stopButton.setAttribute("aria-disabled", "true")
      stopAccepted = true
    }
  }

  function hideStopBar(): void {
    stopButton.hidden = true
    if (armTimer !== undefined) {
      clearTimeout(armTimer)
      armTimer = undefined
    }
    if (stopVisible) {
      stopVisible = false
      stopAccepted = false
      stopButton.textContent = "Stop"
      stopButton.removeAttribute("aria-disabled")
    }
  }

  function hideBar(): void {
    hideStopBar()
    applyButton.hidden = true
    bar.hidden = true
  }

  function showApplyBar(label: string, enabled: boolean): void {
    hideStopBar()
    bar.hidden = false
    applyButton.hidden = false
    applyButton.textContent = label
    applyButton.disabled = !enabled
  }

  function renderReview(): void {
    if (plan === null) return
    const planned: string[] = []
    if (plan.values.length > 0) planned.push(`${plan.values.length} value(s) will be typed`)
    if (plan.documents.length > 0) planned.push(`${plan.documents.length} document(s) will be attached`)
    reviewSummary.textContent = `${matchedName(plan.application)}. ${planned.length === 0 ? "Nothing will be typed." : `${planned.join(" and ")}; review each one.`}`
    reviewValues.replaceChildren(...plan.values.map(reviewRow), ...plan.documents.map(reviewDocumentRow))
    // A file leaves this browser the moment the employer's form accepts it; say so only when one will be attached.
    uploadNote.hidden = plan.documents.length === 0
    pageNote.hidden = false
    reviewUnanswered.textContent =
      plan.unanswered.length > 0 ? `${plan.unanswered.length} field(s) Eve cannot answer; they are left empty and outlined on the page.` : ""
  }

  function render(): void {
    const view = resolveView()
    const previousKind = renderedKind
    renderedKind = view.kind
    status.removeAttribute("aria-busy")

    switch (view.kind) {
      case "idle": {
        hideStatus()
        paintProgress(null)
        hideBar()
        reviewSection.hidden = true
        paintFill("Review values", connected === null, connected !== null)
        paintConnect(connected === null)
        break
      }
      case "planning": {
        paintStatus("Reading this page and asking Eve…", "spinner", "muted")
        paintProgress(null)
        hideBar()
        reviewSection.hidden = true
        paintFill("Review values", true, false)
        paintConnect(false)
        break
      }
      case "review": {
        const ready = approvedRefs().length > 0
        renderReview()
        reviewSection.hidden = false
        paintProgress(null)
        if (ready && plan !== null) {
          const label = plan.documents.length === 0 ? `Fill these values (${plan.values.length})` : `Fill these values and documents (${approvedRefs().length})`
          showApplyBar(label, !busy)
          paintStatus("Check the list, then press Fill these values. Nothing has been filled yet.", "info", "muted")
          paintFill("Review again", false, false)
        } else {
          hideBar()
          paintStatus("Eve has no values for this form. Answer the outlined fields on the page.", "info", "muted")
          paintFill("Review again", false, false)
        }
        paintConnect(false)
        break
      }
      case "notice": {
        paintProgress(null)
        hideBar()
        reviewSection.hidden = true
        paintStatus(notice?.text ?? "", notice?.tone === "error" ? "x" : "info", notice?.tone === "error" ? "destructive" : "muted")
        paintFill("Review values", connected === null, connected !== null)
        paintConnect(connected === null)
        break
      }
      case "active": {
        const active = view.run
        const stopping = active.status === "stopping"
        reviewSection.hidden = true
        status.setAttribute("aria-busy", "true")
        paintProgress(active)
        showStopBar(stopping)
        paintFill("Review values", true, false)
        paintConnect(false)
        const firstOfRun = seenRunId !== active.id
        seenRunId = active.id
        if (stopping) {
          announceStatus("Stopping…", "spinner", "muted", firstOfRun)
          break
        }
        if (active.current === null) {
          announceStatus("Filling the values you reviewed…", "spinner", "muted", firstOfRun)
          break
        }
        const itemNumber = active.current.index + 1
        // Document steps and every fifth item are announced; the rest only move the progress line.
        const announce = firstOfRun || active.current.kind !== "value" || itemNumber % 5 === 0
        announceStatus(itemLine(active.current, active.total), "spinner", "muted", announce)
        break
      }
      case "other-tab": {
        const elsewhere = view.run
        reviewSection.hidden = true
        status.removeAttribute("aria-busy")
        paintProgress(elsewhere)
        showStopBar(false)
        paintFill("Review values", true, false)
        paintConnect(false)
        announceStatus(`A fill is running in another tab. ${elsewhere.completed} of ${elsewhere.total} done.`, "info", "muted", seenRunId !== elsewhere.id)
        seenRunId = elsewhere.id
        break
      }
      case "interrupted": {
        const stale = view.run
        reviewSection.hidden = true
        paintProgress(null)
        hideBar()
        paintFill("Review values", false, true)
        paintConnect(false)
        paintStatus(interruptedCopy(stale), "x", "destructive")
        // One FILL_STOP lets a worker that is still there settle the record; a dead one ignores it.
        if (staleStopSent !== stale.id) {
          staleStopSent = stale.id
          void send({ type: "FILL_STOP" })
        }
        break
      }
      case "terminal": {
        const finished = view.run
        reviewSection.hidden = true
        paintProgress(null)
        hideBar()
        paintFill("Review values", false, true)
        paintConnect(false)
        if (finished.status === "failed") {
          paintStatus(finished.error ?? "The fill stopped unexpectedly. Nothing was submitted.", "x", "destructive")
          break
        }
        if (finished.status === "stopped") {
          const copy = stoppedCopy(finished)
          paintStatus(copy.headline, "stop", "muted")
          paintLines(copy.lines)
          break
        }
        const lines = resultOf(finished)
        const notes = (finished.summary?.failures.length ?? 0) > 0 || (finished.summary?.mismatched.length ?? 0) > 0 || (finished.summary?.unanswered ?? 0) > 0
        paintStatus(`${matchedName(finished.application)}.`, notes ? "alert" : "check", notes ? "warning" : "success")
        paintLines(lines)
        break
      }
    }

    // A finished run hands the keyboard back to the button that starts the next one.
    if (view.kind === "terminal" && (previousKind === "active" || previousKind === "other-tab" || previousKind === "interrupted")) reviewButton.focus()
  }

  /** Reads the saved origin, the active tab and the stored run, then paints once. */
  async function start(): Promise<void> {
    // Register first: a change between the read and the listener would otherwise be lost.
    chrome.storage.onChanged.addListener((changes, areaName) => {
      if (areaName !== "session" || changes[RUN_KEY] === undefined) return
      const next = (changes[RUN_KEY].newValue as EveFillRun | undefined) ?? null
      if (next !== null && run !== null && next.id === run.id && next.updatedAt < run.updatedAt) return
      run = next
      render()
    })

    const stored = await chrome.storage.local.get(ORIGIN_KEY)
    const origin = stored[ORIGIN_KEY]
    connected = typeof origin === "string" && origin !== "" ? origin : null
    connection.textContent = connected === null ? "Not connected to Eve." : `Connected to ${connected}.`
    if (connected !== null) address.value = connected

    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true })
    activeTabId = tab?.id ?? null

    const session = await chrome.storage.session.get(RUN_KEY)
    run = (session[RUN_KEY] as EveFillRun | undefined) ?? null
    render()
  }

  async function connectEve(): Promise<void> {
    const parsed = eveOriginOf(address.value)
    if (!parsed.ok) {
      notice = {
        text:
          parsed.reason === "insecure"
            ? "Use an https:// address. Plain http:// is allowed only for localhost or 127.0.0.1."
            : "Enter your Eve address, like https://eve.example.com.",
        tone: "error",
      }
      render()
      return
    }
    // Must run inside the click's gesture: nothing is awaited before it.
    const granted = await chrome.permissions.request({ origins: [`${parsed.origin}/*`] })
    if (!granted) {
      notice = { text: "Chrome did not allow access to that address.", tone: "error" }
      render()
      return
    }
    await chrome.storage.local.set({ [ORIGIN_KEY]: parsed.origin })
    connected = parsed.origin
    connection.textContent = `Connected to ${connected}.`
    notice = { text: "Eve is connected.", tone: "info" }
    render()
  }

  /** Step 1: read the page and show every label and value that a fill would type. Nothing is typed yet. */
  async function planFill(): Promise<void> {
    if (planning) return
    planning = true
    plan = null
    notice = null
    render()
    const summary = await send<EveFillPlanSummary>({ type: "FILL_PLAN" })
    planning = false
    if (summary === undefined) {
      notice = { text: "Eve did not answer. Nothing was submitted.", tone: "error" }
      render()
      return
    }
    if (!summary.ok) {
      notice = { text: summary.error, tone: "error" }
      render()
      return
    }
    if (summary.application === null) {
      notice = { text: "This page is not an Eve application. Nothing was filled.", tone: "error" }
      render()
      return
    }
    plan = { application: summary.application, values: summary.values, documents: summary.documents, unanswered: summary.unanswered }
    render()
  }

  /** Step 2: fill exactly the refs the Candidate just reviewed. One click, one start. */
  async function applyFill(): Promise<void> {
    if (busy || plan === null) return
    const refs = approvedRefs()
    if (refs.length === 0) return
    // Synchronous, before the first await: a second click in the same tick is a no-op.
    busy = true
    applyButton.disabled = true
    reviewButton.disabled = true
    const ack = await send<EveFillApplyAck>({ type: "FILL_APPLY", refs })
    busy = false
    if (ack === undefined) {
      plan = null
      notice = { text: "Eve did not answer. Nothing was submitted.", tone: "error" }
      render()
      return
    }
    if (!ack.ok) {
      // The live run is still the truth; an "already running" ack is not an error to show.
      if (ack.error === "A fill is already running.") {
        render()
        return
      }
      plan = null
      notice = { text: ack.error, tone: "error" }
      render()
      return
    }
    // The review is spent: from here the run record is the only thing on screen.
    plan = null
    pendingStopFocus = true
    const session = await chrome.storage.session.get(RUN_KEY)
    run = (session[RUN_KEY] as EveFillRun | undefined) ?? null
    render()
  }

  function onStopClick(event: MouseEvent): void {
    // The second click of a double click, a click inside the arming window, and a held key are all one choice.
    if (event.detail > 1) return
    if (event.detail === 0 && repeatedKey) return
    if (Date.now() < stopArmedUntil) return
    if (stopAccepted) return
    stopAccepted = true
    stopButton.textContent = "Stopping…"
    stopButton.setAttribute("aria-disabled", "true")
    void send({ type: "FILL_STOP" })
  }

  stopButton.addEventListener("keydown", (event) => {
    if (event.key !== "Enter" && event.key !== " ") return
    // A held key is one choice, not one per repeat.
    if (event.repeat) {
      repeatedKey = true
      event.preventDefault()
    }
  })
  stopButton.addEventListener("keyup", () => {
    repeatedKey = false
  })
  stopButton.addEventListener("click", onStopClick)

  connectButton.addEventListener("click", () => {
    void connectEve()
  })
  reviewButton.addEventListener("click", () => {
    void planFill()
  })
  applyButton.addEventListener("click", () => {
    void applyFill()
  })

  void start()
})()
