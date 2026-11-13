/** The popup: connect an Eve origin, then fill the form in the tab behind it (ADR 0016). */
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
  const fillButton = element<HTMLButtonElement>("fill")
  const status = element<HTMLParagraphElement>("status")

  /** The saved Eve origin, or null when the extension is not connected. */
  let connected: string | null = null

  function setStatus(text: string): void {
    status.textContent = text
  }

  async function renderConnection(): Promise<void> {
    const stored = await chrome.storage.local.get(ORIGIN_KEY)
    const origin = stored[ORIGIN_KEY]
    connected = typeof origin === "string" && origin !== "" ? origin : null
    connection.textContent = connected === null ? "Not connected to Eve." : `Connected to ${connected}.`
    if (connected !== null) address.value = connected
    fillButton.disabled = connected === null
  }

  async function connectEve(): Promise<void> {
    const raw = address.value.trim()
    let parsed: URL
    try {
      parsed = new URL(raw)
    } catch {
      setStatus("Enter your Eve address, like https://eve.example.com.")
      return
    }
    if (parsed.protocol !== "https:" && parsed.protocol !== "http:") {
      setStatus("Enter your Eve address, like https://eve.example.com.")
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

  async function runFill(): Promise<void> {
    fillButton.disabled = true
    setStatus("Reading this page and asking Eve…")
    try {
      const summary = (await chrome.runtime.sendMessage({ type: "FILL_REQUEST" } satisfies EveFillRequest)) as EveFillSummary | undefined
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
      const matched = [summary.application.company, summary.application.roleTitle].filter((part): part is string => part !== null && part !== "").join(" · ")
      const lines = [`${matched === "" ? "Matched your Eve application" : `Matched ${matched}`}.`, `Filled ${summary.filled} of ${summary.fields} fields.`]
      if (summary.unanswered > 0) lines.push(`${summary.unanswered} required field(s) still need your answer; they are outlined on the page.`)
      if (summary.mismatched.length > 0) lines.push(`${summary.mismatched.length} field(s) did not keep the value Eve set. Check them.`)
      setStatus(lines.join(" "))
    } catch {
      setStatus("Eve did not answer. Nothing was submitted.")
    } finally {
      fillButton.disabled = connected === null
    }
  }

  connectButton.addEventListener("click", () => {
    void connectEve()
  })
  fillButton.addEventListener("click", () => {
    void runFill()
  })

  void renderConnection()
})()
