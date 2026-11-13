/** The popup: connect an Eve origin, review what Eve would type, then fill it (ADR 0016). */
import { eveOriginOf } from "./origin.js"
import { isSensitiveLabel, maskedValue } from "./review.js"

void (() => {
  const ORIGIN_KEY = "eveOrigin"

  function element<T extends HTMLElement>(id: string): T {
    const found = document.getElementById(id)
    if (found === null) throw new Error(`missing #${id}`)
    return found as T
  }

  const connection = element<HTMLParagraphElement>("connection")
  const address = element<HTMLInputElement>("origin")
  const connectButton = element<HTMLButtonElement>("connect")
  const reviewButton = element<HTMLButtonElement>("fill")
  const applyButton = element<HTMLButtonElement>("apply")
  const review = element<HTMLElement>("review")
  const reviewSummary = element<HTMLParagraphElement>("review-summary")
  const reviewValues = element<HTMLUListElement>("review-values")
  const reviewUnanswered = element<HTMLParagraphElement>("review-unanswered")
  const status = element<HTMLParagraphElement>("status")

  /** The saved Eve origin, or null when the extension is not connected. */
  let connected: string | null = null
  /** The refs from the review on screen. FILL_APPLY carries exactly these. */
  let approvedRefs: string[] = []

  function setStatus(text: string): void {
    status.textContent = text
  }

  function clearReview(): void {
    review.hidden = true
    reviewSummary.textContent = ""
    reviewValues.replaceChildren()
    reviewUnanswered.textContent = ""
    approvedRefs = []
    applyButton.disabled = true
  }

  function matchedName(application: EveFillApplication): string {
    const matched = [application.company, application.roleTitle].filter((part): part is string => part !== null && part !== "").join(" · ")
    return matched === "" ? "Matched your Eve application" : `Matched ${matched}`
  }

  async function send<T>(message: EveExtensionRequest): Promise<T | undefined> {
    try {
      return (await chrome.runtime.sendMessage(message)) as T | undefined
    } catch {
      return undefined
    }
  }

  async function renderConnection(): Promise<void> {
    const stored = await chrome.storage.local.get(ORIGIN_KEY)
    const origin = stored[ORIGIN_KEY]
    connected = typeof origin === "string" && origin !== "" ? origin : null
    connection.textContent = connected === null ? "Not connected to Eve." : `Connected to ${connected}.`
    if (connected !== null) address.value = connected
    reviewButton.disabled = connected === null
  }

  async function connectEve(): Promise<void> {
    const parsed = eveOriginOf(address.value)
    if (!parsed.ok) {
      setStatus(
        parsed.reason === "insecure"
          ? "Use an https:// address. Plain http:// is allowed only for localhost or 127.0.0.1."
          : "Enter your Eve address, like https://eve.example.com."
      )
      return
    }
    // Must run inside the click's gesture: nothing is awaited before it.
    const granted = await chrome.permissions.request({ origins: [`${parsed.origin}/*`] })
    if (!granted) {
      setStatus("Chrome did not allow access to that address.")
      return
    }
    await chrome.storage.local.set({ [ORIGIN_KEY]: parsed.origin })
    await renderConnection()
    setStatus("Eve is connected.")
  }

  /** One review row: the page's own label, the value (masked when sensitive), and the mark. */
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
      row.append(mark)
    }
    return row
  }

  /** Step 1: read the page and show every label and value that a fill would type. Nothing is typed yet. */
  async function planFill(): Promise<void> {
    reviewButton.disabled = true
    applyButton.disabled = true
    clearReview()
    setStatus("Reading this page and asking Eve…")
    const summary = await send<EveFillPlanSummary>({ type: "FILL_PLAN" })
    reviewButton.disabled = connected === null
    if (summary === undefined) {
      setStatus("Eve did not answer. Nothing was submitted.")
      return
    }
    if (!summary.ok) {
      setStatus(summary.error)
      return
    }
    if (summary.application === null) {
      setStatus("This page is not an Eve application. Nothing was filled.")
      return
    }

    approvedRefs = summary.values.map((value) => value.ref)
    reviewSummary.textContent = `${matchedName(summary.application)}. ${summary.values.length} value(s) will be typed; review each one.`
    reviewValues.replaceChildren(...summary.values.map(reviewRow))
    reviewUnanswered.textContent =
      summary.unanswered.length > 0
        ? `${summary.unanswered.length} field(s) Eve cannot answer; they are left empty and outlined on the page.`
        : ""
    review.hidden = false
    applyButton.disabled = summary.values.length === 0
    applyButton.textContent = `Fill these values (${summary.values.length})`
    reviewButton.textContent = "Review again"
    if (summary.values.length === 0) {
      setStatus("Eve has no values for this form. Answer the outlined fields on the page.")
      return
    }
    setStatus("Check the list, then press Fill these values. Nothing has been filled yet.")
  }

  /** Step 2: fill only the refs the Candidate just reviewed. */
  async function applyFill(): Promise<void> {
    if (approvedRefs.length === 0) return
    applyButton.disabled = true
    reviewButton.disabled = true
    setStatus("Filling the values you reviewed…")
    const summary = await send<EveFillSummary>({ type: "FILL_APPLY", refs: approvedRefs })
    reviewButton.disabled = connected === null
    if (summary === undefined) {
      clearReview()
      setStatus("Eve did not answer. Nothing was submitted.")
      return
    }
    if (!summary.ok) {
      clearReview()
      setStatus(summary.error)
      return
    }
    const lines = [`${matchedName(summary.application)}.`, `Filled ${summary.filled} of ${summary.fields} fields.`]
    if (summary.unanswered > 0) lines.push(`${summary.unanswered} required field(s) still need your answer; they are outlined on the page.`)
    if (summary.mismatched.length > 0) lines.push(`${summary.mismatched.length} field(s) did not keep the value Eve set. Check them.`)
    clearReview()
    setStatus(lines.join(" "))
  }

  connectButton.addEventListener("click", () => {
    void connectEve()
  })
  reviewButton.addEventListener("click", () => {
    void planFill()
  })
  applyButton.addEventListener("click", () => {
    void applyFill()
  })

  void renderConnection()
})()
