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
  const uploadNote = element<HTMLParagraphElement>("upload-note")
  const status = element<HTMLParagraphElement>("status")

  /** The saved Eve origin, or null when the extension is not connected. */
  let connected: string | null = null
  /** The refs from the review on screen. FILL_APPLY carries exactly these. */
  let approvedRefs: string[] = []
  /** The reviewed documents, so a failed attachment can name the document it was for. */
  let reviewedDocuments: EveFillPlanDocument[] = []

  function setStatus(text: string): void {
    status.textContent = text
  }

  function clearReview(): void {
    review.hidden = true
    reviewSummary.textContent = ""
    reviewValues.replaceChildren()
    reviewUnanswered.textContent = ""
    uploadNote.hidden = true
    approvedRefs = []
    reviewedDocuments = []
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

  /** What the review says a document field will receive. The file's name is unknown until it is downloaded. */
  function documentSentence(documentKind: EveDocumentKind): string {
    return documentKind === "resume" ? "will attach the prepared resume PDF" : "will attach the prepared cover letter PDF"
  }

  /** The reviewed document's name for a failure line, or a neutral one if the ref is not in the plan. */
  function documentName(ref: string): string {
    const found = reviewedDocuments.find((document) => document.ref === ref)
    if (found === undefined) return "A document"
    return found.document === "resume" ? "Resume" : "Cover letter"
  }

  /** One sentence for a document that stayed unattached, in the words the Candidate can act on. */
  function documentFailureLine(failure: EveDocumentFailure): string {
    const name = documentName(failure.ref)
    if (failure.reason === "signed_out") return `${name} was not attached: sign in to Eve and try again.`
    if (failure.reason === "not_available") return `${name} was not attached: Eve has no prepared PDF for it.`
    if (failure.reason === "too_large") return `${name} was not attached: the file is too large.`
    return `${name} was not attached. Attach it yourself.`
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

    // The approved plan is every reviewed row: values and the documents to attach.
    approvedRefs = [...summary.values.map((value) => value.ref), ...summary.documents.map((document) => document.ref)]
    const planned: string[] = []
    if (summary.values.length > 0) planned.push(`${summary.values.length} value(s) will be typed`)
    if (summary.documents.length > 0) planned.push(`${summary.documents.length} document(s) will be attached`)
    reviewSummary.textContent = `${matchedName(summary.application)}. ${planned.length === 0 ? "Nothing will be typed." : `${planned.join(" and ")}; review each one.`}`
    reviewValues.replaceChildren(...summary.values.map(reviewRow), ...summary.documents.map(reviewDocumentRow))
    reviewedDocuments = summary.documents
    // A file leaves this browser the moment the employer's form accepts it; say so only when one will be attached.
    uploadNote.hidden = summary.documents.length === 0
    reviewUnanswered.textContent =
      summary.unanswered.length > 0
        ? `${summary.unanswered.length} field(s) Eve cannot answer; they are left empty and outlined on the page.`
        : ""
    review.hidden = false
    applyButton.disabled = approvedRefs.length === 0
    applyButton.textContent =
      summary.documents.length === 0
        ? `Fill these values (${summary.values.length})`
        : `Fill these values and documents (${approvedRefs.length})`
    reviewButton.textContent = "Review again"
    if (approvedRefs.length === 0) {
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
